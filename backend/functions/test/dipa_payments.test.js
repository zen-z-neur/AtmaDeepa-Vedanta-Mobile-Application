'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { createVerifyDipaGpayHandler } = require('../dipa_payments');

function createMockFirestore({ retry = false } = {}) {
  const store = new Map();
  return {
    store,
    collection(col1) {
      return {
        doc(uid) {
          return {
            collection(col2) {
              return {
                doc(id) {
                  const key = `${col1}/${uid}/${col2}/${id}`;
                  return { key };
                },
              };
            },
          };
        },
      };
    },
    async runTransaction(fn) {
      const writes = new Map();
      const tx = {
        async get(ref) {
          const data = store.get(ref.key);
          return {
            exists: Boolean(data),
            data: () => data,
          };
        },
        set(ref, value) {
          writes.set(ref.key, value);
        },
      };
      if (retry) { await fn(tx); writes.clear(); }
      const result = await fn(tx);
      for (const [key, value] of writes) store.set(key, value);
      return result;
    },
  };
}

function createRes() {
  return {
    statusCode: 200,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
    send(payload) {
      this.body = payload;
      return this;
    },
  };
}

test('verifyDipaGpayPurchase rejects missing auth and validates pack + idempotency', async () => {
  const db = createMockFirestore();
  const handler = createVerifyDipaGpayHandler({
    verifyIdToken: async (token) => {
      if (token !== 'valid-jwt') throw new Error('bad token');
      return { uid: 'seeker_123', firebase: { sign_in_provider: 'google.com' } };
    },
    getFirestore: () => db,
    allowTestGpay: true,
  });

  // 1. Missing token -> 401
  const res401 = createRes();
  await handler({ method: 'POST', headers: {}, body: {} }, res401);
  assert.equal(res401.statusCode, 401);

  // 2. Amount mismatch -> 400
  const res400 = createRes();
  await handler(
    {
      method: 'POST',
      headers: { authorization: 'Bearer valid-jwt' },
      body: {
        packId: 'pack_sadhana',
        idempotencyKey: 'gpay_pack_sadhana_1001',
        environment: 'TEST',
        currencyCode: 'INR',
        amount: '1.00',
        paymentData: {
          paymentMethodData: { tokenizationData: { token: 'tok_123' } },
        },
      },
    },
    res400,
  );
  assert.equal(res400.statusCode, 400);

  // 3. Valid TEST purchase -> 200, alreadyProcessed: false
  const validReq = {
    method: 'POST',
    headers: { authorization: 'Bearer valid-jwt' },
    body: {
      packId: 'pack_sadhana',
      idempotencyKey: 'gpay_pack_sadhana_1001',
      environment: 'TEST',
      currencyCode: 'INR',
      amount: '149.00',
      simulated: true,
      paymentData: {
        paymentMethodData: {
          description: 'Visa •••• 1111',
          tokenizationData: { token: 'examplePaymentMethodToken' },
        },
      },
    },
  };
  const res200 = createRes();
  await handler(validReq, res200);
  assert.equal(res200.statusCode, 200);
  assert.equal(res200.body.verified, true);
  assert.equal(res200.body.alreadyProcessed, false);
  assert.equal(res200.body.dipasCredited, 175);

  // 4. Replay with same idempotencyKey -> 200, alreadyProcessed: true
  const resReplay = createRes();
  await handler(validReq, resReplay);
  assert.equal(resReplay.statusCode, 200);
  assert.equal(resReplay.body.verified, true);
  assert.equal(resReplay.body.alreadyProcessed, true);
});

const validBody = () => ({ packId: 'pack_sadhana', idempotencyKey: 'purchase_123', environment: 'TEST', currencyCode: 'INR', amount: '149.00', paymentData: { paymentMethodData: { tokenizationData: { token: 'fake-payment-token' } } } });
const purchaseReq = body => ({ method: 'POST', headers: { authorization: 'Bearer fake-jwt' }, body });
const authenticated = { verifyIdToken: async () => ({ uid: 'seeker', firebase: { sign_in_provider: 'password' } }) };

