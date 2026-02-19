/**
 * Firebase Cloud Functions for sending FCM notifications
 * 
 * This is the RECOMMENDED way to send notifications in production.
 * Service account keys should NEVER be stored in client-side code.
 * 
 * Setup:
 * 1. Install Firebase CLI: npm install -g firebase-tools
 * 2. Initialize Firebase Functions: firebase init functions
 * 3. Install dependencies: cd functions && npm install
 * 4. Deploy: firebase deploy --only functions
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

// Initialize Firebase Admin SDK
admin.initializeApp();

const USERS_COLLECTION = 'users';
const LEGACY_COLLECTIONS = {
  customer: 'customers',
  business: 'businesses',
};

const PREFERENCE_FIELDS = {
  offer: 'offers',
  redemption: 'customersRedeem',
  review: 'newReviewsRatings',
  accountUpdate: 'accountAlerts',
  systemAnnouncement: 'systemAnnouncements',
};

const CRITICAL_TYPES = new Set(['alert', 'admin']);

function chunkArray(array, size) {
  const chunks = [];
  for (let i = 0; i < array.length; i += size) {
    chunks.push(array.slice(i, i + size));
  }
  return chunks;
}

async function getUserDocument(userId, userType) {
  const userDoc = await admin.firestore()
    .collection(USERS_COLLECTION)
    .doc(userId)
    .get();

  if (userDoc.exists) {
    return userDoc;
  }

  const legacyCollection = LEGACY_COLLECTIONS[userType];
  if (!legacyCollection) {
    return userDoc;
  }

  return admin.firestore().collection(legacyCollection).doc(userId).get();
}

async function getUserDocsForIds(userIds, userType) {
  const docs = [];
  const missingIds = new Set(userIds);

  const batches = chunkArray(userIds, 10);
  for (const batch of batches) {
    const snapshot = await admin.firestore()
      .collection(USERS_COLLECTION)
      .where(admin.firestore.FieldPath.documentId(), 'in', batch)
      .get();

    snapshot.forEach((doc) => {
      const data = doc.data();
      if (!data) return;
      if (data.accountType && data.accountType !== userType) return;
      docs.push(doc);
      missingIds.delete(doc.id);
    });
  }

  if (missingIds.size > 0) {
    const legacyCollection = LEGACY_COLLECTIONS[userType];
    if (legacyCollection) {
      const legacyBatches = chunkArray(Array.from(missingIds), 10);
      for (const batch of legacyBatches) {
        const snapshot = await admin.firestore()
          .collection(legacyCollection)
          .where(admin.firestore.FieldPath.documentId(), 'in', batch)
          .get();
        snapshot.forEach((doc) => docs.push(doc));
      }
    }
  }

  return docs;
}

async function shouldSendNotification(userId, type) {
  if (!type || CRITICAL_TYPES.has(type)) {
    return true;
  }

  const preferenceField = PREFERENCE_FIELDS[type];
  if (!preferenceField) {
    return true;
  }

  const settingsDoc = await admin.firestore()
    .collection('notificationSettings')
    .doc(userId)
    .get();

  if (!settingsDoc.exists) {
    return true;
  }

  const settings = settingsDoc.data() || {};
  if (settings.muteAllNotifications) {
    return false;
  }

  if (!(preferenceField in settings)) {
    return true;
  }

  return settings[preferenceField] === true;
}

async function sendNotificationsByUserIds({
  userIds,
  userType,
  title,
  body,
  type,
  notificationData = {},
  imageUrl,
  route,
}) {
  if (!userIds || userIds.length === 0) {
    return { sentCount: 0 };
  }

  const docs = await getUserDocsForIds(userIds, userType);
  const tokens = [];
  const validUserIds = [];

  for (const doc of docs) {
    const fcmToken = doc.data()?.fcmToken;
    if (!fcmToken) continue;

    const allowed = await shouldSendNotification(doc.id, type);
    if (!allowed) continue;

    tokens.push(fcmToken);
    validUserIds.push(doc.id);
  }

  if (tokens.length === 0) {
    return { sentCount: 0 };
  }

  const messages = tokens.map((token) => ({
    token,
    notification: {
      title,
      body,
      ...(imageUrl && { image: imageUrl }),
    },
    data: {
      type: String(type || ''),
      userType: String(userType || ''),
      ...(route && { route: String(route) }),
      ...Object.fromEntries(
        Object.entries(notificationData || {}).map(([k, v]) => [k, String(v)])
      ),
    },
    android: {
      priority: 'high',
      notification: {
        channelId: getChannelId(type),
        sound: 'default',
        color: '#B100B1',
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
          badge: 1,
        },
      },
    },
  }));

  const batchSize = 500;
  for (let i = 0; i < messages.length; i += batchSize) {
    const batch = messages.slice(i, i + batchSize);
    await admin.messaging().sendAll(batch);
  }

  const batch = admin.firestore().batch();
  validUserIds.forEach((userId) => {
    const notificationRef = admin.firestore().collection('notifications').doc();
    batch.set(notificationRef, {
      userId,
      userType,
      title,
      body,
      type,
      data: { type, userId, userType, route, ...notificationData },
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      imageUrl,
    });
  });

  await batch.commit();

  return { sentCount: validUserIds.length };
}


/**
 * Send notification to a single user
 * 
 * Call from client:
 * const sendNotification = functions.httpsCallable('sendNotification');
 * await sendNotification({
 *   userId: 'user123',
 *   userType: 'customer',
 *   title: 'Hello',
 *   body: 'World',
 *   type: 'offer',
 *   data: { offerId: 'offer123' }
 * });
 */
