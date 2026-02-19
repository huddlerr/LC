import 'package:flutter/material.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locals_only/screens/Business/profile/edit_profile_screen.dart';
import 'package:locals_only/screens/Business/profile/business_info_screen.dart';
import 'package:locals_only/screens/notifications/notifications_screen.dart';
import 'package:locals_only/screens/contact/contact_us_screen.dart';
import 'package:locals_only/screens/settings/settings_screen.dart';
import 'package:locals_only/screens/welcome/welcome.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/screens/Business/notifications/send_notification_screen.dart';
import 'package:locals_only/screens/Business/profile/report_issue_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final RxString _businessName = ''.obs;
  final RxString _memberSince = ''.obs;
  final RxString _profileImageUrl = ''.obs;
  final RxBool _isVerified = false.obs;
  final RxBool _isLoading = true.obs;
  final RxBool _isLoggingOut = false.obs;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      _isLoading.value = true;

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _isLoading.value = false;
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        // Get business name
        _businessName.value = userData['name'] ?? 'Business Name';

        // Get member since date
        final createdAt = userData['createdAt'];
        if (createdAt != null) {
          DateTime createdDate;
          if (createdAt is Timestamp) {
            createdDate = createdAt.toDate();
          } else if (createdAt is String) {
            createdDate = DateTime.parse(createdAt);
          } else {
            createdDate = DateTime.now();
          }

          _memberSince.value = 'Member since ${createdDate.year}';
        } else {
          _memberSince.value = 'Member since ${DateTime.now().year}';
        }

        // Get profile image
        _profileImageUrl.value = userData['profileImagePath'] ?? '';

        // Check if verified (business users are typically verified)
        _isVerified.value =
            userData['status'] == 'approved' ||
            userData['status'] == 'verified';
      } else {
        _businessName.value = 'Business Name';
        _memberSince.value = 'Member since ${DateTime.now().year}';
        _isVerified.value = false;
      }
    } catch (e) {
      print('❌ Error fetching user data: $e');
      _businessName.value = 'Business Name';
      _memberSince.value = 'Member since ${DateTime.now().year}';
      _isVerified.value = false;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logout Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  shape: BoxShape.circle,
                ),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.blue[300]!, width: 2),
                  ),
                  child: Icon(Icons.logout, color: Colors.blue[600], size: 30),
                ),
              ),

              const SizedBox(height: 24),

              // Title
              const Text(
                'Are You Sure You Want To Logout',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Description
              const Text(
                'Logging out will end your current session. You\'ll need to sign in again to access your account.',
                style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.4),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: Obx(
                  () => ElevatedButton(
                    onPressed: _isLoggingOut.value
                        ? null
                        : () async {
                            Navigator.of(context).pop(); // Close dialog
                            await _performLogout();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isLoggingOut.value
                          ? Colors.grey
                          : Appcolors.softGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoggingOut.value
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close dialog
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                    side: BorderSide(color: Colors.grey[300]!),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _performLogout() async {
    try {
      // Set loading state
      _isLoggingOut.value = true;

      await FirebaseService.signOut();

      // Show success message
      Get.snackbar(
        'Logged Out',
        'You have been successfully logged out',
        backgroundColor: Appcolors.softGreen,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );

      // Navigate to welcome screen
      Get.offAll(() => const LocalsOnlyWelcomeScreen());
    } catch (e) {
      // Reset loading state
      _isLoggingOut.value = false;

      Get.snackbar(
        'Logout Failed',
        'An error occurred while logging out. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Purple Background - Fills entire screen
          Container(
            width: double.infinity,
            height: double.infinity,
            color: Appcolors.primary,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // White Content Container - Positioned above purple background
          Positioned(
            top: 120, // Start below the header
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, -1),
                  ),
                ],
              ),
              child: Obx(() {
                if (_isLoading.value) {
                  return _buildLoadingWidget();
                } else {
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profile Card
                        _buildProfileCard(),

                        const SizedBox(height: 30),

                        // Navigation List
                        _buildNavigationList(),
                      ],
                    ),
                  );
                }
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 50),
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
            strokeWidth: 3,
          ),
          const SizedBox(height: 20),
          Text(
            'Loading profile...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Profile Picture
          GestureDetector(
            onTap: () {
              Get.to(() => const BusinessInfoScreen());
            },
            child: Stack(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey[200],
                  ),
                  child: Obx(() {
                    if (_profileImageUrl.value.isNotEmpty) {
                      return ClipOval(
                        child: Image.network(
                          _profileImageUrl.value,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.business,
                              size: 40,
                              color: Colors.grey[600],
                            );
                          },
                        ),
                      );
                    } else {
                      return Icon(
                        Icons.business,
                        size: 40,
                        color: Colors.grey[600],
                      );
                    }
                  }),
                ),
                // Camera overlay
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.grey[600],
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Business Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Business Name
                Obx(
                  () => Text(
                    _businessName.value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),

                const SizedBox(height: 2),
                Obx(
                  () => Text(
                    _memberSince.value,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
                // Verification Status and Member Since
                Row(
                  children: [
                    Obx(
                      () => _isVerified.value
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Appcolors.softGreen,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Verified',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    if (_isVerified.value) const SizedBox(width: 8),
                  ],
                ),

                const SizedBox(height: 16),

                // Edit Profile Button
                ElevatedButton(
                  onPressed: () {
                    Get.to(() => const EditProfileScreen());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Appcolors.softGreen,
                    foregroundColor: Colors.white,
                    elevation: 7,
                    shadowColor: Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    minimumSize: const Size(double.infinity, 40),
                  ),
                  child: const Text(
                    'Edit Profile',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationList() {
    final List<Map<String, dynamic>> menuItems = [
      {
        'icon': Icons.info_outline,
        'title': 'Business Info',
        'onTap': () {
          Get.to(() => const BusinessInfoScreen());
        },
      },
      {
        'icon': Icons.notifications_outlined,
        'title': 'Notifications',
        'onTap': () {
          Get.to(() => const NotificationsScreen());
        },
      },
      // {
      //   'icon': Icons.send_outlined,
      //   'title': 'Send Notification',
      //   'onTap': () {
      //     Get.to(() => const SendNotificationScreen());
      //   },
      // },
      {
        'icon': Icons.bug_report_outlined,
        'title': 'Report an Issue',
        'onTap': () {
          Get.to(() => const ReportIssueScreen());
        },
      },
      {
        'icon': Icons.contact_support_outlined,
        'title': 'Contact Us',
        'onTap': () {
          Get.to(() => const ContactUsScreen());
        },
      },
      {
        'icon': Icons.settings_outlined,
        'title': 'Settings',
        'onTap': () {
          Get.to(() => const SettingsScreen());
        },
      },
      {'icon': Icons.logout, 'title': 'Logout', 'onTap': _handleLogout},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: menuItems.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final isLast = index == menuItems.length - 1;

          return Column(
            children: [
              ListTile(
                leading: Icon(item['icon'], color: Colors.grey[700], size: 24),
                title: Text(
                  item['title'],
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey,
                  size: 16,
                ),
                onTap: item['onTap'],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  color: Colors.grey.withOpacity(0.2),
                  indent: 20,
                  endIndent: 20,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
