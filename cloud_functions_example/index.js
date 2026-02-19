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
    const userCollection = userType === 'customer' ? 'customers' : 'businesses';
    const userDoc = await admin.firestore()
      .collection(userCollection)
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found');
    }

    const userData = userDoc.data();
    const fcmToken = userData?.fcmToken;

    if (!fcmToken) {
      throw new functions.https.HttpsError('not-found', 'User FCM token not found');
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
        type: type,
        userId: userId,
        userType: userType,
        ...(route && { route: route }),
        ...notificationData,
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
    const userCollection = userType === 'customer' ? 'customers' : 'businesses';
    const usersSnapshot = await admin.firestore()
      .collection(userCollection)
      .where(admin.firestore.FieldPath.documentId(), 'in', userIds)
      .get();

    const tokens = [];
    const validUserIds = [];

    usersSnapshot.forEach((doc) => {
      const fcmToken = doc.data()?.fcmToken;
      if (fcmToken) {
        tokens.push(fcmToken);
        validUserIds.push(doc.id);
      }
    });

    if (tokens.length === 0) {
      throw new functions.https.HttpsError('not-found', 'No valid FCM tokens found');
    }

    // Send to multiple tokens (FCM allows up to 500 tokens)
    const messages = tokens.map((token) => ({
      token: token,
      notification: {
        title: title,
        body: body,
        ...(imageUrl && { image: imageUrl }),
      },
      data: {
        type: type,
        userType: userType,
        ...(route && { route: route }),
        ...notificationData,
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
    const batches = [];
    for (let i = 0; i < messages.length; i += batchSize) {
      batches.push(messages.slice(i, i + batchSize));
    }

    const results = [];
    for (const batch of batches) {
      const response = await admin.messaging().sendAll(batch);
      results.push(response);
    }

    // Save notifications to Firestore
    const batch = admin.firestore().batch();
    validUserIds.forEach((userId) => {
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

    return { success: true, sentCount: tokens.length };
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
        type: type,
        ...(route && { route: route }),
        ...notificationData,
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
    const userCollection = userType === 'customer' ? 'customers' : 'businesses';
    const usersSnapshot = await admin.firestore()
      .collection(userCollection)
      .limit(500) // Adjust based on your needs
      .get();

    const userIds = [];
    usersSnapshot.forEach((doc) => {
      userIds.push(doc.id);
    });

    // Call sendNotificationToMultipleUsers internally
    const sendFunction = functions.https.onCall(async (data) => {
      return await exports.sendNotificationToMultipleUsers(data, context);
    });

    return await sendFunction({
      userIds: userIds,
      userType: userType,
      title: title,
      body: body,
      type: type,
      data: notificationData,
      imageUrl: imageUrl,
      route: route,
    });
  } catch (error) {
    console.error('Error sending notifications to all users:', error);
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
      .collection('customers')
      .limit(100)
      .get();

    const tokens = [];
    customersSnapshot.forEach((doc) => {
      const fcmToken = doc.data()?.fcmToken;
      if (fcmToken) {
        tokens.push(fcmToken);
      }
    });

    if (tokens.length === 0) return null;

    const message = {
      notification: {
        title: '🎉 New Offer Available!',
        body: `${offerData.title || 'Check out this new offer'}`,
        ...(offerData.imageUrl && { image: offerData.imageUrl }),
      },
      data: {
        type: 'offer',
        offerId: offerId,
        businessId: offerData.businessId || '',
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













