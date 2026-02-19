import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/screens/Business/profile/edit_profile_screen.dart';
import 'package:locals_only/screens/Business/profile/business_info_screen.dart';
import 'package:locals_only/screens/notifications/notification_settings_screen.dart';
import 'package:locals_only/services/account_deletion_service.dart';
import 'package:locals_only/screens/auth/auth_wrapper.dart';
import 'package:locals_only/screens/customer/settings/about_screen.dart';
import 'package:locals_only/screens/customer/settings/terms_policies_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _twoFactorEnabled = false;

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
                    'Settings',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Account Setting Section
                    _buildSection(
                      title: 'Account Setting',
                      items: [
                        _buildSettingsItem(
                          icon: Icons.person,
                          title: 'Edit Profile',
                          onTap: () => Get.to(() => const EditProfileScreen()),
                        ),
                        _buildSettingsItem(
                          icon: Icons.info,
                          title: 'Business Info',
                          onTap: () => Get.to(() => const BusinessInfoScreen()),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // Preferences Section
                    _buildSection(
                      title: 'Preferences',
                      items: [
                        _buildSettingsItem(
                          icon: Icons.notifications,
                          title: 'Notification Settings',
                          onTap: () => _showNotificationSettings(),
                        ),
                        // _buildSettingsItem(
                        //   icon: Icons.lock,
                        //   title: 'Privacy & Security',
                        //   onTap: () => _showPrivacySettings(),
                        // ),
                        // _buildSettingsItem(
                        //   icon: Icons.security,
                        //   title: 'Two-Factor Authentication',
                        //   onTap: () => _showTwoFactorSettings(),
                        // ),
                        _buildSettingsItem(
                          icon: Icons.delete,
                          title: 'Delete My Account',
                          onTap: () => _showDeleteAccountDialog(),
                          isDestructive: true,
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // App Info & Help Section
                    _buildSection(
                      title: 'App Info & Help',
                      items: [
                        _buildSettingsItem(
                          icon: Icons.people,
                          title: 'About Locals Only',
                          onTap: () => _showAboutDialog(),
                        ),
                        _buildSettingsItem(
                          icon: Icons.description,
                          title: 'Terms & Policies',
                          onTap: () => _showTermsAndPolicies(),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final isLast = index == items.length - 1;

              return Column(
                children: [
                  item,
                  if (!isLast)
                    Divider(
                      height: 1,
                      color: Colors.grey[200],
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDestructive ? Colors.red[50] : Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isDestructive ? Colors.red[600] : Colors.grey[600],
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isDestructive ? Colors.red[600] : Colors.black87,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
          ],
        ),
      ),
    );
  }

  // Settings Actions
  void _showNotificationSettings() {
    Get.to(() => const NotificationSettingsScreen());
  }

  void _showPrivacySettings() {
    Get.snackbar(
      'Privacy & Security',
      'Privacy settings functionality coming soon!',
      backgroundColor: Appcolors.softGreen,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
    );
  }

  void _showTwoFactorSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Two-Factor Authentication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enable two-factor authentication for enhanced security.',
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Enable 2FA'),
              value: _twoFactorEnabled,
              onChanged: (value) {
                setState(() {
                  _twoFactorEnabled = value;
                });
              },
              activeColor: Appcolors.softGreen,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Get.snackbar(
                '2FA Updated',
                'Two-factor authentication settings updated',
                backgroundColor: Appcolors.softGreen,
                colorText: Colors.white,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Appcolors.softGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Account',
          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
        ),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently removed. ',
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
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    // Show final confirmation dialog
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
            'This is your last chance to cancel. Are you absolutely sure you want to permanently delete your account and all associated data?',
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

      // Try to delete account
      // Note: Firebase requires recent authentication to delete account
      // If it fails, user will need to re-login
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

        // Navigate to auth wrapper (which will show login screen) after a short delay
        Future.delayed(const Duration(seconds: 2), () {
          Get.offAll(() => const AuthWrapper());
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

  void _showAboutDialog() {
    Get.to(() => const AboutScreen());
  }

  void _showTermsAndPolicies() {
    Get.to(() => const TermsPoliciesScreen());
  }
}
