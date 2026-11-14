'use strict';
const appApi = require('firebase-admin/app');
const firestoreApi = require('firebase-admin/firestore');
const authApi = require('firebase-admin/auth');
const admin = { ...appApi, ...firestoreApi, ...authApi };
function initializeFirebase() {
  if (!appApi.getApps().length) {
    // ADC supports GOOGLE_APPLICATION_CREDENTIALS and managed workload identity.
    // No credential discovery in the repository and no JWT signer patches.
    admin.initializeApp({
      credential: appApi.applicationDefault(),
      ...(process.env.GCLOUD_PROJECT ? { projectId: process.env.GCLOUD_PROJECT } : {}),
    });
  }
  return { db: firestoreApi.getFirestore(), auth: authApi.getAuth(), admin };
}
module.exports = { initializeFirebase };
