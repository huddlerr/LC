import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/services/firebase_notifications/fcm_service.dart';

/// Admin helper class for sending notifications
/// Use this in your admin panel or business dashboard
class AdminNotificationHelper {
  static final AdminNotificationHelper _instance =
      AdminNotificationHelper._internal();
  static AdminNotificationHelper get instance => _instance;
  AdminNotificationHelper._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send notification to a specific user
  Future<bool> sendToUser({
    required String userId,
    required UserType userType,
    required String title,
    required String body,
    required NotificationType type,
    String? imageUrl,
    String? route,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      await FirebaseNotificationService.instance.sendNotificationToUser(
        userId: userId,
        userType: userType,
        title: title,
        body: body,
        type: type,
        imageUrl: imageUrl,
        route: route,
        additionalData: additionalData,
      );

      debugPrint('✅ Notification sent to user: $userId');
      return true;
    } catch (e) {
      debugPrint('❌ Error sending notification to user: $e');
      return false;
    }
  }

  /// Send offer notification to nearby customers
  Future<int> sendOfferToNearbyCustomers({
    required String businessId,
    required String offerId,
    required String title,
    required String body,
    required double latitude,
    required double longitude,
    double radiusInKm = 5.0,
    String? imageUrl,
  }) async {
    try {
      // Get nearby customers (you'll need to implement geolocation query)
      // This is a simplified version - you should use GeoFlutterFire or similar
      final customersSnapshot = await _firestore
          .collection('users')
          .where('accountType', isEqualTo: 'customer')
          .limit(100)
          .get();

      final customerIds = customersSnapshot.docs.map((doc) => doc.id).toList();

      if (customerIds.isEmpty) {
        debugPrint('⚠️ No customers found to send notification');
        return 0;
      }

      await FirebaseNotificationService.instance
          .sendNotificationToMultipleUsers(
            userIds: customerIds,
            userType: UserType.customer,
            title: title,
            body: body,
            type: NotificationType.offer,
            imageUrl: imageUrl,
            route: '/customer/offer-details',
            additionalData: {
              'offerId': offerId,
              'businessId': businessId,
              'latitude': latitude,
              'longitude': longitude,
            },
          );

      debugPrint(
        '✅ Offer notification sent to ${customerIds.length} customers',
      );
      return customerIds.length;
    } catch (e) {
      debugPrint('❌ Error sending offer notification: $e');
      return 0;
    }
  }

