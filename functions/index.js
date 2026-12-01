/**
 * Dalil - Cloud Function that turns in-app notifications into FCM pushes.
 *
 * OPTIONAL: requires the Blaze plan. The app works without it (in-app
 * notifications still show). Deploy with:
 *   cd functions && npm install && firebase deploy --only functions
 *
 * How it works: every time a document appears in
 * users/{uid}/notifications/{id}, this function sends a push to that user's
 * saved FCM tokens.
 */
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

exports.sendNotification = onDocumentCreated(
  'users/{uid}/notifications/{notificationId}',
  async (event) => {
    const data = event.data.data();
    const uid = event.params.uid;

    const userDoc = await getFirestore().collection('users').doc(uid).get();
    const tokens = userDoc.get('fcmTokens') || [];
    if (tokens.length === 0) return;

    await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title: data.title, body: data.body },
      data: { type: data.type || '', relatedId: data.relatedId || '' },
    });
  }
);
