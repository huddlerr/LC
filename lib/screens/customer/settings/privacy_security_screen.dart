import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/services/firebase_service.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _currentUserId;
  bool _isLoading = true;

  // Privacy settings state
  bool _profileVisibility = true;
  bool _locationSharing = true;
  bool _showPhoneNumber = false;
  bool _showEmail = false;
  bool _allowFriendRequests = true;
  bool _dataAnalytics = true;
  bool _personalizedAds = false;

  // Security settings state
  bool _twoFactorAuth = false;
  bool _loginNotifications = true;
  bool _biometricAuth = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser != null) {
        _currentUserId = currentUser.uid;
        await _loadSettings();
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSettings() async {
    try {
      if (_currentUserId == null) return;

      final settingsDoc = await _firestore
          .collection('privacySettings')
          .doc(_currentUserId)
          .get();

      if (settingsDoc.exists) {
        final settings = settingsDoc.data() as Map<String, dynamic>;
        setState(() {
          _profileVisibility = settings['profileVisibility'] ?? true;
          _locationSharing = settings['locationSharing'] ?? true;
          _showPhoneNumber = settings['showPhoneNumber'] ?? false;
          _showEmail = settings['showEmail'] ?? false;
          _allowFriendRequests = settings['allowFriendRequests'] ?? true;
          _dataAnalytics = settings['dataAnalytics'] ?? true;
          _personalizedAds = settings['personalizedAds'] ?? false;
          _twoFactorAuth = settings['twoFactorAuth'] ?? false;
          _loginNotifications = settings['loginNotifications'] ?? true;
          _biometricAuth = settings['biometricAuth'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB100B1),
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
                    'Privacy & Security',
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
                        // Settings List
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 14),

                                // Privacy Section
                                _buildSectionTitle('Privacy'),
                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.person_outline,
                                  title: 'Profile Visibility',
                                  description:
                                      'Control who can see your profile information',
                                  value: _profileVisibility,
                                  onChanged: (value) {
                                    setState(() {
                                      _profileVisibility = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.location_on_outlined,
                                  title: 'Location Sharing',
                                  description:
                                      'Allow businesses to see your location for nearby offers',
                                  value: _locationSharing,
                                  onChanged: (value) {
                                    setState(() {
                                      _locationSharing = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.phone_outlined,
                                  title: 'Show Phone Number',
                                  description:
                                      'Display your phone number on your profile',
                                  value: _showPhoneNumber,
                                  onChanged: (value) {
                                    setState(() {
                                      _showPhoneNumber = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.email_outlined,
                                  title: 'Show Email Address',
                                  description:
                                      'Display your email address on your profile',
                                  value: _showEmail,
                                  onChanged: (value) {
                                    setState(() {
                                      _showEmail = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.people_outline,
                                  title: 'Allow Friend Requests',
                                  description:
                                      'Let other users send you friend requests',
                                  value: _allowFriendRequests,
                                  onChanged: (value) {
                                    setState(() {
                                      _allowFriendRequests = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 24),

                                // Data & Analytics Section
                                _buildSectionTitle('Data & Analytics'),
                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.analytics_outlined,
                                  title: 'Data Analytics',
                                  description:
                                      'Help us improve the app by sharing usage data',
                                  value: _dataAnalytics,
                                  onChanged: (value) {
                                    setState(() {
                                      _dataAnalytics = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.ads_click_outlined,
                                  title: 'Personalized Ads',
                                  description:
                                      'Show ads based on your interests and activity',
                                  value: _personalizedAds,
                                  onChanged: (value) {
                                    setState(() {
                                      _personalizedAds = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 24),

                                // Security Section
                                _buildSectionTitle('Security'),
                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.security_outlined,
                                  title: 'Two-Factor Authentication',
                                  description:
                                      'Add an extra layer of security to your account',
                                  value: _twoFactorAuth,
                                  onChanged: (value) {
                                    setState(() {
                                      _twoFactorAuth = value;
                                    });
                                    if (value) {
                                      _showTwoFactorDialog();
                                    }
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.notifications_active_outlined,
                                  title: 'Login Notifications',
                                  description:
                                      'Get notified when someone logs into your account',
                                  value: _loginNotifications,
                                  onChanged: (value) {
                                    setState(() {
                                      _loginNotifications = value;
                                    });
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildSettingItem(
                                  icon: Icons.fingerprint_outlined,
                                  title: 'Biometric Authentication',
                                  description:
                                      'Use fingerprint or face ID to unlock the app',
                                  value: _biometricAuth,
                                  onChanged: (value) {
                                    setState(() {
                                      _biometricAuth = value;
                                    });
                                    if (value) {
                                      _showBiometricDialog();
                                    }
                                  },
                                ),

                                const SizedBox(height: 24),

                                // Account Actions Section
                                _buildSectionTitle('Account Actions'),
                                const SizedBox(height: 16),

                                _buildActionItem(
                                  icon: Icons.block_outlined,
                                  title: 'Blocked Users',
                                  description: 'Manage users you have blocked',
                                  onTap: () {
                                    Get.snackbar(
                                      'Coming Soon',
                                      'Blocked users management will be available soon',
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: const Color(0xFFB100B1),
                                      colorText: Colors.white,
                                    );
                                  },
                                ),

                                const SizedBox(height: 16),

                                _buildActionItem(
                                  icon: Icons.download_outlined,
                                  title: 'Download My Data',
                                  description:
                                      'Request a copy of your account data',
                                  onTap: () {
                                    Get.snackbar(
                                      'Coming Soon',
                                      'Data export will be available soon',
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: const Color(0xFFB100B1),
                                      colorText: Colors.white,
                                    );
                                  },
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
                                    backgroundColor: const Color(0xFFB100B1),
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[200]!,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: value
                  ? const Color(0xFFB100B1).withOpacity(0.1)
                  : Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 24,
              color: value ? const Color(0xFFB100B1) : Colors.grey[600],
            ),
          ),
          const SizedBox(width: 16),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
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
            onChanged: onChanged,
            activeColor: const Color(0xFFB100B1),
            activeTrackColor:
                const Color(0xFFB100B1).withOpacity(0.3),
            inactiveThumbColor: Colors.grey[300],
            inactiveTrackColor: Colors.grey[200],
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 24,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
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

            // Arrow
            Icon(
              Icons.chevron_right,
              color: Colors.grey[400],
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    // Show loading indicator
    Get.dialog(
      Center(
        child: CircularProgressIndicator(
          valueColor:
              const AlwaysStoppedAnimation<Color>(Color(0xFFB100B1)),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      if (_currentUserId == null) return;

      // Prepare settings data
      final settingsData = {
        'profileVisibility': _profileVisibility,
        'locationSharing': _locationSharing,
        'showPhoneNumber': _showPhoneNumber,
        'showEmail': _showEmail,
        'allowFriendRequests': _allowFriendRequests,
        'dataAnalytics': _dataAnalytics,
        'personalizedAds': _personalizedAds,
        'twoFactorAuth': _twoFactorAuth,
        'loginNotifications': _loginNotifications,
        'biometricAuth': _biometricAuth,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await _firestore
          .collection('privacySettings')
          .doc(_currentUserId)
          .set(settingsData, SetOptions(merge: true));

      // Close loading dialog
      Get.back();

      // Show success message
      Get.snackbar(
        'Settings Saved',
        'Your privacy and security preferences have been updated',
        backgroundColor: const Color(0xFFB100B1),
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

  void _showTwoFactorDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Two-Factor Authentication',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Two-factor authentication adds an extra layer of security to your account. You\'ll need to enter a code from your authenticator app when logging in.',
            style: TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _twoFactorAuth = false;
                });
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Get.snackbar(
                  'Coming Soon',
                  'Two-factor authentication setup will be available soon',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: const Color(0xFFB100B1),
                  colorText: Colors.white,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB100B1),
                foregroundColor: Colors.white,
              ),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  void _showBiometricDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Biometric Authentication',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Biometric authentication allows you to unlock the app using your fingerprint or face ID for faster and more secure access.',
            style: TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _biometricAuth = false;
                });
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Get.snackbar(
                  'Coming Soon',
                  'Biometric authentication setup will be available soon',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: const Color(0xFFB100B1),
                  colorText: Colors.white,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB100B1),
                foregroundColor: Colors.white,
              ),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }
}

