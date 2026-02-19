import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/controllers/edit_profile_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:locals_only/screens/Business/profile/profile_screen.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Get pre-initialized controller
    final controller = Get.find<EditProfileController>(tag: 'edit_profile');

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
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Get.back(),
                          icon: const Icon(
                            Icons.arrow_back_ios,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Edit Profile',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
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
              child: Form(
                key: controller.formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),

                      // Email Field (Read-only)
                      _buildLabel('Email'),
                      const SizedBox(height: 8),
                      _buildDisabledTextField(
                        controller: controller.emailController,
                        hintText: 'Your email address',
                      ),

                      const SizedBox(height: 20),

                      // Mobile Number Field
                      _buildLabel('Mobile Number'),
                      const SizedBox(height: 8),
                      _buildTextField(
                        controller: controller.mobileController,
                        hintText: '+02 238839349',
                        validator: controller.validateMobile,
                        keyboardType: TextInputType.phone,
                      ),

                      const SizedBox(height: 20),

                      // New Password Field
                      _buildLabel('New Password'),
                      const SizedBox(height: 8),
                      Obx(
                        () => _buildPasswordField(
                          controller: controller.newPasswordController,
                          hintText: 'Enter your new password...',
                          validator: controller.validateNewPassword,
                          obscureText: controller.obscureNewPassword.value,
                          onToggleVisibility:
                              controller.toggleNewPasswordVisibility,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Confirm New Password Field
                      _buildLabel('Confirm New Password'),
                      const SizedBox(height: 8),
                      Obx(
                        () => _buildPasswordField(
                          controller: controller.confirmPasswordController,
                          hintText: 'Confirm your new password...',
                          validator: controller.validateConfirmPassword,
                          obscureText: controller.obscureConfirmPassword.value,
                          onToggleVisibility:
                              controller.toggleConfirmPasswordVisibility,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Update Button
                      Obx(
                        () => SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : () async {
                                    print('🔄 Starting profile update...');
                                    final success = await controller
                                        .updateProfile();
                                    print('📊 Profile update result: $success');
                                    if (success) {
                                      print(
                                        '✅ Profile update successful, navigating back...',
                                      );
                                      // Add a small delay to ensure snackbar is shown
                                      await Future.delayed(
                                        const Duration(milliseconds: 500),
                                      );

                                      // Try different navigation methods
                                      print('🔄 Attempting navigation...');
                                      try {
                                        // Try Navigator.pop first
                                        print('🔄 Trying Navigator.pop()...');
                                        Navigator.of(context).pop();
                                        print('✅ Navigator.pop() successful');
                                      } catch (e) {
                                        print('❌ Navigator.pop() failed: $e');
                                        try {
                                          // Fallback to Get.back()
                                          print('🔄 Trying Get.back()...');
                                          Get.back();
                                          print('✅ Get.back() successful');
                                        } catch (e2) {
                                          print('❌ Get.back() failed: $e2');
                                          // Final fallback - use Get.off to replace current screen
                                          print(
                                            '🔄 Using Get.off() as final fallback...',
                                          );
                                          Get.off(() => const ProfileScreen());
                                        }
                                      }
                                    } else {
                                      print('❌ Profile update failed');
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Appcolors.softGreen,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: Appcolors.softGreen.withOpacity(0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: controller.isLoading.value
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Update',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Cancel Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          onPressed: () => Get.back(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Appcolors.softGreen,
                            side: BorderSide(
                              color: Appcolors.softGreen,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Error Message Display
                      Obx(() {
                        if (controller.errorMessage.value.isNotEmpty) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'Update Failed',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: controller.clearError,
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  controller.errorMessage.value,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 14,
                                  ),
                                ),
                                if (controller.needsReAuthentication) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        await FirebaseAuth.instance.signOut();
                                        Get.offAllNamed('/welcome');
                                      },
                                      icon: const Icon(Icons.logout, size: 16),
                                      label: const Text(
                                        'Logout and Login Again',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                        elevation: 2,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[400]),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Appcolors.softGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildDisabledTextField({
    required TextEditingController controller,
    required String hintText,
  }) {
    return TextFormField(
      controller: controller,
      enabled: false,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        suffixIcon: Icon(Icons.lock_outline, color: Colors.grey[500], size: 20),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required String? Function(String?) validator,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[400]),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Appcolors.softGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        suffixIcon: IconButton(
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText ? Icons.visibility_off : Icons.visibility,
            color: Colors.grey[600],
          ),
        ),
      ),
    );
  }
}
