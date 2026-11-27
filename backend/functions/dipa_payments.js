'use strict';
const { createHash } = require('node:crypto');
const paymentError = (status, message) => Object.assign(new Error(message), { status, publicMessage: true });

const DIPA_PACK_CATALOG = Object.freeze({
  pack_pradipa: Object.freeze({
    id: 'pack_pradipa',
    name: 'Pradīpa Offering',
    dipasCredited: 50,
    priceInr: '49.00',
    priceUsd: '0.99',
  }),
  pack_sadhana: Object.freeze({
    id: 'pack_sadhana',
    name: 'Sādhana Light',
    dipasCredited: 175,
    priceInr: '149.00',
    priceUsd: '2.49',
  }),
  pack_maha_jnana: Object.freeze({
    id: 'pack_maha_jnana',
    name: 'Mahā Jñāna Jyoti',
    dipasCredited: 500,
    priceInr: '399.00',
    priceUsd: '4.99',
  }),
  pack_akhanda: Object.freeze({
    id: 'pack_akhanda',
    name: 'Akhaṇḍa Dīpa Patron',
    dipasCredited: 1350,
    priceInr: '899.00',
    priceUsd: '9.99',
  }),
});

function sanitizeDocId(value) {
  return String(value || '').replace(/[^A-Za-z0-9_-]/g, '_');
}

function extractGpayToken(paymentData) {
  const token = paymentData?.paymentMethodData?.tokenizationData?.token;
  return typeof token === 'string' ? token.trim() : '';
}

function extractPaymentMethodLabel(paymentData, simulated) {
  const methodData = paymentData?.paymentMethodData;
  if (methodData && typeof methodData.description === 'string' && methodData.description.trim()) {
    return simulated ? `Test GPay (${methodData.description.trim()})` : methodData.description.trim();
  }
  const network = methodData?.info?.cardNetwork;
  const digits = methodData?.info?.cardDetails;
  if (network || digits) {
    const label = [network, digits ? `•••• ${digits}` : ''].filter(Boolean).join(' ');
    return simulated ? `Test GPay (${label})` : label;
  }
  return simulated ? 'Test GPay Simulator' : 'Google Pay';
}

/**
 * Creates an Express-compatible handler for verifying Google Pay / Test GPay
 * Dipa pack purchases and recording an idempotent receipt in Firestore.
 */
