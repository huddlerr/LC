import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/widgets/dailog_widget.dart';
import 'package:locals_only/screens/auth/auth_wrapper.dart';
import 'package:locals_only/screens/Business/home/home_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class MessageScreen extends StatefulWidget {
  final bool isVerified;
  final String? status; // 'verified', 'pending', 'rejected'

  const MessageScreen({super.key, this.isVerified = true, this.status});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  File? _idImage;
  File? _documentImage;
  final ImagePicker _picker = ImagePicker();
  bool _showUploadValidation = false;

  Future<void> _handleLogout() async {
    try {
      // Show loading indicator
      Get.dialog(
        Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
          ),
        ),
        barrierDismissible: false,
      );

      // Sign out from Firebase
      await FirebaseService.signOut();

      // Close loading dialog
      Get.back();

      // Show success message
      Get.snackbar(
        'Logged Out',
        'You have been successfully logged out',
        backgroundColor: Appcolors.softGreen,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );

      // Navigate to AuthWrapper which will redirect to welcome screen
      Get.offAll(() => const AuthWrapper());
    } catch (e) {
      // Close loading dialog if it's still open
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      // Show error message
      Get.snackbar(
        'Logout Failed',
        'An error occurred while logging out. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 3),
      );
    }
  }

  // Image picker methods
  Future<void> _pickImage(String imageType) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          if (imageType == 'id') {
            _idImage = File(image.path);
          } else {
            _documentImage = File(image.path);
          }
          _showUploadValidation = false;
        });

        Get.snackbar(
          'Success',
          'Image selected successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to pick image: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Show re-upload dialog
  void _showReUploadDialog() {
    showCustomDialog(
      context: context,
      title: 'Re-Upload Documents',
      data: [
        UploadField(
          label: 'ID Card',
          placeholder: 'Tap to upload ID card',
          selectedFile: _idImage?.path.split('/').last,
          isRequired: true,
          showError: _showUploadValidation,
          errorText: 'Please upload your ID card',
          onUpload: () => _pickImage('id'),
        ),
        UploadField(
          label: 'Proof of Residence',
          placeholder: 'Tap to upload proof of residence',
          selectedFile: _documentImage?.path.split('/').last,
          isRequired: true,
          showError: _showUploadValidation,
          errorText: 'Please upload proof of residence',
          onUpload: () => _pickImage('document'),
        ),
      ],
      buttons: [DialogButton(text: 'Verify', onPressed: _handleReUpload)],
      onClose: () {
        setState(() {
          _idImage = null;
          _documentImage = null;
          _showUploadValidation = false;
        });
      },
    );
  }

  // Handle re-upload process
  Future<void> _handleReUpload() async {
    if (_idImage == null || _documentImage == null) {
      setState(() {
        _showUploadValidation = true;
      });
      Get.snackbar(
        'Upload Required',
        'Please upload both ID card and proof of residence',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      // Show loading dialog
      Get.dialog(
        Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
          ),
        ),
        barrierDismissible: false,
      );

      // Get current user
      final user = FirebaseService.currentUser;
      if (user == null) {
        Get.back(); // Close loading
        Get.snackbar(
          'Error',
          'User not found. Please login again.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      print('Starting re-upload process for user: ${user.uid}');

      // Upload images to Firebase Storage
      String? idImageUrl;
      String? documentImageUrl;

      if (_idImage != null) {
        print('Uploading ID image...');
        idImageUrl = await FirebaseService.uploadImage(
          imageFile: _idImage!,
          userId: user.uid,
          imageType: 'id',
        );
        print('ID image uploaded: $idImageUrl');
      }

      if (_documentImage != null) {
        print('Uploading document image...');
        documentImageUrl = await FirebaseService.uploadImage(
          imageFile: _documentImage!,
          userId: user.uid,
          imageType: 'document',
        );
        print('Document image uploaded: $documentImageUrl');
      }

      // Update user status to pending and image URLs
      await FirebaseService.updateUserStatusAndDocuments(
        uid: user.uid,
        status: 'pending',
        idImageUrl: idImageUrl,
        documentImageUrl: documentImageUrl,
      );

      Get.back(); // Close loading dialog
      Get.back(); // Close upload dialog

      // Show success message
      Get.snackbar(
        'Success',
        'Documents uploaded successfully. Your status has been updated to pending.',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );

      // Reload the screen with updated status
      await Future.delayed(const Duration(seconds: 1));
      _reloadScreenWithUpdatedStatus();
    } catch (e) {
      Get.back(); // Close loading dialog
      Get.snackbar(
        'Error',
        'Failed to upload documents: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Reload screen with updated user data
  Future<void> _reloadScreenWithUpdatedStatus() async {
    try {
      final user = FirebaseService.currentUser;
      if (user != null) {
        final userData = await FirebaseService.getUserFromFirestore(user.uid);
        if (userData != null) {
          // Navigate to updated message screen with new status
          Get.offAll(
            () => MessageScreen(
              isVerified: userData.status == 'verified',
              status: userData.status,
            ),
          );
        }
      }
    } catch (e) {
      print('Error reloading screen: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Appcolors.primary,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Appcolors.cream),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      backgroundColor: Appcolors.primary,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 150),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: SafeArea(
                      child: Column(
                        children: [
                          SizedBox(height: 40),

                          // Conditional content based on verification status
                          if (widget.status == 'verified' ||
                              widget.isVerified) ...[
                            // Success Screen
                            Image.asset(
                              'assets/images/check_circle (1).png',
                              height: 250,
                              width: 250,
                            ),
                            SizedBox(height: 20),
                            Text(
                              'Congratulations !',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'You Have Successfully Created Your Account.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black54,
                              ),
                            ),
                            Spacer(),
                            // Continue Button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  // Navigate to business home screen for verified users
                                  Get.offAll(() => const BusinessHomeScreen());
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Appcolors.softGreen,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'Continue',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                          ] else if (widget.status == 'pending') ...[
                            // Pending Screen
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.hourglass_empty,
                                color: Colors.white,
                                size: 60,
                              ),
                            ),
                            SizedBox(height: 30),
                            Text(
                              'Verification Pending',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 15),
                            Text(
                              'Your account is currently under review.\nWe\'ll notify you once the verification is complete.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black54,
                                height: 1.4,
                              ),
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.orange[200]!),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: Colors.orange[700],
                                    size: 20,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Verification usually takes 24-48 hours',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.orange[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Spacer(),

                            // Check Status Button
                            // SizedBox(
                            //   width: double.infinity,
                            //   child: ElevatedButton(
                            //     onPressed: () {
                            //       // Navigate back to login or check status
                            //     },
                            //     style: ElevatedButton.styleFrom(
                            //       backgroundColor: Colors.orange,
                            //       padding: const EdgeInsets.symmetric(
                            //         vertical: 16,
                            //       ),
                            //       shape: RoundedRectangleBorder(
                            //         borderRadius: BorderRadius.circular(12),
                            //       ),
                            //       elevation: 0,
                            //     ),
                            //     child: const Text(
                            //       'Check Status',
                            //       style: TextStyle(
                            //         color: Colors.white,
                            //         fontSize: 16,
                            //         fontWeight: FontWeight.bold,
                            //         letterSpacing: 1,
                            //       ),
                            //     ),
                            //   ),
                            // ),
                            SizedBox(height: 12),

                            // Contact Support Button
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () {
                                  // Navigate to support
                                },
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.orange),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'Contact Support',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            // Failure Screen
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 60,
                              ),
                            ),
                            SizedBox(height: 30),
                            Text(
                              'Verification Unsuccessful',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 15),
                            Text(
                              'We couldn\'t verify your details this time.\nDon\'t worry, you can try again.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black54,
                                height: 1.4,
                              ),
                            ),
                            SizedBox(height: 20),
                            Text(
                              'Reason: Proof of residence didn\'t match your entered address.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            // Spacer(),

                            // // Re-Upload Documents Button
                            // SizedBox(
                            //   width: double.infinity,
                            //   child: ElevatedButton(
                            //     onPressed: _showReUploadDialog,
                            //     style: ElevatedButton.styleFrom(
                            //       backgroundColor: Appcolors.softGreen,
                            //       padding: const EdgeInsets.symmetric(
                            //         vertical: 16,
                            //       ),
                            //       shape: RoundedRectangleBorder(
                            //         borderRadius: BorderRadius.circular(12),
                            //       ),
                            //       elevation: 0,
                            //     ),
                            //     child: const Text(
                            //       'Re-Upload Documents',
                            //       style: TextStyle(
                            //         color: Colors.white,
                            //         fontSize: 16,
                            //         fontWeight: FontWeight.bold,
                            //         letterSpacing: 1,
                            //       ),
                            //     ),
                            //   ),
                            // ),

                            // SizedBox(height: 12),

                            // // Contact Support Button
                            // SizedBox(
                            //   width: double.infinity,
                            //   child: OutlinedButton(
                            //     onPressed: () {
                            //       // Navigate to support
                            //     },
                            //     style: OutlinedButton.styleFrom(
                            //       side: BorderSide(color: Appcolors.softGreen),
                            //       padding: const EdgeInsets.symmetric(
                            //         vertical: 16,
                            //       ),
                            //       shape: RoundedRectangleBorder(
                            //         borderRadius: BorderRadius.circular(12),
                            //       ),
                            //     ),
                            //     child: Text(
                            //       'Contact Support',
                            //       style: TextStyle(
                            //         color: Appcolors.softGreen,
                            //         fontSize: 16,
                            //         fontWeight: FontWeight.bold,
                            //         letterSpacing: 1,
                            //       ),
                            //     ),
                            //   ),
                            // ),
                          ],

                          SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
