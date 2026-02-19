import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/services/firebase_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _currentUserId;
  UserType? _currentUserType;
  bool _isLoading = true;

  // Notification settings state
  bool _customersRedeem = true;
  bool _newReviewsRatings = true;
  bool _accountAlerts = true;
  bool _systemAnnouncements = true;
  bool _offers = true;
  bool _muteAllNotifications = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      _currentUserId =
          Get.arguments?['userId'] ?? FirebaseAuth.instance.currentUser?.uid;

      if (_currentUserId == null || _currentUserId!.isEmpty) {
        throw Exception('Unable to determine current user');
      }

      final providedType = Get.arguments?['userType'] as UserType?;
      if (providedType != null) {
        _currentUserType = providedType;
      } else {
        final user =
            await FirebaseService.getUserFromFirestore(_currentUserId!);
        _currentUserType = (user?.accountType ?? 'customer') == 'business'
            ? UserType.business
            : UserType.customer;
      }

      await _ensureSettingsDocument();
      await _loadSettings();
    } catch (e) {
      debugPrint('Error loading user data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _ensureSettingsDocument() async {
    if (_currentUserId == null || _currentUserId!.isEmpty) return;

    final docRef =
        _firestore.collection('notificationSettings').doc(_currentUserId);
    final snapshot = await docRef.get();

    if (snapshot.exists) {
      return;
    }

    final defaults = _buildDefaultSettings();
    await docRef.set(defaults);
    if (mounted) {
      setState(() {
        _applySettings(defaults);
      });
    }
  }

  Map<String, dynamic> _buildDefaultSettings() {
    final isCustomer = _currentUserType == UserType.customer;
    return {
      'userId': _currentUserId,
      'userType': (_currentUserType ?? UserType.customer).name,
      'muteAllNotifications': false,
      'customersRedeem': true,
      'newReviewsRatings': true,
      'accountAlerts': true,
      'systemAnnouncements': true,
      'offers': isCustomer,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  void _applySettings(Map<String, dynamic> settings) {
    _muteAllNotifications = settings['muteAllNotifications'] ?? false;
    _customersRedeem = settings['customersRedeem'] ?? true;
    _newReviewsRatings = settings['newReviewsRatings'] ?? true;
    _accountAlerts = settings['accountAlerts'] ?? true;
    _systemAnnouncements = settings['systemAnnouncements'] ?? true;
    _offers = settings['offers'] ?? true;
  }

  Future<void> _loadSettings() async {
    try {
      final settingsDoc = await _firestore
          .collection('notificationSettings')
          .doc(_currentUserId)
          .get();

      if (settingsDoc.exists) {
        final settings = settingsDoc.data() as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _applySettings(settings);
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.primary,
      body: Column(
        children: [
          // Header
          SafeArea(
            child: Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Text(
                    'Notification Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      children: [
                        // Notification Settings List
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 14),

                                // Mute All Notifications (at the top)
                                _buildNotificationItem(
                                  title: 'Mute All Notifications',
                                  description: 'Turn off all notifications',
                                  value: _muteAllNotifications,
                                  onChanged: (value) {
                                    setState(() {
                                      _muteAllNotifications = value;
                                      if (value) {
                                        _customersRedeem = false;
                                        _newReviewsRatings = false;
                                        _accountAlerts = false;
                                        _systemAnnouncements = false;
                                        _offers = false;
                                      }
                                    });
                                  },
                                  isMuteAll: true,
                                ),

                                const SizedBox(height: 24),

                                // Section title
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 4,
                                    bottom: 12,
                                  ),
                                  child: Text(
                                    _currentUserType == UserType.business
                                        ? 'Business Notifications'
                                        : 'Customer Notifications',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),

                                // Business-specific notifications
                                if (_currentUserType == UserType.business) ...[
                                  _buildNotificationItem(
                                    title: 'Customer Redemptions',
                                    description:
                                        'Alert me when customers redeem an offer',
                                    value: _customersRedeem,
                                    onChanged: (value) {
                                      setState(() {
                                        _customersRedeem = value;
                                        if (value)
                                          _muteAllNotifications = false;
                                      });
                                    },
                                    icon: Icons.check_circle,
                                  ),

                                  const SizedBox(height: 16),

                                  _buildNotificationItem(
                                    title: 'New Reviews & Ratings',
                                    description:
                                        'Alert me when customers leave reviews',
                                    value: _newReviewsRatings,
                                    onChanged: (value) {
                                      setState(() {
                                        _newReviewsRatings = value;
                                        if (value)
                                          _muteAllNotifications = false;
                                      });
                                    },
                                    icon: Icons.star,
                                  ),
                                ],

                                // Customer-specific notifications
                                if (_currentUserType == UserType.customer) ...[
                                  _buildNotificationItem(
                                    title: 'Special Offers',
                                    description:
                                        'Get notified about new offers near you',
                                    value: _offers,
                                    onChanged: (value) {
                                      setState(() {
                                        _offers = value;
                                        if (value)
                                          _muteAllNotifications = false;
                                      });
                                    },
                                    icon: Icons.local_offer,
                                  ),

                                  const SizedBox(height: 16),

                                  _buildNotificationItem(
                                    title: 'Redemption Updates',
                                    description:
                                        'Alert me about redemption status',
                                    value: _customersRedeem,
                                    onChanged: (value) {
                                      setState(() {
                                        _customersRedeem = value;
                                        if (value)
                                          _muteAllNotifications = false;
                                      });
                                    },
                                    icon: Icons.check_circle,
                                  ),

                                  const SizedBox(height: 16),

                                  _buildNotificationItem(
                                    title: 'Review Reminders',
                                    description:
                                        'Remind me to review my experiences',
                                    value: _newReviewsRatings,
                                    onChanged: (value) {
                                      setState(() {
                                        _newReviewsRatings = value;
                                        if (value)
                                          _muteAllNotifications = false;
                                      });
                                    },
                                    icon: Icons.rate_review,
                                  ),
                                ],

                                const SizedBox(height: 16),

                                // Common notifications
                                _buildNotificationItem(
                                  title: 'Account Alerts',
                                  description: 'Changes in profile or password',
                                  value: _accountAlerts,
                                  onChanged: (value) {
                                    setState(() {
                                      _accountAlerts = value;
                                      if (value) _muteAllNotifications = false;
                                    });
                                  },
                                  icon: Icons.person,
                                ),

                                const SizedBox(height: 16),

                                _buildNotificationItem(
                                  title: 'System Announcements',
                                  description: 'New features or app updates',
                                  value: _systemAnnouncements,
                                  onChanged: (value) {
                                    setState(() {
                                      _systemAnnouncements = value;
                                      if (value) _muteAllNotifications = false;
                                    });
                                  },
                                  icon: Icons.campaign,
                                ),

                                const SizedBox(height: 40),
                              ],
                            ),
                          ),
                        ),

                        // Action Buttons
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              top: BorderSide(color: Colors.grey[200]!),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Save Changes Button
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _saveChanges,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Appcolors.softGreen,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  child: const Text(
                                    'Save Changes',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Cancel Button
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Get.back(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.grey[600],
                                    side: BorderSide(color: Colors.grey[300]!),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isMuteAll = false,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMuteAll ? Colors.red[200]! : Colors.grey[200]!,
          width: isMuteAll ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // Icon
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: value
                    ? Appcolors.softGreen.withOpacity(0.1)
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 24,
                color: value ? Appcolors.softGreen : Colors.grey[600],
              ),
            ),
            const SizedBox(width: 16),
          ],

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isMuteAll ? Colors.red[600] : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Toggle Switch
          Switch(
            value: value,
            onChanged: _muteAllNotifications && !isMuteAll ? null : onChanged,
            activeColor: isMuteAll ? Colors.red[600] : Appcolors.softGreen,
            activeTrackColor: isMuteAll
                ? Colors.red[200]
                : Appcolors.softGreen.withOpacity(0.3),
            inactiveThumbColor: Colors.grey[300],
            inactiveTrackColor: Colors.grey[200],
          ),
        ],
      ),
    );
  }

  Future<void> _saveChanges() async {
    // Show loading indicator
    Get.dialog(
      Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      // Prepare settings data
      final settingsData = {
        'userId': _currentUserId,
        'userType': _currentUserType?.name,
        'muteAllNotifications': _muteAllNotifications,
        'customersRedeem': _customersRedeem,
        'newReviewsRatings': _newReviewsRatings,
        'accountAlerts': _accountAlerts,
        'systemAnnouncements': _systemAnnouncements,
        'offers': _offers,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await _firestore
          .collection('notificationSettings')
          .doc(_currentUserId)
          .set(settingsData, SetOptions(merge: true));

      // Update FCM topic subscriptions
      await _updateTopicSubscriptions();

      // Close loading dialog
      Get.back();

      // Show success message
      Get.snackbar(
        'Settings Saved',
        'Your notification preferences have been updated',
        backgroundColor: Appcolors.softGreen,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.check_circle, color: Colors.white),
      );

      // Navigate back
      Future.delayed(const Duration(milliseconds: 500), () {
        Get.back();
      });
    } catch (e) {
      // Close loading dialog
      Get.back();

      // Show error message
      Get.snackbar(
        'Error',
        'Failed to save settings: ${e.toString()}',
        backgroundColor: Colors.red[400],
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.error, color: Colors.white),
      );

      debugPrint('Error saving settings: $e');
    }
  }

  Future<void> _updateTopicSubscriptions() async {
    try {
      final notificationService = FirebaseNotificationService.instance;

      // Subscribe/unsubscribe based on settings
      if (_offers) {
        await notificationService.subscribeToTopic('offers');
      } else {
        await notificationService.unsubscribeFromTopic('offers');
      }

      if (_systemAnnouncements) {
        await notificationService.subscribeToTopic('announcements');
      } else {
        await notificationService.unsubscribeFromTopic('announcements');
      }

      // User type specific topics
      if (_currentUserType == UserType.customer) {
        if (_customersRedeem) {
          await notificationService.subscribeToTopic('customer_redemptions');
        } else {
          await notificationService.unsubscribeFromTopic(
            'customer_redemptions',
          );
        }
      } else if (_currentUserType == UserType.business) {
        if (_customersRedeem) {
          await notificationService.subscribeToTopic('business_redemptions');
        } else {
          await notificationService.unsubscribeFromTopic(
            'business_redemptions',
          );
        }

        if (_newReviewsRatings) {
          await notificationService.subscribeToTopic('business_reviews');
        } else {
          await notificationService.unsubscribeFromTopic('business_reviews');
        }
      }

      debugPrint('✅ Topic subscriptions updated');
    } catch (e) {
      debugPrint('Error updating topic subscriptions: $e');
    }
  }
}