  /// Send redemption confirmation to customer
  Future<bool> sendRedemptionConfirmation({
    required String customerId,
    required String businessName,
    required String offerTitle,
    required String redemptionCode,
  }) async {
    return await sendToUser(
      userId: customerId,
      userType: UserType.customer,
      title: '✅ Offer Redeemed Successfully',
      body: 'Your offer at $businessName has been redeemed!',
      type: NotificationType.redemption,
      route: '/customer/redemption-success',
      additionalData: {
        'businessName': businessName,
        'offerTitle': offerTitle,
        'redemptionCode': redemptionCode,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Notify business about new redemption
  Future<bool> notifyBusinessOfRedemption({
    required String businessId,
    required String customerName,
    required String offerTitle,
    required String redemptionCode,
  }) async {
    return await sendToUser(
      userId: businessId,
      userType: UserType.business,
      title: '🎉 New Redemption',
      body: '$customerName redeemed: $offerTitle',
      type: NotificationType.redemption,
      route: '/business/redemptions',
      additionalData: {
        'customerName': customerName,
        'offerTitle': offerTitle,
        'redemptionCode': redemptionCode,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Send review request to customer
  Future<bool> sendReviewRequest({
    required String customerId,
    required String businessId,
    required String businessName,
  }) async {
    return await sendToUser(
      userId: customerId,
      userType: UserType.customer,
      title: '⭐ How was your experience?',
      body: 'Share your thoughts about $businessName',
      type: NotificationType.review,
      route: '/customer/write-review',
      additionalData: {'businessId': businessId, 'businessName': businessName},
    );
  }

  /// Notify business about new review
  Future<bool> notifyBusinessOfNewReview({
    required String businessId,
    required String customerName,
    required int rating,
    required String reviewId,
  }) async {
    return await sendToUser(
      userId: businessId,
      userType: UserType.business,
      title: '⭐ New Review Received',
      body: '$customerName left a $rating-star review',
      type: NotificationType.review,
      route: '/business/reviews',
      additionalData: {
        'customerName': customerName,
        'rating': rating,
        'reviewId': reviewId,
      },
    );
  }

  /// Send account update notification
  Future<bool> sendAccountUpdateNotification({
    required String userId,
    required UserType userType,
    required String updateType,
    required String message,
  }) async {
    String title = '';
    switch (updateType) {
      case 'password':
        title = '🔒 Password Changed';
        break;
      case 'email':
        title = '📧 Email Updated';
        break;
      case 'profile':
        title = '👤 Profile Updated';
        break;
      default:
        title = '✅ Account Updated';
    }

    return await sendToUser(
      userId: userId,
      userType: userType,
      title: title,
      body: message,
      type: NotificationType.accountUpdate,
      route: userType == UserType.customer
          ? '/customer/profile'
          : '/business/profile',
      additionalData: {'updateType': updateType},
    );
  }

  /// Send system announcement to all users
  Future<int> sendSystemAnnouncement({
    required String title,
    required String body,
    required UserType targetUserType,
    String? imageUrl,
    String? route,
  }) async {
    try {
      // Get all users (paginate for large datasets)
      final usersSnapshot = await _firestore
          .collection('users')
          .where('accountType', isEqualTo: targetUserType.name)
          .limit(500)
          .get();

      final userIds = usersSnapshot.docs.map((doc) => doc.id).toList();

      if (userIds.isEmpty) {
        debugPrint('⚠️ No users found');
        return 0;
      }

      // Send in batches of 100 (FCM limit)
      int totalSent = 0;
      for (int i = 0; i < userIds.length; i += 100) {
        final batch = userIds.sublist(
          i,
          i + 100 > userIds.length ? userIds.length : i + 100,
        );

        await FirebaseNotificationService.instance
            .sendNotificationToMultipleUsers(
              userIds: batch,
              userType: targetUserType,
              title: title,
              body: body,
              type: NotificationType.systemAnnouncement,
              imageUrl: imageUrl,
              route:
                  route ??
                  (targetUserType == UserType.customer
                      ? '/customer/announcements'
                      : '/business/announcements'),
            );

        totalSent += batch.length;
        debugPrint(
          '📤 Sent announcement to batch ${i ~/ 100 + 1}: ${batch.length} users',
        );
      }

      debugPrint('✅ System announcement sent to $totalSent users');
      return totalSent;
    } catch (e) {
      debugPrint('❌ Error sending system announcement: $e');
      return 0;
    }
  }

  /// Send alert notification (high priority)
  Future<bool> sendAlertNotification({
    required String userId,
    required UserType userType,
    required String title,
    required String body,
    String? route,
    Map<String, dynamic>? additionalData,
  }) async {
    return await sendToUser(
      userId: userId,
      userType: userType,
      title: title,
      body: body,
      type: NotificationType.alert,
      route: route,
      additionalData: additionalData,
    );
  }

  /// Send admin notification
  Future<bool> sendAdminNotification({
    required String userId,
    required UserType userType,
    required String title,
    required String body,
    String? route,
    Map<String, dynamic>? additionalData,
  }) async {
    return await sendToUser(
      userId: userId,
      userType: userType,
      title: title,
      body: body,
      type: NotificationType.admin,
      route: route,
      additionalData: additionalData,
    );
  }

  /// Send notification to topic
  Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    required NotificationType type,
    String? imageUrl,
    String? route,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final success = await FCMService.instance.sendToTopic(
        topic: topic,
        title: title,
        body: body,
        data: additionalData != null
            ? {
                'type': type.name,
                if (route != null) 'route': route,
                ...additionalData,
              }
            : {'type': type.name, if (route != null) 'route': route},
        imageUrl: imageUrl,
        channelId: _getChannelId(type),
        sound: 'default',
      );

      if (success) {
        debugPrint('✅ Topic notification sent successfully: $topic');
      } else {
        debugPrint('⚠️ Failed to send topic notification: $topic');
      }

      return success;
    } catch (e) {
      debugPrint('❌ Error sending notification to topic: $e');
      return false;
    }
  }

  /// Get notification statistics for a user
  Future<Map<String, dynamic>> getUserNotificationStats(String userId) async {
    try {
      final notificationsSnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      final total = notificationsSnapshot.docs.length;
      final unread = notificationsSnapshot.docs.where((doc) {
        return (doc.data()['isRead'] as bool?) != true;
      }).length;
      final read = total - unread;

      // Count by type
      final typeCount = <String, int>{};
      for (final doc in notificationsSnapshot.docs) {
        final type = doc.data()['type'] as String? ?? 'general';
        typeCount[type] = (typeCount[type] ?? 0) + 1;
      }

      return {
        'total': total,
        'read': read,
        'unread': unread,
        'byType': typeCount,
      };
    } catch (e) {
      debugPrint('Error getting notification stats: $e');
      return {'total': 0, 'read': 0, 'unread': 0, 'byType': {}};
    }
  }

  /// Delete old notifications (cleanup)
  Future<int> deleteOldNotifications({
    required String userId,
    int daysOld = 30,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      final oldNotifications = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      final batch = _firestore.batch();
      for (final doc in oldNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      debugPrint('✅ Deleted ${oldNotifications.docs.length} old notifications');
      return oldNotifications.docs.length;
    } catch (e) {
      debugPrint('❌ Error deleting old notifications: $e');
      return 0;
    }
  }

  /// Schedule notification (requires backend with cron jobs or Cloud Scheduler)
  Future<bool> scheduleNotification({
    required String userId,
    required UserType userType,
    required String title,
    required String body,
    required NotificationType type,
    required DateTime scheduledTime,
    String? imageUrl,
    String? route,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Save scheduled notification to Firestore
      await _firestore.collection('scheduledNotifications').add({
        'userId': userId,
        'userType': userType.name,
        'title': title,
        'body': body,
        'type': type.name,
        'scheduledTime': Timestamp.fromDate(scheduledTime),
        'imageUrl': imageUrl,
        'route': route,
        'data': additionalData,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ Notification scheduled for $scheduledTime');

      // Backend cron job will process scheduled notifications
      return true;
    } catch (e) {
      debugPrint('❌ Error scheduling notification: $e');
      return false;
    }
  }

  /// Test notification (for debugging)
  Future<bool> sendTestNotification(String userId, UserType userType) async {
    return await sendToUser(
      userId: userId,
      userType: userType,
      title: '🧪 Test Notification',
      body: 'This is a test notification to verify your setup',
      type: NotificationType.general,
      additionalData: {
        'isTest': true,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Get channel ID for notification type (helper method)
  String _getChannelId(NotificationType type) {
    switch (type) {
      case NotificationType.alert:
      case NotificationType.admin:
        return 'alert_channel';
      case NotificationType.offer:
        return 'offers_channel';
      default:
        return 'general_channel';
    }
  }
}

// Example usage in admin panel or business dashboard:
/*

// Send offer to nearby customers
await AdminNotificationHelper.instance.sendOfferToNearbyCustomers(
  businessId: 'business_123',
  offerId: 'offer_456',
  title: '🍕 50% Off Pizza Tonight!',
  body: 'Limited time offer - Visit us before 10 PM',
  latitude: 24.8607,
  longitude: 67.0011,
  radiusInKm: 5.0,
  imageUrl: 'https://example.com/pizza.jpg',
);

// Send redemption confirmation
await AdminNotificationHelper.instance.sendRedemptionConfirmation(
  customerId: 'customer_123',
  businessName: 'Pizza Palace',
  offerTitle: '50% Off Large Pizza',
  redemptionCode: 'ABC123',
);

// Notify business of new review
await AdminNotificationHelper.instance.notifyBusinessOfNewReview(
  businessId: 'business_123',
  customerName: 'John Doe',
  rating: 5,
  reviewId: 'review_789',
);

// Send system announcement
await AdminNotificationHelper.instance.sendSystemAnnouncement(
  title: '🎉 New Feature Released!',
  body: 'Check out our new loyalty rewards program',
  targetUserType: UserType.customer,
  imageUrl: 'https://example.com/feature.jpg',
);

// Get notification statistics
final stats = await AdminNotificationHelper.instance.getUserNotificationStats('user_123');
print('Total: ${stats['total']}, Unread: ${stats['unread']}');

// Clean up old notifications
await AdminNotificationHelper.instance.deleteOldNotifications(
  userId: 'user_123',
  daysOld: 30,
);

*/
