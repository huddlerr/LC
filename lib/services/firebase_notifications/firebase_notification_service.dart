import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:locals_only/services/firebase_notifications/fcm_service.dart';

/// Enum for notification types
enum NotificationType {
  alert,
  admin,
  offer,
  redemption,
  review,
  accountUpdate,
  systemAnnouncement,
  general,
}

/// Enum for user types
enum UserType { customer, business }

/// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background message: ${message.messageId}');
  await FirebaseNotificationService.instance.handleBackgroundMessage(message);
}

class FirebaseNotificationService {
  static FirebaseNotificationService? _instance;
  static FirebaseNotificationService get instance {
    _instance ??= FirebaseNotificationService._internal();
    return _instance!;
  }

  FirebaseNotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? _currentUserId;
  UserType? _currentUserType;
  bool _isInitialized = false;

  // Stream controllers for notification events
  final StreamController<Map<String, dynamic>> _notificationStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notificationStream =>
      _notificationStreamController.stream;

  /// Initialize notification service
  Future<void> initialize({
    required String userId,
    required UserType userType,
  }) async {
    if (_isInitialized) {
      debugPrint('Notification service already initialized');
      return;
    }

    try {
      _currentUserId = userId;
      _currentUserType = userType;

      // Request permission
      await _requestPermission();

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Get and save FCM token
      await _initializeFCMToken();

      // Ensure notification settings document exists
      await _ensureNotificationSettingsDoc();

      // Setup message handlers
      _setupMessageHandlers();

      // Setup token refresh listener
      _setupTokenRefreshListener();

      _isInitialized = true;
      debugPrint('✅ Notification service initialized successfully');
    } catch (e) {
      debugPrint('❌ Error initializing notification service: $e');
      rethrow;
    }
  }

