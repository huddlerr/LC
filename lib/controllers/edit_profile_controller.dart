import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locals_only/screens/notifications/admin_notifications.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';

class EditProfileController extends GetxController {
  // Form Controllers
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Reactive State Variables
  final RxBool isLoading = false.obs;
  final RxBool obscureNewPassword = true.obs;
  final RxBool obscureConfirmPassword = true.obs;
  final RxString errorMessage = ''.obs;

  // Form Key for validation
  final formKey = GlobalKey<FormState>();

  @override
  void onInit() {
    super.onInit();
    loadUserData();
  }

  @override
  void onClose() {
    emailController.dispose();
    mobileController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }

  /// Load current user data into form fields
  Future<void> loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        // Load email (read-only) and mobile number
        emailController.text = user.email ?? '';
        mobileController.text = userData['phone'] ?? '';
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
      errorMessage.value = 'Failed to load user data';
    }
  }

  /// Toggle password visibility for new password field
  void toggleNewPasswordVisibility() {
    obscureNewPassword.value = !obscureNewPassword.value;
  }

  /// Toggle password visibility for confirm password field
  void toggleConfirmPasswordVisibility() {
    obscureConfirmPassword.value = !obscureConfirmPassword.value;
  }

  /// Validate mobile number field
  String? validateMobile(String? value) {
    if (value == null || value.isEmpty) {
      return 'Mobile number is required';
    }
    if (value.length < 10) {
      return 'Please enter a valid mobile number';
    }
    return null;
  }

  /// Validate new password field
  String? validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validate confirm password field
  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != newPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Update user profile
  Future<bool> updateProfile() async {
    if (!formKey.currentState!.validate()) return false;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Update password (required)
      print('🔒 Updating password...');
      await user.updatePassword(newPasswordController.text).then((val) async {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'phone': mobileController.text.trim(),
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .then((val) {
              Get.showSnackbar(
                GetSnackBar(
                  title: 'Success',
                  message: 'Profile updated successfully!',
                  backgroundColor: Colors.green,
                  snackPosition: SnackPosition.TOP,
                  duration: const Duration(seconds: 3),
                  margin: const EdgeInsets.all(16),
                  borderRadius: 8,
                ),
              );

              // Send security notification about password change to all devices
              // where this business account is logged in.
              AdminNotificationHelper.instance
                  .sendAccountUpdateNotification(
                userId: user.uid,
                userType: UserType.business,
                updateType: 'password',
                message:
                    'Your password was changed. If this wasn\'t you, please secure your account immediately.',
              ).then((success) {
                if (success) {
                  print(
                    '✅ Business password-change notification sent for user ${user.uid}',
                  );
                } else {
                  print(
                    '⚠️ Business password-change notification failed for user ${user.uid}',
                  );
                }
              }).catchError((e) {
                print(
                  '❌ Error sending business password-change notification: $e',
                );
              });
            });
      });

      // Show success message using Get.showSnackbar

      return true;
    } catch (e) {
      print('❌ Error updating profile: $e');

      String errorMsg = 'Failed to update profile';
      if (e.toString().contains('email-already-in-use')) {
        errorMsg = 'This email is already in use by another account';
      } else if (e.toString().contains('requires-recent-login')) {
        errorMsg =
            'Security: Please log out and log in again to update your email or password';
      } else if (e.toString().contains('invalid-email')) {
        errorMsg = 'Please enter a valid email address';
      } else if (e.toString().contains('weak-password')) {
        errorMsg = 'Password is too weak. Please choose a stronger password';
      } else if (e.toString().contains('user-mismatch')) {
        errorMsg = 'Authentication error. Please log out and log in again';
      } else if (e.toString().contains('user-not-found')) {
        errorMsg = 'User not found. Please log out and log in again';
      } else if (e.toString().contains('invalid-credential')) {
        errorMsg = 'Invalid credentials. Please log out and log in again';
      }

      print('❌ Detailed error: ${e.toString()}');

      errorMessage.value = errorMsg;

      Get.snackbar(
        'Error',
        errorMsg,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );

      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Clear all form fields
  void clearForm() {
    emailController.clear();
    mobileController.clear();
    newPasswordController.clear();
    confirmPasswordController.clear();
    errorMessage.value = '';
  }

  /// Reset form to original values
  Future<void> resetForm() async {
    await loadUserData();
    newPasswordController.clear();
    confirmPasswordController.clear();
    errorMessage.value = '';
  }

  /// Check if user needs to re-authenticate
  bool get needsReAuthentication {
    return errorMessage.value.contains('requires-recent-login') ||
        errorMessage.value.contains('user-mismatch') ||
        errorMessage.value.contains('invalid-credential');
  }

  /// Clear error message
  void clearError() {
    errorMessage.value = '';
  }
}
