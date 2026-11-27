'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
process.env.GCLOUD_PROJECT = 'demo-functions';
process.env.GEMINI_API_KEYS = 'fake-key-one,fake-key-two';
const backend = require('../index');
test('deployed entry point loads without local secrets and exports HTTP functions', () => {
  for (const name of ['askGemini', 'keyPoolStatus', 'verifyDipaGpayPurchase']) assert.equal(typeof backend[name], 'function');
});
