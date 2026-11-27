'use strict';
const { createHash, randomUUID } = require('node:crypto');
const { FieldValue, FieldPath, Timestamp } = require('firebase-admin/firestore');
const { COLLECTIONS, DomainError, validId, validateRecord, publicRecord, auditCorpus, canonicalJson } = require('../shared/content_schema');
const META = '_system/content';
const MAX_CORPUS = 15000;
const leaseActive = data => data?.lockUntil?.toMillis() > Date.now();
function createContentStore(db, admin) {
  const stamp = () => FieldValue.serverTimestamp();
  const metaRef = db.doc(META);
  async function readCorpus() {
    const corpus = {};
    let totalBytes = 0;
    // Three concurrent reads reduce round trips without fetching every collection at once.
    for (let offset = 0; offset < COLLECTIONS.length; offset += 3) {
      await Promise.all(COLLECTIONS.slice(offset, offset + 3).map(async name => {
        const snap = await db.collection(name).orderBy(FieldPath.documentId()).limit(MAX_CORPUS + 1).get();
        if (snap.size > MAX_CORPUS) throw new DomainError(413, `${name} exceeds the snapshot limit; use an export pipeline.`);
        corpus[name] = snap.docs.map(d => ({ ...d.data(), id: d.id }));
        totalBytes += Buffer.byteLength(JSON.stringify(corpus[name]));
        if (totalBytes > 40 * 1024 * 1024) throw new DomainError(413, 'Corpus exceeds the 40 MiB server snapshot limit.');
      }));
    }
    return corpus;
  }
  async function mutate(collection, id, input, expectedRevision, actor, remove = false, review = false) {
    if (!COLLECTIONS.includes(collection)) throw new DomainError(400, 'Unknown content collection.');
    validId(id);
    remove = remove || input?.isDeleted === true;
    if (!Number.isSafeInteger(expectedRevision) || expectedRevision < 0) throw new DomainError(428, 'Load the record before saving; expectedRevision is required (0 for a new record).');
    const ref = db.collection(collection).doc(id);
    return db.runTransaction(async tx => {
      const [meta, snapshot] = await Promise.all([tx.get(metaRef), tx.get(ref)]);
      if (leaseActive(meta.data())) throw new DomainError(409, 'A release is being built. Retry after publication completes.');
      const before = snapshot.exists ? snapshot.data() : null;
      if ((before?.revision || 0) !== expectedRevision) throw new DomainError(409, 'This record changed. Reload it before saving.');
      if (remove && !before) throw new DomainError(404, 'Record not found.');
      const patch = remove ? { id, isDeleted: true } : validateRecord(collection, { ...input, id }, { partial: true });
      const merged = { ...(before ? publicRecord(collection, before) : {}), ...patch, id };
      if (patch.translations) {
        merged.translations = { ...before?.translations };
        for (const [locale, translation] of Object.entries(patch.translations)) {
          const prior = before?.translations?.[locale];
          merged.translations[locale] = { ...prior, ...translation };
          // Editing text invalidates prior review, unless a trusted reviewer marks
          // the new version reviewed in a separate, explicit operation.
          const contentChanged = Object.entries(translation).filter(([key]) => key !== 'reviewStatus')
            .some(([key, value]) => canonicalJson(prior?.[key]) !== canonicalJson(value));
          merged.translations[locale].reviewStatus = review ? 'reviewed' : contentChanged ? 'draft' : (prior?.reviewStatus || 'draft');
        }
      }
      if (!remove) validateRecord(collection, merged);
      const identity = collection === 'chapters' ? ['scriptureId', 'chapterNumber'] : collection === 'verses' ? ['scriptureId', 'chapterNumber', 'verseNumber'] : [];
      if (before && identity.some(k => before[k] !== merged[k])) throw new DomainError(409, 'Moving a chapter or verse requires an explicit content migration.');
      if (!remove && ['chapters', 'verses'].includes(collection)) {
        const parent = await tx.get(db.collection('scriptures').doc(merged.scriptureId));
        if (!parent.exists || parent.data().isDeleted) throw new DomainError(400, 'Parent scripture does not exist or is deleted.');
        if (collection === 'verses') {
          const chapters = await tx.get(db.collection('chapters').where('scriptureId', '==', merged.scriptureId).where('chapterNumber', '==', merged.chapterNumber).limit(MAX_CORPUS + 1));
          if (chapters.size > MAX_CORPUS || chapters.docs.filter(d => !d.data().isDeleted).length !== 1) throw new DomainError(400, 'Exactly one active parent chapter is required.');
        }
        // Composite address uniqueness is checked inside the same transaction.
        let query = db.collection(collection).where('scriptureId', '==', merged.scriptureId).where('chapterNumber', '==', merged.chapterNumber);
        if (collection === 'verses') query = query.where('verseNumber', '==', merged.verseNumber);
        const duplicates = await tx.get(query.limit(MAX_CORPUS + 1));
        if (duplicates.size > MAX_CORPUS || duplicates.docs.some(d => d.id !== id && !d.data().isDeleted)) throw new DomainError(409, 'This chapter/verse address already exists.');
      }
      if (remove && ['scriptures', 'chapters'].includes(collection)) {
        for (const child of collection === 'scriptures' ? ['chapters', 'verses'] : ['verses']) {
          let query = db.collection(child).where('scriptureId', '==', collection === 'scriptures' ? id : before.scriptureId);
          if (collection === 'chapters') query = query.where('chapterNumber', '==', before.chapterNumber);
          const children = await tx.get(query.limit(MAX_CORPUS + 1));
          if (children.size > MAX_CORPUS || children.docs.some(d => !d.data().isDeleted)) throw new DomainError(409, 'Delete active child records first.');
        }
      }
      const revision = expectedRevision + 1;
      const after = { ...merged, revision, isDeleted: remove || (patch.isDeleted === undefined ? before?.isDeleted === true : patch.isDeleted === true), updatedAt: stamp(), updatedBy: actor.uid, schemaVersion: 1 };
      if (!before) after.createdAt = stamp();
      tx.set(ref, after, { merge: true });
      tx.set(metaRef, { revision: (meta.data()?.revision || 0) + 1 }, { merge: true });
      // Store each side separately to keep the audit document below Firestore's
      // document size limit even for a maximum-size content record.
      const auditRef = db.collection('audit_logs').doc();
      tx.create(auditRef, { action: review ? 'review_translation' : remove ? 'soft_delete' : 'save', collection, recordId: id, actor: actor.uid, revision, at: stamp() });
      if (before) tx.create(auditRef.collection('versions').doc('before'), before);
      tx.create(auditRef.collection('versions').doc('after'), { ...merged, revision });
      return { success: true, id, revision };
    });
  }
  async function audit() {
    const { corpus, ...report } = auditCorpus(await readCorpus());
    return report;
  }
  async function publish({ version, releaseNotes = '', acknowledgeWarnings = false }, actor) {
    if (typeof version !== 'string' || !/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(version)) throw new DomainError(400, 'Version must be major.minor.patch.');
    if (typeof releaseNotes !== 'string' || releaseNotes.length > 10000) throw new DomainError(400, 'Release notes exceed the limit.');
    const token = randomUUID(), releaseRef = db.collection('content_releases').doc(version);
    await db.runTransaction(async tx => {
      const [meta, release] = await Promise.all([tx.get(metaRef), tx.get(releaseRef)]);
      if (leaseActive(meta.data())) throw new DomainError(409, 'Another release is in progress.');
      if (release.exists) throw new DomainError(409, 'Version already exists, including failed attempts. Use a new version.');
      tx.set(metaRef, { lockToken: token, lockUntil: Timestamp.fromMillis(Date.now() + 15 * 60 * 1000) }, { merge: true });
      tx.create(releaseRef, { version, status: 'building', schemaVersion: 1, createdAt: stamp(), createdBy: actor.uid });
    });
    try {
      const report = auditCorpus(await readCorpus());
      if (report.errors.length) throw new DomainError(422, `Publication blocked: ${report.errors.slice(0, 10).join('; ')}`);
      if (report.warnings.length && acknowledgeWarnings !== true) throw new DomainError(422, `Review /api/audit and explicitly acknowledge ${report.warnings.length} corpus warnings before publishing.`);
      if (!report.corpus.scriptures.length || !report.corpus.verses.length) throw new DomainError(422, 'Cannot publish an empty corpus.');
      const hashes = {};
      let releaseBytes = 0;
      // Stage immutable snapshots in bounded batches. Rules hide building/failed
      // releases. Only the final transaction exposes the release and pointer.
      for (const collection of COLLECTIONS) {
        const rows = report.corpus[collection].map(row => {
          if (!row.translations) return row;
          return { ...row, translations: Object.fromEntries(Object.entries(row.translations).filter(([, translation]) => translation.reviewStatus === 'reviewed')) };
        }).sort((a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0);
        const hash = createHash('sha256');
        let batch = db.batch(), batchCount = 0, batchBytes = 0;
        for (const row of rows) {
          const encoded = canonicalJson(row) + '\n';
          const bytes = Buffer.byteLength(encoded);
          releaseBytes += bytes;
          if (releaseBytes > 40 * 1024 * 1024) throw new DomainError(413, 'Release exceeds the 40 MiB server snapshot limit. Use chunked bundles for larger editions.');
          if (batchCount && (batchCount >= 100 || batchBytes + bytes > 4 * 1024 * 1024)) {
            await batch.commit(); batch = db.batch(); batchCount = 0; batchBytes = 0;
          }
          hash.update(encoded);
          batch.create(releaseRef.collection(collection).doc(row.id), row);
          batchCount++; batchBytes += bytes;
        }
        if (batchCount) await batch.commit();
        hashes[collection] = hash.digest('hex');
      }
      const manifest = { version, releaseNotes, schemaVersion: 1, counts: report.counts, hashes, status: 'published', published_at: stamp(), publishedBy: actor.uid, warningCount: report.warnings.length };
      await db.runTransaction(async tx => {
        const meta = await tx.get(metaRef);
        if (meta.data()?.lockToken !== token || !leaseActive(meta.data())) throw new DomainError(409, 'Publication lease expired. No release was activated.');
        tx.update(releaseRef, manifest);
        tx.set(db.doc('content_releases/latest'), manifest);
        tx.set(metaRef, { lockToken: null, lockUntil: null }, { merge: true });
        tx.create(db.collection('audit_logs').doc(), { action: 'publish', version, actor: actor.uid, at: stamp(), warningCount: report.warnings.length });
      });
      return { success: true, version, counts: report.counts, hashes, warnings: report.warnings };
    } catch (error) {
      // A committed activation can lose its response. Never downgrade a published
      // release or strand the lease because a separate cleanup write failed.
      try {
        await db.runTransaction(async tx => {
          const [meta, release] = await Promise.all([tx.get(metaRef), tx.get(releaseRef)]);
          if (release.exists && release.data().status !== 'published') tx.update(releaseRef, { status: 'failed', failedAt: stamp() });
          if (meta.data()?.lockToken === token) tx.set(metaRef, { lockToken: null, lockUntil: null }, { merge: true });
        });
      } catch { /* Keep the original failure; the bounded lease expires automatically. */ }
      throw error;
    }
  }
  async function rollback(version, actor) {
    if (typeof version !== 'string' || !/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(version)) throw new DomainError(400, 'Version must be major.minor.patch.');
    return db.runTransaction(async tx => {
      const [meta, release] = await Promise.all([tx.get(metaRef), tx.get(db.collection('content_releases').doc(version))]);
      if (leaseActive(meta.data())) throw new DomainError(409, 'Publication is in progress.');
      if (!release.exists || release.data().status !== 'published') throw new DomainError(404, 'Published release not found.');
      tx.set(db.doc('content_releases/latest'), release.data());
      tx.create(db.collection('audit_logs').doc(), { action: 'rollback', version, actor: actor.uid, at: stamp() });
      return { success: true, version };
    });
  }
  return { mutate, audit, publish, rollback, readCorpus };
}
module.exports = { createContentStore };
