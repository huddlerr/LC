import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:locals_only/screens/auth/login/login_screen.dart';
import 'package:locals_only/screens/customer/profile/edit_customer_profile_screen.dart';
import 'package:locals_only/screens/customer/settings/about_screen.dart';
import 'package:locals_only/screens/customer/settings/change_password_screen.dart';
import 'package:locals_only/screens/customer/settings/terms_policies_screen.dart';
import 'package:locals_only/screens/notifications/notification_settings_screen.dart';
import 'package:locals_only/services/account_deletion_service.dart';
import 'package:locals_only/consts/colors.dart';

class CustomerSettingsScreen extends StatefulWidget {
  const CustomerSettingsScreen({Key? key}) : super(key: key);

  @override
  State<CustomerSettingsScreen> createState() => _CustomerSettingsScreenState();
}

class _CustomerSettingsScreenState extends State<CustomerSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.lightGray,
      appBar: AppBar(
        backgroundColor: const Color(0xFFB100B1),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // Account Setting Section
            _buildSectionHeader('Account Setting'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.person_outline,
                    title: 'Edit Profile',
                    onTap: () {
                      // TODO: Navigate to edit profile screen
                      Get.to(() => const EditCustomerProfileScreen());
                    },
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: Icons.vpn_key_outlined,
                    title: 'Change Password',
                    onTap: () {
                      Get.to(() => const ChangePasswordScreen());
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Managed Linked Accounts Section
            // _buildSectionHeader('Managed Linked Accounts'),
            // Container(
            //   margin: const EdgeInsets.symmetric(horizontal: 16),
            //   decoration: BoxDecoration(
            //     color: Colors.white,
            //     borderRadius: BorderRadius.circular(16),
            //     boxShadow: [
            //       BoxShadow(
            //         color: Colors.black.withOpacity(0.05),
            //         blurRadius: 10,
            //         offset: const Offset(0, 2),
            //       ),
            //     ],
            //   ),
            //   child: Column(
            //     children: [
            //       _buildLinkedAccountItem(
            //         icon: Icons.g_mobiledata,
            //         title: 'Google ID',
            //         subtitle: 'example@gmail.com',
            //         onTap: () {
            //           // TODO: Navigate to Google account linking
            //           Get.snackbar(
            //             'Coming Soon',
            //             'Google account linking will be available soon',
            //             snackPosition: SnackPosition.BOTTOM,
            //             backgroundColor: const Color(0xFFB100B1),
            //             colorText: Colors.white,
            //           );
            //         },
            //       ),
            //       _buildDivider(),
            //       _buildLinkedAccountItem(
            //         icon: Icons.apple,
            //         title: 'Apple ID',
            //         subtitle: 'Not Linked',
            //         onTap: () {
            //           // TODO: Navigate to Apple account linking
            //           Get.snackbar(
            //             'Coming Soon',
            //             'Apple account linking will be available soon',
            //             snackPosition: SnackPosition.BOTTOM,
            //             backgroundColor: const Color(0xFFB100B1),
            //             colorText: Colors.white,
            //           );
            //         },
            //       ),
            //     ],
            //   ),
            // ),

            // const SizedBox(height: 24),

            // Preferences Section
            _buildSectionHeader('Preferences'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.notifications_outlined,
                    title: 'Notification Settings',
                    onTap: () {
                      // TODO: Navigate to notification settings
                      Get.to(() => const NotificationSettingsScreen());
                    },
                  ),
                  _buildDivider(),
                  // _buildMenuItem(
                  //   icon: Icons.lock_outline,
                  //   title: 'Privacy & Security',
                  //   onTap: () {
                  //     Get.to(() => const PrivacySecurityScreen());
                  //   },
                  // ),
                  // _buildDivider(),
                  // _buildMenuItem(
                  //   icon: Icons.security_outlined,
                  //   title: 'Two-Factor Authentication',
                  //   onTap: () {
                  //     // TODO: Navigate to 2FA settings
                  //     Get.snackbar(
                  //       'Coming Soon',
                  //       'Two-Factor Authentication will be available soon',
                  //       snackPosition: SnackPosition.BOTTOM,
                  //       backgroundColor: const Color(0xFFB100B1),
                  //       colorText: Colors.white,
                  //     );
                  //   },
                  // ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: Icons.delete_outline,
                    title: 'Delete My Account',
                    onTap: () {
                      _showDeleteAccountDialog();
                    },
                    isDestructive: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // App Info & Help Section
            _buildSectionHeader('App Info & Help'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.people_outline,
                    title: 'About Locals Only',
                    onTap: () {
                      Get.to(() => const AboutScreen());
                    },
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    icon: Icons.description_outlined,
                    title: 'Terms & Policies',
                    onTap: () {
                      Get.to(() => const TermsPoliciesScreen());
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isDestructive ? Colors.red : Colors.black87,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isDestructive ? Colors.red : Colors.black87,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, size: 24, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Divider(height: 1, thickness: 1, color: Colors.grey[200]),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Account',
            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
          ),
          content: const Text(
            'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently removed.',
            style: TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _confirmDeleteAccount();
              },
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteAccount() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Final Confirmation',
            style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
          ),
          content: const Text(
            'This is your last chance to cancel. Are you absolutely sure you want to permanently delete your account?',
            style: TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'Yes, Delete Forever',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return; // User cancelled
    }

    // Show loading dialog
    Get.dialog(
      PopScope(
        canPop: false, // Prevent back button during deletion
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Deleting your account...',
                style: TextStyle(color: Colors.white),
              ),
              SizedBox(height: 8),
              Text(
                'This may take a few moments',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      // Re-authenticate user before deletion (Firebase requirement)
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        Get.back(); // Close loading dialog
        Get.snackbar(
          'Error',
          'No user logged in',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Show re-authentication dialog if needed
      // Note: Firebase requires recent authentication to delete account
      // For now, we'll try to delete. If it fails, user will need to re-login
      try {
        await AccountDeletionService.deleteAccount();

        Get.back(); // Close loading dialog

        // Show success message
        Get.snackbar(
          'Account Deleted',
          'Your account has been permanently deleted',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );

        // Navigate to login screen after a short delay
        Future.delayed(const Duration(seconds: 2), () {
          Get.offAll(() => const LoginScreen());
        });
      } on FirebaseAuthException catch (e) {
        Get.back(); // Close loading dialog

        if (e.code == 'requires-recent-login') {
          // User needs to re-authenticate
          Get.snackbar(
            'Re-authentication Required',
            'Please log out and log back in, then try deleting your account again. This is required for security.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 5),
          );
        } else {
          throw e;
        }
      }
    } catch (e) {
      Get.back(); // Close loading dialog

      Get.snackbar(
        'Error',
        'Failed to delete account: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }
}