exports.sendNotification = functions.https.onCall(async (data, context) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { userId, userType, title, body, type, data: notificationData, imageUrl, route } = data;

  try {
    // Get user's FCM token
    const userDoc = await getUserDocument(userId, userType);

    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found');
    }

    const userData = userDoc.data();
    const fcmToken = userData?.fcmToken;

    if (!fcmToken) {
      throw new functions.https.HttpsError('not-found', 'User FCM token not found');
    }

    const allowed = await shouldSendNotification(userId, type);
    if (!allowed) {
      return {
        success: false,
        skipped: true,
        reason: 'blocked_by_preferences',
      };
    }

    // Prepare notification payload
    const message = {
      token: fcmToken,
      notification: {
        title: title,
        body: body,
        ...(imageUrl && { image: imageUrl }),
      },
      data: {
        type: String(type || ''),
        userId: String(userId || ''),
        userType: String(userType || ''),
        ...(route && { route: String(route) }),
        ...Object.fromEntries(
          Object.entries(notificationData || {}).map(([k, v]) => [k, String(v)])
        ),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: getChannelId(type),
          sound: 'default',
          color: '#B100B1',
          ...(imageUrl && { image: imageUrl }),
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
            ...(imageUrl && { 'mutable-content': true }),
          },
        },
        ...(imageUrl && {
          fcm_options: {
            image: imageUrl,
          },
        }),
      },
    };

    // Send notification
    const response = await admin.messaging().send(message);

    // Save notification to Firestore
    await admin.firestore().collection('notifications').add({
      userId: userId,
      userType: userType,
      title: title,
      body: body,
      type: type,
      data: { type, userId, userType, route, ...notificationData },
      isRead: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      imageUrl: imageUrl,
      messageId: response,
    });

    return { success: true, messageId: response };
  } catch (error) {
    console.error('Error sending notification:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send notification to multiple users
 */
exports.sendNotificationToMultipleUsers = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { userIds, userType, title, body, type, data: notificationData, imageUrl, route } = data;

  try {
    const result = await sendNotificationsByUserIds({
      userIds,
      userType,
      title,
      body,
      type,
      notificationData,
      imageUrl,
      route,
    });

    return {
      success: true,
      sentCount: result.sentCount,
      message: result.sentCount === 0 ? 'No eligible recipients found' : undefined,
    };
  } catch (error) {
    console.error('Error sending notifications:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send notification to a topic
 */
exports.sendNotificationToTopic = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { topic, title, body, type, data: notificationData, imageUrl, route } = data;

  try {
    const message = {
      topic: topic,
      notification: {
        title: title,
        body: body,
        ...(imageUrl && { image: imageUrl }),
      },
      data: {
        type: String(type || ''),
        ...(route && { route: String(route) }),
        ...Object.fromEntries(
          Object.entries(notificationData || {}).map(([k, v]) => [k, String(v)])
        ),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: getChannelId(type),
          sound: 'default',
          color: '#B100B1',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
          },
        },
      },
    };

    const response = await admin.messaging().send(message);
    return { success: true, messageId: response };
  } catch (error) {
    console.error('Error sending topic notification:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send notification to all users of a specific type
 */
exports.sendNotificationToAllUsers = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { userType, title, body, type, data: notificationData, imageUrl, route } = data;

  try {
    const usersSnapshot = await admin.firestore()
      .collection(USERS_COLLECTION)
      .where('accountType', '==', userType)
      .limit(500)
      .get();

    const tokens = [];
    const validUserIds = [];

    usersSnapshot.forEach((doc) => {
      const fcmToken = doc.data()?.fcmToken;
      if (!fcmToken) {
        return;
      }

      tokens.push({ token: fcmToken, userId: doc.id });
    });

    const filteredTokens = [];
    const filteredUserIds = [];
    for (const entry of tokens) {
      const allowed = await shouldSendNotification(entry.userId, type);
      if (!allowed) continue;
      filteredTokens.push(entry.token);
      filteredUserIds.push(entry.userId);
    }

    if (filteredTokens.length === 0) {
      return { success: true, sentCount: 0, message: 'No eligible users found' };
    }

    // Send to multiple tokens (FCM allows up to 500 tokens)
    const messages = filteredTokens.map((token) => ({
      token: token,
      notification: {
        title: title,
        body: body,
        ...(imageUrl && { image: imageUrl }),
      },
      data: {
        type: String(type || ''),
        userType: String(userType || ''),
        ...(route && { route: String(route) }),
        ...Object.fromEntries(
          Object.entries(notificationData || {}).map(([k, v]) => [k, String(v)])
        ),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: getChannelId(type),
          sound: 'default',
          color: '#B100B1',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
          },
        },
      },
    }));

    // Send in batches of 500 (FCM limit)
    const batchSize = 500;
    const messageBatches = [];
    for (let i = 0; i < messages.length; i += batchSize) {
      messageBatches.push(messages.slice(i, i + batchSize));
    }

    const results = [];
    for (const batch of messageBatches) {
      const response = await admin.messaging().sendAll(batch);
      results.push(response);
    }

    // Save notifications to Firestore
    const batch = admin.firestore().batch();
    filteredUserIds.forEach((userId) => {
      const notificationRef = admin.firestore().collection('notifications').doc();
      batch.set(notificationRef, {
        userId: userId,
        userType: userType,
        title: title,
        body: body,
        type: type,
        data: { type, userId, userType, route, ...notificationData },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        imageUrl: imageUrl,
      });
    });
    await batch.commit();

    return { success: true, sentCount: filteredTokens.length };
  } catch (error) {
    console.error('Error sending notifications to all users:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send special offer notification to opted-in customers
 */
exports.sendSpecialOfferNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const {
    offerId,
    businessId,
    title,
    body,
    imageUrl,
    route = '/customer/offer-details',
    data: extraData = {},
  } = data;

  if (!offerId || !title || !body) {
    throw new functions.https.HttpsError('invalid-argument', 'offerId, title, and body are required');
  }

  try {
    const settingsSnapshot = await admin.firestore()
      .collection('notificationSettings')
      .where('userType', '==', 'customer')
      .where('muteAllNotifications', '==', false)
      .where('offers', '==', true)
      .limit(500)
      .get();

    let targetUserIds = settingsSnapshot.docs.map((doc) => doc.id);

    if (targetUserIds.length === 0) {
      const fallbackSnapshot = await admin.firestore()
        .collection(USERS_COLLECTION)
        .where('accountType', '==', 'customer')
        .limit(200)
        .get();
      targetUserIds = fallbackSnapshot.docs.map((doc) => doc.id);
    }

    const result = await sendNotificationsByUserIds({
      userIds: targetUserIds,
      userType: 'customer',
      title,
      body,
      type: 'offer',
      imageUrl,
      route,
      notificationData: {
        offerId: String(offerId),
        ...(businessId && { businessId: String(businessId) }),
        ...extraData,
      },
    });

    return { success: true, sentCount: result.sentCount };
  } catch (error) {
    console.error('Error sending special offer notification:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send account alert notification to a specific user respecting preferences
 */
exports.sendAccountAlertNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const {
    userId,
    userType = 'customer',
    title,
    body,
    route,
    data: extraData = {},
  } = data;

  if (!userId || !title || !body) {
    throw new functions.https.HttpsError('invalid-argument', 'userId, title, and body are required');
  }

  try {
    const result = await sendNotificationsByUserIds({
      userIds: [userId],
      userType,
      title,
      body,
      type: 'accountUpdate',
      route: route || (userType === 'business' ? '/business/profile' : '/customer/profile'),
      notificationData: extraData,
    });

    return { success: true, sentCount: result.sentCount };
  } catch (error) {
    console.error('Error sending account alert:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});

/**
 * Send system announcement honoring user preferences
 */
exports.sendSystemAnnouncementNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const {
    userType = 'customer',
    title,
    body,
    imageUrl,
    route,
    data: extraData = {},
  } = data;

  if (!title || !body) {
    throw new functions.https.HttpsError('invalid-argument', 'title and body are required');
  }

  try {
    const settingsSnapshot = await admin.firestore()
      .collection('notificationSettings')
      .where('userType', '==', userType)
      .where('muteAllNotifications', '==', false)
      .where('systemAnnouncements', '==', true)
      .limit(500)
      .get();

    const targetUserIds = settingsSnapshot.docs.map((doc) => doc.id);

    const result = await sendNotificationsByUserIds({
      userIds: targetUserIds,
      userType,
      title,
      body,
      type: 'systemAnnouncement',
      imageUrl,
      route,
      notificationData: extraData,
    });

    return { success: true, sentCount: result.sentCount };
  } catch (error) {
    console.error('Error sending system announcement:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});
/**
 * Helper function to get channel ID based on notification type
 */
function getChannelId(type) {
  switch (type) {
    case 'alert':
    case 'admin':
      return 'alert_channel';
    case 'offer':
      return 'offers_channel';
    default:
      return 'general_channel';
  }
}

/**
 * Example: Send notification when a new offer is created
 * This is a Firestore trigger that automatically sends notifications
 */
exports.onOfferCreated = functions.firestore
  .document('offers/{offerId}')
  .onCreate(async (snap, context) => {
    const offerData = snap.data();
    const offerId = context.params.offerId;

    // Get nearby customers (you'll need to implement geolocation logic)
    // For now, sending to all customers as an example
    const customersSnapshot = await admin.firestore()
      .collection(USERS_COLLECTION)
      .where('accountType', '==', 'customer')
      .limit(100)
      .get();

    const tokens = [];
    for (const doc of customersSnapshot.docs) {
      const fcmToken = doc.data()?.fcmToken;
      if (!fcmToken) continue;
      const allowed = await shouldSendNotification(doc.id, 'offer');
      if (!allowed) continue;
      tokens.push(fcmToken);
    }

    if (tokens.length === 0) return null;

    const message = {
      notification: {
        title: '🎉 New Offer Available!',
        body: `${offerData.title || 'Check out this new offer'}`,
        ...(offerData.imageUrl && { image: offerData.imageUrl }),
      },
      data: {
        type: String('offer'),
        offerId: String(offerId || ''),
        businessId: String(offerData?.businessId || ''),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'offers_channel',
          sound: 'default',
          color: '#B100B1',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
          },
        },
      },
    };

    // Send to multiple tokens
    const messages = tokens.map((token) => ({ ...message, token }));
    
    // Send in batches
    const batchSize = 500;
    for (let i = 0; i < messages.length; i += batchSize) {
      const batch = messages.slice(i, i + batchSize);
      await admin.messaging().sendAll(batch);
    }

    return null;
  });



