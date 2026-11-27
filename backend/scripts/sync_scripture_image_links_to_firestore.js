'use strict';

/**
 * AtmaDeepa Vedanta - Cloud Firestore Scripture Image Links Syncer
 *
 * Updates each scripture in Cloud Firestore ('scriptures' collection)
 * with the externalized image links hosted on the GitHub repository:
 *  - thumbnailUrl: Raw GitHub URL to the optimized scripture cover image
 *  - coverAssetPath: Raw GitHub URL (fallback-compatible)
 *  - imageUrl: Raw GitHub URL to the high-resolution master image (assets/Scriptures/*.png)
 */

const { initializeFirebase } = require('../../admin_portal/lib/firebase');

const GITHUB_RAW_BASE =
  'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/atmadeepa';

const KNOWN_COVERS = new Set([
  'aitareya',
  'aparokshanubhuti',
  'ashtavakra_gita',
  'atmabodha',
  'avadhuta_gita',
  'bhaja_govindam',
  'brahma_sutras',
  'brihadaranyaka',
  'chandogya',
  'drik_drishya_viveka',
  'gita',
  'isha',
  'kaivalya',
  'katha',
  'kena',
  'mandukya',
  'mundaka',
  'nirvana_shatkam',
  'prashna',
  'shvetashvatara',
  'taittiriya',
  'tattvabodha',
  'vivekachudamani',
]);

function getCoverUrl(id, category) {
  if (KNOWN_COVERS.has(id)) {
    return `${GITHUB_RAW_BASE}/assets/covers/${id}.jpg`;
  }
  const cat = (category || '').toLowerCase();
  if (cat.includes('upanishad')) {
    return `${GITHUB_RAW_BASE}/assets/covers/category_upanishads.jpg`;
  }
  if (cat.includes('gita')) {
    return `${GITHUB_RAW_BASE}/assets/covers/category_gita.jpg`;
  }
  if (cat.includes('sutra')) {
    return `${GITHUB_RAW_BASE}/assets/covers/category_sutras.jpg`;
  }
  if (cat.includes('prakarana')) {
    return `${GITHUB_RAW_BASE}/assets/covers/category_prakarana.jpg`;
  }
  return `${GITHUB_RAW_BASE}/assets/covers/cover_default.jpg`;
}

function getHighResUrl(id) {
  if (KNOWN_COVERS.has(id)) {
    return `${GITHUB_RAW_BASE}/assets/Scriptures/${id}.png`;
  }
  return null;
}

async function main() {
  console.log('='.repeat(70));
  console.log('AtmaDeepa - Sync Scripture Image Links to Cloud Firestore');
  console.log('='.repeat(70));

  process.env.GCLOUD_PROJECT = process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1';
  const { db } = initializeFirebase();

  const snap = await db.collection('scriptures').get();
  console.log(`Found ${snap.size} scriptures in Firestore collection 'scriptures'.`);

  let updatedCount = 0;
  for (const doc of snap.docs) {
    const data = doc.data();
    const coverUrl = getCoverUrl(doc.id, data.category);
    const highResUrl = getHighResUrl(doc.id);

    const updatePayload = {
      thumbnailUrl: coverUrl,
      coverAssetPath: coverUrl,
    };
    if (highResUrl) {
      updatePayload.imageUrl = highResUrl;
    }

    await doc.ref.set(updatePayload, { merge: true });
    console.log(`[UPDATED] ${doc.id} -> ${coverUrl}`);
    updatedCount++;
  }

  console.log(`\n[SUCCESS] Successfully updated ${updatedCount} scriptures in Firestore!`);
}

main().catch((err) => {
  console.error('[ERROR]', err);
  process.exit(1);
});