test('payments require explicit test opt-in and reject malformed IDs, prices and prototype pack names', async () => {
  const handler = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => createMockFirestore(), allowTestGpay: false });
  const res = createRes(); await handler(purchaseReq(validBody()), res); assert.equal(res.statusCode, 403);
  const allowed = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => createMockFirestore(), allowTestGpay: true });
  for (const patch of [{ packId: '__proto__' }, { packId: 'toString' }, { packId: { toString: null } }, { environment: {} }, { currencyCode: [] }, { simulated: 'false' }, { amount: '149.001' }, { amount: [149] }, { idempotencyKey: 'has/slash' }, { idempotencyKey: 'x'.repeat(161) }]) {
    const result = createRes(); await allowed(purchaseReq({ ...validBody(), ...patch }), result); assert.equal(result.statusCode, 400);
  }
});

test('idempotency keys cannot be reused for another pack, environment or payment token', async () => {
  const db = createMockFirestore();
  const handler = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => db, allowTestGpay: true });
  const first = createRes(); await handler(purchaseReq(validBody()), first); assert.equal(first.statusCode, 200);
  for (const patch of [{ packId: 'pack_pradipa', amount: '49.00' }, { paymentData: { paymentMethodData: { tokenizationData: { token: 'different' } } } }]) {
    const res = createRes(); await handler(purchaseReq({ ...validBody(), ...patch }), res); assert.equal(res.statusCode, 409);
  }
});

test('transaction retries cannot charge twice and completed receipts replay without charging', async () => {
  const db = createMockFirestore({ retry: true }); let charges = 0, processorKey;
  const handler = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => db,
    chargeProductionToken: async args => { charges++; processorKey = args.idempotencyKey; return { ok: true, chargeId: 'charge_123' }; } });
  const req = purchaseReq({ ...validBody(), environment: 'PRODUCTION' });
  const res = createRes(); await handler(req, res); assert.equal(res.statusCode, 200); assert.equal(charges, 1);
  assert.match(processorKey, /^[a-f0-9]{64}$/);
  const replay = createRes(); await handler(req, replay); assert.equal(replay.body.alreadyProcessed, true); assert.equal(charges, 1);
  const reusedToken = createRes();
  await handler(purchaseReq({ ...req.body, idempotencyKey: 'another_purchase' }), reusedToken);
  assert.equal(reusedToken.statusCode, 409); assert.equal(charges, 1);
});

test('concurrent payment attempts do not invoke a second charge while the first is pending', async () => {
  const db = createMockFirestore(); let finish, started; const ready = new Promise(resolve => { started = resolve; }); let charges = 0;
  const handler = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => db,
    chargeProductionToken: async () => { charges++; started(); return new Promise(resolve => { finish = resolve; }); } });
  const req = purchaseReq({ ...validBody(), environment: 'PRODUCTION' });
  const first = handler(req, createRes()); await ready;
  const second = createRes(); await handler(req, second); assert.equal(second.statusCode, 409); assert.equal(charges, 1);
  finish({ ok: true, chargeId: 'charge_123' }); await first;
});

test('database connection failures return a safe retryable response', async () => {
  const handler = createVerifyDipaGpayHandler({ ...authenticated, allowTestGpay: true, getFirestore: () => { throw new Error('private credentials'); } });
  const res = createRes(); await handler(purchaseReq(validBody()), res); assert.equal(res.statusCode, 503); assert.ok(!res.body.error.includes('private'));
});

test('payment processor diagnostics never leak through an HTTP status-bearing error', async () => {
  const handler = createVerifyDipaGpayHandler({ ...authenticated, getFirestore: () => createMockFirestore(),
    chargeProductionToken: async () => { throw Object.assign(new Error('private payment token'), { status: 500 }); } });
  const res = createRes(); await handler(purchaseReq({ ...validBody(), environment: 'PRODUCTION' }), res);
  assert.equal(res.statusCode, 503); assert.ok(!res.body.error.includes('private'));
});