function createVerifyDipaGpayHandler({
  verifyIdToken,
  getFirestore,
  allowTestGpay = process.env.ALLOW_TEST_GPAY === 'true',
  chargeProductionToken = null,
} = {}) {
  return async (req, res) => {
    if (req.method === 'OPTIONS') {
      return res.status(204).send('');
    }
    if (req.method !== 'POST') {
      return res.status(405).json({ error: 'Method Not Allowed. Use POST.' });
    }

    const authHeader = req.headers?.authorization || req.headers?.Authorization || '';
    const match = typeof authHeader === 'string' ? authHeader.match(/^Bearer\s+(.+)$/i) : null;
    if (!match || !match[1]) {
      return res.status(401).json({ error: 'Missing Firebase ID token.' });
    }

    let decodedToken;
    try {
      decodedToken = await verifyIdToken(match[1].trim());
    } catch (err) {
      return res.status(401).json({ error: 'Invalid or expired Firebase ID token.' });
    }

    const uid = decodedToken?.uid;
    if (!uid) {
      return res.status(401).json({ error: 'Authenticated user UID is missing.' });
    }
    if (decodedToken?.firebase?.sign_in_provider === 'anonymous') {
      return res.status(403).json({ error: 'Anonymous accounts cannot purchase Dipa packs.' });
    }

    const {
      packId,
      idempotencyKey,
      environment = 'TEST',
      currencyCode = 'INR',
      amount,
      simulated = false,
      paymentData,
    } = req.body || {};

    if (typeof environment !== 'string' || typeof currencyCode !== 'string' || typeof simulated !== 'boolean') {
      return res.status(400).json({ error: 'Invalid payment environment, currency or simulation flag.' });
    }

    const pack = typeof packId === 'string' && Object.hasOwn(DIPA_PACK_CATALOG, packId) ? DIPA_PACK_CATALOG[packId] : null;
    if (!pack) {
      return res.status(400).json({ error: 'Unknown Dipa pack.' });
    }

    const cleanEnv = String(environment).toUpperCase();
    if (cleanEnv !== 'TEST' && cleanEnv !== 'PRODUCTION') {
      return res.status(400).json({ error: 'Invalid Google Pay environment.' });
    }
    if (cleanEnv === 'TEST' && !allowTestGpay) {
      return res.status(403).json({ error: 'Test Google Pay verification is disabled on this server.' });
    }

    const cleanCurrency = String(currencyCode).toUpperCase();
    const expectedAmount = cleanCurrency === 'USD' ? pack.priceUsd : cleanCurrency === 'INR' ? pack.priceInr : null;
    if (!expectedAmount) {
      return res.status(400).json({ error: `Unsupported currency: ${cleanCurrency}` });
    }
    if (!['string', 'number'].includes(typeof amount) || !/^\d+(\.\d{1,2})?$/.test(String(amount)) || Number(amount) !== Number(expectedAmount)) {
      return res.status(400).json({
        error: `Amount mismatch for ${pack.id}. Expected ${expectedAmount} ${cleanCurrency}.`,
      });
    }

    const token = extractGpayToken(paymentData);
    if (!token || token.length > 32768) {
      return res.status(400).json({ error: 'Missing Google Pay payment token.' });
    }

    const safeKey = idempotencyKey;
    if (typeof safeKey !== 'string' || !/^[A-Za-z0-9_-]{6,160}$/.test(safeKey)) {
      return res.status(400).json({ error: 'Missing or invalid idempotencyKey.' });
    }

    if (cleanEnv === 'PRODUCTION') {
      if (simulated) {
        return res.status(400).json({ error: 'Simulated payments are not accepted in PRODUCTION.' });
      }
      if (typeof chargeProductionToken !== 'function') {
        return res.status(501).json({
          error: 'Production payment gateway processor is not configured on the server.',
        });
      }
    }

    try {
      const db = getFirestore();
      const purchaseRef = db.collection('users').doc(uid).collection('dipaPurchases').doc(safeKey);
      const tokenRef = db.collection('users').doc(uid).collection('_paymentTokens').doc(createHash('sha256').update(token).digest('hex'));
      const fingerprint = createHash('sha256').update(JSON.stringify([uid, pack.id, cleanEnv, cleanCurrency, expectedAmount, token])).digest('hex');
      const result = data => ({ verified: true, alreadyProcessed: true, transactionId: data.transactionId,
        packId: data.packId, dipasCredited: data.dipasCredited, environment: data.environment });
      const checkExisting = data => {
        if (data && (data.packId !== pack.id || data.environment !== cleanEnv || data.currencyCode !== cleanCurrency ||
          data.amount !== expectedAmount || (data.fingerprint && data.fingerprint !== fingerprint))) {
          throw paymentError(409, 'Idempotency key already belongs to a different purchase.');
        }
      };
      const record = {
        transactionId: safeKey, uid, packId: pack.id, packName: pack.name,
        dipasCredited: pack.dipasCredited, amount: expectedAmount, currencyCode: cleanCurrency,
        environment: cleanEnv, simulated: Boolean(simulated), fingerprint,
        paymentMethodLabel: extractPaymentMethodLabel(paymentData, Boolean(simulated)).slice(0, 200),
      };
      const reservation = await db.runTransaction(async tx => {
        const snap = await tx.get(purchaseRef);
        const existing = snap.exists ? snap.data() : null;
        checkExisting(existing);
        if (existing && existing.status !== 'processing') return result(existing);
        if (existing?.leaseUntil > Date.now()) throw paymentError(409, 'Purchase verification is in progress. Retry shortly.');
        if (cleanEnv === 'TEST') {
          tx.set(purchaseRef, { ...record, status: 'verified', processorChargeId: null, verifiedAt: new Date().toISOString() });
          return { ...result(record), alreadyProcessed: false };
        }
        const tokenReceipt = await tx.get(tokenRef);
        if (tokenReceipt.exists && tokenReceipt.data().purchaseId !== safeKey) {
          throw paymentError(409, 'This payment token already belongs to another purchase. Retry with the original purchase ID.');
        }
        tx.set(tokenRef, { purchaseId: safeKey });
        tx.set(purchaseRef, { ...record, status: 'processing', leaseUntil: Date.now() + 120000 });
        return null;
      });
      if (reservation) return res.status(200).json(reservation);

      // Never charge inside a retried Firestore transaction. The gateway MUST
      // honor this stable, account-scoped idempotency key, including after a crash.
      const processorKey = createHash('sha256').update(`${uid}:${safeKey}`).digest('hex');
      const controller = new AbortController();
      let timer;
      let charge;
      try {
        charge = await Promise.race([
          chargeProductionToken({ uid, pack, amount: expectedAmount, currencyCode: cleanCurrency,
            token, idempotencyKey: processorKey, signal: controller.signal }),
          new Promise((_, reject) => { timer = setTimeout(() => {
            controller.abort(); reject(paymentError(504, 'Payment verification timed out. Retry with the same purchase ID.'));
          }, 12000); }),
        ]);
      } finally { clearTimeout(timer); }
      // Ambiguous failures keep the reservation: retry the SAME processor key.
      if (!charge?.ok || typeof charge.chargeId !== 'string' || !charge.chargeId) {
        throw paymentError(502, 'Payment could not be confirmed. Retry with the same purchase ID.');
      }
      const outcome = await db.runTransaction(async tx => {
        const snap = await tx.get(purchaseRef);
        const existing = snap.data();
        checkExisting(existing);
        if (existing?.status === 'verified') return result(existing);
        tx.set(purchaseRef, { ...record, status: 'verified', processorChargeId: charge.chargeId,
          verifiedAt: new Date().toISOString() });
        return { ...result(record), alreadyProcessed: false };
      });
      return res.status(200).json(outcome);
    } catch (err) {
      const status = err?.publicMessage === true && Number.isInteger(err.status) && err.status >= 400 && err.status <= 599 ? err.status : 503;
      return res.status(status).json({
        error: err?.publicMessage === true ? err.message : 'Could not verify the purchase. Retry with the same purchase ID.',
      });
    }
  };
}

module.exports = {
  DIPA_PACK_CATALOG,
  createVerifyDipaGpayHandler,
  extractGpayToken,
  extractPaymentMethodLabel,
  sanitizeDocId,
};