  /// Request notification permissions
  Future<NotificationSettings> _requestPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint(
        'Notification permission status: ${settings.authorizationStatus}',
      );
      return settings;
    } catch (e) {
      debugPrint('Error requesting permission: $e');
      rethrow;
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    try {
      // Android initialization
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      // iOS initialization
      final iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        // onDidReceiveLocalNotification: (id, title, body, payload) async {
        //   debugPrint('iOS local notification received: $title');
        // },
      );

      final initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create notification channels for Android
      await _createNotificationChannels();

      debugPrint('✅ Local notifications initialized');
    } catch (e) {
      debugPrint('❌ Error initializing local notifications: $e');
      rethrow;
    }
  }

  /// Create Android notification channels
  Future<void> _createNotificationChannels() async {
    if (Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin != null) {
        // Alert channel
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            'alert_channel',
            'Alerts',
            description: 'Important alert notifications',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );

        // Offers channel
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            'offers_channel',
            'Offers',
            description: 'Special offers and promotions',
            importance: Importance.high,
            playSound: true,
          ),
        );

        // General channel
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            'general_channel',
            'General',
            description: 'General notifications',
            importance: Importance.defaultImportance,
            playSound: true,
          ),
        );

        debugPrint('✅ Android notification channels created');
      }
    }
  }

  /// Initialize and save FCM token
  Future<void> _initializeFCMToken() async {
    try {
      // Get FCM token
      _fcmToken = await _firebaseMessaging.getToken();

      if (_fcmToken != null && _currentUserId != null) {
        debugPrint('FCM Token: $_fcmToken');

        // Save token to Firestore
        await _saveFCMTokenToFirestore(_fcmToken!);
      } else {
        debugPrint('⚠️ FCM token or user ID is null');
      }
    } catch (e) {
      debugPrint('❌ Error getting FCM token: $e');
      rethrow;
    }
  }

  Future<void> _ensureNotificationSettingsDoc() async {
    try {
      if (_currentUserId == null) return;

      final docRef = _firestore
          .collection('notificationSettings')
          .doc(_currentUserId);
      final snapshot = await docRef.get();

      if (snapshot.exists) return;

      await docRef.set({
        'userId': _currentUserId,
        'userType': _currentUserType?.name ?? UserType.customer.name,
        'muteAllNotifications': false,
        'customersRedeem': true,
        'newReviewsRatings': true,
        'accountAlerts': true,
        'systemAnnouncements': true,
        'offers': _currentUserType == UserType.customer,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error ensuring notification settings doc: $e');
    }
  }

  /// Save FCM token to Firestore user model
  Future<void> _saveFCMTokenToFirestore(String token) async {
    try {
      if (_currentUserId == null) return;

      final payload = {
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        'platform': Platform.isIOS ? 'ios' : 'android',
      };

      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .set(payload, SetOptions(merge: true));

      // Best-effort legacy update for older collections
      final legacyCollection = _currentUserType == UserType.business
          ? 'businesses'
          : 'customers';

      try {
        await _firestore
            .collection(legacyCollection)
            .doc(_currentUserId)
            .set(payload, SetOptions(merge: true));
      } catch (_) {
        // Ignore legacy failures
      }

      debugPrint('✅ FCM token saved to Firestore');
    } catch (e) {
      debugPrint('❌ Error saving FCM token: $e');
    }
  }

  /// Setup token refresh listener
  void _setupTokenRefreshListener() {
    _firebaseMessaging.onTokenRefresh
        .listen((newToken) {
          debugPrint('FCM token refreshed: $newToken');
          _fcmToken = newToken;
          _saveFCMTokenToFirestore(newToken);
        })
        .onError((error) {
          debugPrint('Error on token refresh: $error');
        });
  }

  /// Setup message handlers
  void _setupMessageHandlers() {
    // Foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Background message opened app
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Check for initial message (app opened from terminated state)
    _checkInitialMessage();
  }

  /// Handle foreground messages
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    try {
      debugPrint('📩 Foreground message received: ${message.messageId}');

      // Check notification settings before showing
      final shouldShow = await _checkNotificationSettings(message);

      if (shouldShow) {
        // Save to Firestore
        await _saveNotificationToFirestore(message);

        // Show local notification
        await _showLocalNotification(message);

        // Emit to stream
        _notificationStreamController.add(message.data);
      } else {
        debugPrint('⚠️ Notification blocked by user settings');
      }
    } catch (e) {
      debugPrint('❌ Error handling foreground message: $e');
    }
  }

  /// Handle background messages
  Future<void> handleBackgroundMessage(RemoteMessage message) async {
    try {
      debugPrint('📩 Background message received: ${message.messageId}');

      // Save to Firestore (check settings handled by FCM topic subscription)
      await _saveNotificationToFirestore(message);
    } catch (e) {
      debugPrint('❌ Error handling background message: $e');
    }
  }

  /// Check notification settings
  Future<bool> _checkNotificationSettings(RemoteMessage message) async {
    try {
      if (_currentUserId == null) return true;

      // Get notification type from message
      final notificationType = _getNotificationTypeFromMessage(message);

      // Get user's notification settings
      final settingsDoc = await _firestore
          .collection('notificationSettings')
          .doc(_currentUserId)
          .get();

      if (!settingsDoc.exists) return true;

      final settings = settingsDoc.data() as Map<String, dynamic>;

      // Check if all notifications are muted
      if (settings['muteAllNotifications'] == true) return false;

      // Check specific notification type settings
      switch (notificationType) {
        case NotificationType.redemption:
          return settings['customersRedeem'] ?? true;
        case NotificationType.review:
          return settings['newReviewsRatings'] ?? true;
        case NotificationType.accountUpdate:
          return settings['accountAlerts'] ?? true;
        case NotificationType.systemAnnouncement:
          return settings['systemAnnouncements'] ?? true;
        case NotificationType.offer:
          return settings['offers'] ?? true;
        case NotificationType.alert:
        case NotificationType.admin:
          return true; // Critical notifications always shown
        default:
          return true;
      }
    } catch (e) {
      debugPrint('Error checking notification settings: $e');
      return true; // Default to showing notification on error
    }
  }

  /// Show local notification
  Future<void> _showLocalNotification(RemoteMessage message) async {
    try {
      final notification = message.notification;
      final data = message.data;

      if (notification == null) return;

      final notificationType = _getNotificationTypeFromMessage(message);
      final channelId = _getChannelId(notificationType);

      await _localNotifications.show(
        message.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            _getChannelName(notificationType),
            channelDescription: _getChannelDescription(notificationType),
            importance: _getImportance(notificationType),
            priority: _getPriority(notificationType),
            icon: '@mipmap/ic_launcher',
            color: const Color(0xFFB100B1),
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            subtitle: data['subtitle'],
          ),
        ),
        payload: jsonEncode(data),
      );

      debugPrint('✅ Local notification shown');
    } catch (e) {
      debugPrint('❌ Error showing local notification: $e');
    }
  }

  /// Save notification to Firestore
  Future<void> _saveNotificationToFirestore(RemoteMessage message) async {
    try {
      if (_currentUserId == null) return;

      final notificationType = _getNotificationTypeFromMessage(message);
      final data = message.data;

      final notificationData = {
        'userId': _currentUserId,
        'userType': _currentUserType?.name,
        'title': message.notification?.title ?? '',
        'body': message.notification?.body ?? '',
        'type': notificationType.name,
        'data': data,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'messageId': message.messageId,
        'imageUrl':
            message.notification?.android?.imageUrl ??
            message.notification?.apple?.imageUrl,
      };

      await _firestore.collection('notifications').add(notificationData);

      debugPrint('✅ Notification saved to Firestore');
    } catch (e) {
      debugPrint('❌ Error saving notification to Firestore: $e');
    }
  }

  /// Handle notification tap
  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('🔔 Notification tapped: ${message.messageId}');
    _navigateToScreen(message.data);
  }

  /// Handle local notification tap
  void _onNotificationTapped(NotificationResponse response) {
    try {
      if (response.payload != null) {
        final data = jsonDecode(response.payload!);
        debugPrint('🔔 Local notification tapped');
        _navigateToScreen(data);
      }
    } catch (e) {
      debugPrint('❌ Error handling notification tap: $e');
    }
  }

  /// Navigate to screen based on notification data
  void _navigateToScreen(Map<String, dynamic> data) {
    try {
      final route = data['route'] as String?;
      final type = data['type'] as String?;

      if (route != null && route.isNotEmpty) {
        // Direct route specified
        Get.toNamed(route, arguments: data);
        return;
      }

      // Route based on notification type and user type
      final notificationType = NotificationType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => NotificationType.general,
      );

      if (_currentUserType == UserType.customer) {
        _navigateCustomerRoute(notificationType, data);
      } else if (_currentUserType == UserType.business) {
        _navigateBusinessRoute(notificationType, data);
      }
    } catch (e) {
      debugPrint('❌ Error navigating to screen: $e');
    }
  }

  /// Navigate customer routes
  void _navigateCustomerRoute(
    NotificationType type,
    Map<String, dynamic> data,
  ) {
    switch (type) {
      case NotificationType.offer:
        Get.toNamed('/customer/offer-details', arguments: data);
        break;
      case NotificationType.redemption:
        Get.toNamed('/customer/redemption-success', arguments: data);
        break;
      case NotificationType.review:
        Get.toNamed('/customer/write-review', arguments: data);
        break;
      case NotificationType.accountUpdate:
        Get.toNamed('/customer/profile');
        break;
      case NotificationType.systemAnnouncement:
        Get.toNamed('/customer/announcements', arguments: data);
        break;
      case NotificationType.alert:
      case NotificationType.admin:
        Get.toNamed('/customer/notifications');
        break;
      default:
        Get.toNamed('/customer/notifications');
    }
  }

  /// Navigate business routes
  void _navigateBusinessRoute(
    NotificationType type,
    Map<String, dynamic> data,
  ) {
    switch (type) {
      case NotificationType.redemption:
        Get.toNamed('/business/redemptions', arguments: data);
        break;
      case NotificationType.review:
        Get.toNamed('/business/reviews', arguments: data);
        break;
      case NotificationType.accountUpdate:
        Get.toNamed('/business/profile');
        break;
      case NotificationType.systemAnnouncement:
        Get.toNamed('/business/announcements', arguments: data);
        break;
      case NotificationType.alert:
      case NotificationType.admin:
        Get.toNamed('/business/notifications');
        break;
      default:
        Get.toNamed('/business/notifications');
    }
  }

  /// Check for initial message when app was terminated
  Future<void> _checkInitialMessage() async {
    try {
      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('🔔 App opened from terminated state');
        // Delay navigation to ensure app is fully initialized
        Future.delayed(const Duration(milliseconds: 500), () {
          _handleNotificationTap(initialMessage);
        });
      }
    } catch (e) {
      debugPrint('❌ Error checking initial message: $e');
    }
  }

  /// Send notification to a user
  Future<void> sendNotificationToUser({
    required String userId,
    required UserType userType,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? additionalData,
    String? imageUrl,
    String? route,
  }) async {
    try {
      // Get user's FCM token
      DocumentSnapshot<Map<String, dynamic>> userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        final legacyCollection = userType == UserType.customer
            ? 'customers'
            : 'businesses';
        userDoc = await _firestore
            .collection(legacyCollection)
            .doc(userId)
            .get();
      }

      if (!userDoc.exists) {
        throw Exception('User not found');
      }

      final userData = userDoc.data();
      final fcmToken = userData?['fcmToken'] as String?;

      if (fcmToken == null || fcmToken.isEmpty) {
        throw Exception('User FCM token not found');
      }

      final allowed = await _isNotificationAllowedForUser(userId, type);
      if (!allowed) {
        debugPrint(
          '⚠️ Notification blocked by preferences for user $userId (${type.name})',
        );
        return;
      }

      // Prepare notification data
      final data = {
        'type': type.name,
        'userId': userId,
        'userType': userType.name,
        'createdAt': DateTime.now().toIso8601String(),
        if (route != null) 'route': route,
        ...?additionalData,
      };

      // Save to Firestore first
      await _firestore.collection('notifications').add({
        'userId': userId,
        'userType': userType.name,
        'title': title,
        'body': body,
        'type': type.name,
        'data': data,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'imageUrl': imageUrl,
      });

      // Send via FCM using FCMService
      try {
        final success = await FCMService.instance.sendToToken(
          token: fcmToken,
          title: title,
          body: body,
          data: data,
          imageUrl: imageUrl,
          channelId: _getChannelId(type),
          sound: 'default',
        );

        if (success) {
          debugPrint('✅ FCM notification sent successfully to user: $userId');
        } else {
          debugPrint('⚠️ Failed to send FCM notification to user: $userId');
        }
      } catch (e) {
        debugPrint('❌ Error sending FCM notification: $e');
        // Don't throw - notification is saved to Firestore even if FCM fails
      }
    } catch (e) {
      debugPrint('❌ Error sending notification: $e');
      rethrow;
    }
  }

  /// Send notification to multiple users
  Future<void> sendNotificationToMultipleUsers({
    required List<String> userIds,
    required UserType userType,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? additionalData,
    String? imageUrl,
    String? route,
  }) async {
    try {
      final tokens = <String>[];
      final validUserIds = <String>[];

      // Firestore 'in' query limit
      final userBatches = <List<String>>[];
      for (var i = 0; i < userIds.length; i += 10) {
        userBatches.add(
          userIds.sublist(i, i + 10 > userIds.length ? userIds.length : i + 10),
        );
      }

      final fetchedDocs = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final batchIds in userBatches) {
        final snapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: batchIds)
            .get();
        fetchedDocs.addAll(
          snapshot.docs.where((doc) {
            final data = doc.data();
            final accountType = (data['accountType'] as String?)?.toLowerCase();
            return accountType == userType.name;
          }),
        );
      }

      // Fallback to legacy collections for any missing docs
      final missingIds = userIds
          .where((id) => fetchedDocs.every((doc) => doc.id != id))
          .toList();
      if (missingIds.isNotEmpty) {
        final legacyCollection = userType == UserType.business
            ? 'businesses'
            : 'customers';
        final legacyBatches = <List<String>>[];
        for (var i = 0; i < missingIds.length; i += 10) {
          legacyBatches.add(
            missingIds.sublist(
              i,
              i + 10 > missingIds.length ? missingIds.length : i + 10,
            ),
          );
        }
        for (final batchIds in legacyBatches) {
          final snapshot = await _firestore
              .collection(legacyCollection)
              .where(FieldPath.documentId, whereIn: batchIds)
              .get();
          fetchedDocs.addAll(snapshot.docs);
        }
      }

      for (final doc in fetchedDocs) {
        final fcmToken = doc.data()?['fcmToken'] as String?;
        if (fcmToken == null || fcmToken.isEmpty) continue;

        final allowed = await _isNotificationAllowedForUser(doc.id, type);
        if (!allowed) continue;

        tokens.add(fcmToken);
        validUserIds.add(doc.id);
      }

      // Save notifications for all users
      final batch = _firestore.batch();
      for (final userId in validUserIds) {
        final notificationRef = _firestore.collection('notifications').doc();
        batch.set(notificationRef, {
          'userId': userId,
          'userType': userType.name,
          'title': title,
          'body': body,
          'type': type.name,
          'data': {
            'type': type.name,
            'userId': userId,
            'userType': userType.name,
            if (route != null) 'route': route,
            ...?additionalData,
          },
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
          'imageUrl': imageUrl,
        });
      }

      await batch.commit();

      debugPrint(
        '✅ Notifications saved to Firestore for ${validUserIds.length} users',
      );

      // Send via FCM using FCMService
      if (tokens.isNotEmpty) {
        try {
          final results = await FCMService.instance.sendToMultipleTokens(
            tokens: tokens,
            title: title,
            body: body,
            data: additionalData != null
                ? {
                    'type': type.name,
                    'userType': userType.name,
                    if (route != null) 'route': route,
                    ...additionalData,
                  }
                : {
                    'type': type.name,
                    'userType': userType.name,
                    if (route != null) 'route': route,
                  },
            imageUrl: imageUrl,
            channelId: _getChannelId(type),
            sound: 'default',
          );

          final successCount = results.values.where((v) => v == true).length;
          debugPrint(
            '✅ FCM notifications sent: $successCount/${tokens.length} successful',
          );
        } catch (e) {
          debugPrint('❌ Error sending FCM notifications: $e');
          // Don't throw - notifications are saved to Firestore even if FCM fails
        }
      } else {
        debugPrint('⚠️ No eligible FCM tokens found for users');
      }
    } catch (e) {
      debugPrint('❌ Error sending bulk notification: $e');
      rethrow;
    }
  }

  /// Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('✅ Subscribed to topic: $topic');
    } catch (e) {
      debugPrint('❌ Error subscribing to topic: $e');
    }
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('✅ Unsubscribed from topic: $topic');
    } catch (e) {
      debugPrint('❌ Error unsubscribing from topic: $e');
    }
  }

  String? _preferenceFieldForType(NotificationType type) {
    switch (type) {
      case NotificationType.offer:
        return 'offers';
      case NotificationType.redemption:
        return 'customersRedeem';
      case NotificationType.review:
        return 'newReviewsRatings';
      case NotificationType.accountUpdate:
        return 'accountAlerts';
      case NotificationType.systemAnnouncement:
        return 'systemAnnouncements';
      default:
        return null;
    }
  }

  Future<bool> _isNotificationAllowedForUser(
    String userId,
    NotificationType type,
  ) async {
    if (type == NotificationType.alert || type == NotificationType.admin) {
      return true;
    }

    final preferenceKey = _preferenceFieldForType(type);
    if (preferenceKey == null) {
      return true;
    }

    try {
      final doc = await _firestore
          .collection('notificationSettings')
          .doc(userId)
          .get();
      if (!doc.exists) return true;
      final data = doc.data();
      if (data == null) return true;

      if (data['muteAllNotifications'] == true) {
        return false;
      }

      if (!data.containsKey(preferenceKey)) {
        return true;
      }

      return data[preferenceKey] == true;
    } catch (e) {
      debugPrint('Error reading notification preferences: $e');
      return true;
    }
  }

  /// Get notification type from message
  NotificationType _getNotificationTypeFromMessage(RemoteMessage message) {
    final typeString = message.data['type'] as String?;
    if (typeString == null) return NotificationType.general;

    return NotificationType.values.firstWhere(
      (e) => e.name == typeString,
      orElse: () => NotificationType.general,
    );
  }

  /// Get channel ID based on notification type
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

  /// Get channel name
  String _getChannelName(NotificationType type) {
    switch (type) {
      case NotificationType.alert:
      case NotificationType.admin:
        return 'Alerts';
      case NotificationType.offer:
        return 'Offers';
      default:
        return 'General';
    }
  }

  /// Get channel description
  String _getChannelDescription(NotificationType type) {
    switch (type) {
      case NotificationType.alert:
      case NotificationType.admin:
        return 'Important alert notifications';
      case NotificationType.offer:
        return 'Special offers and promotions';
      default:
        return 'General notifications';
    }
  }

  /// Get importance level
  Importance _getImportance(NotificationType type) {
    switch (type) {
      case NotificationType.alert:
      case NotificationType.admin:
        return Importance.max;
      case NotificationType.offer:
        return Importance.high;
      default:
        return Importance.defaultImportance;
    }
  }

  /// Get priority level
  Priority _getPriority(NotificationType type) {
    switch (type) {
      case NotificationType.alert:
      case NotificationType.admin:
        return Priority.max;
      case NotificationType.offer:
        return Priority.high;
      default:
        return Priority.defaultPriority;
    }
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
      debugPrint('✅ All notifications cleared');
    } catch (e) {
      debugPrint('❌ Error clearing notifications: $e');
    }
  }

  /// Clear specific notification
  Future<void> clearNotification(int id) async {
    try {
      await _localNotifications.cancel(id);
      debugPrint('✅ Notification cleared: $id');
    } catch (e) {
      debugPrint('❌ Error clearing notification: $e');
    }
  }

  /// Get current FCM token
  String? get fcmToken => _fcmToken;

  /// Dispose service
  void dispose() {
    _notificationStreamController.close();
  }
}
