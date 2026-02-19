import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:locals_only/screens/contact/contact_us_screen.dart';
import 'package:locals_only/screens/customer/notifications/customer_notifications_screen.dart';
import 'package:locals_only/screens/customer/settings/customer_settings_screen.dart';
import 'package:locals_only/screens/customer/profile/edit_customer_profile_screen.dart';
import 'package:locals_only/screens/customer/profile/change_location_screen.dart';
import 'package:locals_only/screens/welcome/welcome.dart'
    show LocalsOnlyWelcomeScreen;
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:locals_only/services/business_analytics_service.dart';
import 'package:locals_only/screens/Business/profile/report_issue_screen.dart';
import 'package:locals_only/consts/colors.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({Key? key}) : super(key: key);

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  final RxString _customerName = ''.obs;
  final RxString _customerEmail = ''.obs;
  final RxString _profileImageUrl = ''.obs;
  final RxBool _isLoading = true.obs;
  final RxBool _isLoggingOut = false.obs;
  final RxBool _isUploadingImage = false.obs;
  final RxString _offerFetchLocation = 'Loading...'.obs;
  final RxBool _isLoadingLocation = false.obs;
  final RxString _offerFetchCoords = ''.obs;
  final RxString _verifiedLocationName = 'Not set'.obs;
  final RxString _verifiedLocationCoords = ''.obs;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _fetchOfferLocation();
  }

  Future<void> _fetchOfferLocation() async {
    try {
      _isLoadingLocation.value = true;
      final locationName =
          await BusinessAnalyticsService.getCurrentLocationName();
      if (locationName.isNotEmpty) {
        _offerFetchLocation.value = locationName;
      } else {
        _offerFetchLocation.value = 'Location unavailable';
      }

      // Also fetch coordinates (latitude, longitude)
      final deviceLocation =
          await BusinessAnalyticsService.getCurrentLocation();
      if (deviceLocation != null) {
        final lat = deviceLocation.latitude.toStringAsFixed(6);
        final lng = deviceLocation.longitude.toStringAsFixed(6);
        _offerFetchCoords.value = 'Lat: $lat, Lng: $lng';
      } else {
        _offerFetchCoords.value = 'Lat/Lng unavailable';
      }
    } catch (e) {
      print('Error fetching offer location: $e');
      _offerFetchLocation.value = 'Location unavailable';
      _offerFetchCoords.value = 'Lat/Lng unavailable';
    } finally {
      _isLoadingLocation.value = false;
    }
  }

  Future<void> _loadUserData() async {
    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser != null) {
        final UserModel? userModel = await FirebaseService.getUserFromFirestore(
          currentUser.uid,
        );

        if (userModel != null) {
          _customerName.value = userModel.name;
          _customerEmail.value = userModel.email;
          _profileImageUrl.value = userModel.profileImagePath ?? '';

          // Set verified location (stored in Firestore)
          if ((userModel.customerLocation ?? '').isNotEmpty) {
            _verifiedLocationName.value = userModel.customerLocation!;
          } else {
            _verifiedLocationName.value = 'Not set';
          }
          if (userModel.customerLatitude != null &&
              userModel.customerLongitude != null) {
            final lat = userModel.customerLatitude!.toStringAsFixed(6);
            final lng = userModel.customerLongitude!.toStringAsFixed(6);
            _verifiedLocationCoords.value = 'Lat: $lat, Lng: $lng';
          } else {
            _verifiedLocationCoords.value = '';
          }
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );

      if (image != null) {
        _isUploadingImage.value = true;

        final currentUser = FirebaseService.currentUser;
        if (currentUser == null) return;

        // Upload to Firebase Storage
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('profile_images')
            .child('${currentUser.uid}.jpg');

        await storageRef.putFile(File(image.path));
        final downloadUrl = await storageRef.getDownloadURL();

        // Update Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({'profileImagePath': downloadUrl});

        // Update local state
        _profileImageUrl.value = downloadUrl;

        Get.snackbar(
          'Success',
          'Profile photo updated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF14B8A6),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('Error uploading image: $e');
      Get.snackbar(
        'Error',
        'Failed to update profile photo',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _isUploadingImage.value = false;
    }
  }

  Future<void> _handleLogout() async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      _isLoggingOut.value = true;
      try {
        await FirebaseAuth.instance.signOut();
        Get.offAll(() => const LocalsOnlyWelcomeScreen());
      } catch (e) {
        print('Error during logout: $e');
        Get.snackbar(
          'Error',
          'Failed to logout. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      } finally {
        _isLoggingOut.value = false;
      }
    }
  }

  void _navigateToEditProfile() async {
    await Get.to(() => const EditCustomerProfileScreen());
    // Reload user data after returning from edit screen
    _loadUserData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.lightGray,
      appBar: AppBar(
        backgroundColor: Appcolors.primary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
      ),
      body: Obx(
        () => _isLoading.value
            ? Center(child: CircularProgressIndicator(color: Appcolors.primary))
            : SingleChildScrollView(
                child: Column(
                  children: [
                    // Profile Header Card
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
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
                          // Profile Image
                          Stack(
                            children: [
                              Obx(
                                () => CircleAvatar(
                                  radius: 50,
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage:
                                      _profileImageUrl.value.isNotEmpty
                                      ? NetworkImage(_profileImageUrl.value)
                                      : null,
                                  child: _profileImageUrl.value.isEmpty
                                      ? Text(
                                          _customerName.value.isNotEmpty
                                              ? _customerName.value[0]
                                                    .toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _isUploadingImage.value
                                      ? null
                                      : _pickAndUploadImage,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Appcolors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: _isUploadingImage.value
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          )
                                        : const Icon(
                                            Icons.camera_alt,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Customer Name
                          Obx(
                            () => Text(
                              _customerName.value,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Customer Email
                          Obx(
                            () => Text(
                              _customerEmail.value,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Edit Profile Button
                          SizedBox(
                            width: double.infinity,
                            height: 45,
                            child: ElevatedButton(
                              onPressed: _navigateToEditProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Appcolors.teal,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Edit Profile',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Offers Fetch Location Card
                    // Container(
                    //   width: double.infinity,
                    //   margin: const EdgeInsets.symmetric(horizontal: 16),
                    //   padding: const EdgeInsets.all(20),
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
                    //   child: Row(
                    //     crossAxisAlignment: CrossAxisAlignment.start,
                    //     children: [
                    //       const Icon(
                    //         Icons.location_on,
                    //         color: Color(0xFFB100B1),
                    //         size: 22,
                    //       ),
                    //       const SizedBox(width: 12),
                    //       Expanded(
                    //         child: Column(
                    //           crossAxisAlignment: CrossAxisAlignment.start,
                    //           children: [
                    //             const Text(
                    //               'Offers Fetch Location',
                    //               style: TextStyle(
                    //                 fontSize: 16,
                    //                 fontWeight: FontWeight.w600,
                    //                 color: Colors.black87,
                    //               ),
                    //             ),
                    //             const SizedBox(height: 6),
                    //             Obx(() {
                    //               if (_isLoadingLocation.value) {
                    //                 return Row(
                    //                   children: const [
                    //                     SizedBox(
                    //                       width: 16,
                    //                       height: 16,
                    //                       child: CircularProgressIndicator(
                    //                         strokeWidth: 2,
                    //                       ),
                    //                     ),
                    //                     SizedBox(width: 8),
                    //                     Text(
                    //                       'Loading location...',
                    //                       style: TextStyle(
                    //                         fontSize: 14,
                    //                         color: Colors.grey,
                    //                       ),
                    //                     ),
                    //                   ],
                    //                 );
                    //               }
                    //               return Text(
                    //                 _offerFetchLocation.value,
                    //                 style: const TextStyle(
                    //                   fontSize: 15,
                    //                   fontWeight: FontWeight.w600,
                    //                   color: Colors.black87,
                    //                 ),
                    //               );
                    //             }),
                    //             const SizedBox(height: 4),
                    //             Obx(
                    //               () => Text(
                    //                 _offerFetchCoords.value,
                    //                 style: const TextStyle(
                    //                   fontSize: 12,
                    //                   color: Colors.grey,
                    //                   fontWeight: FontWeight.w500,
                    //                 ),
                    //               ),
                    //             ),
                    //             const SizedBox(height: 8),
                    //             Container(
                    //               padding: const EdgeInsets.symmetric(
                    //                 horizontal: 8,
                    //                 vertical: 4,
                    //               ),
                    //               decoration: BoxDecoration(
                    //                 color: const Color(
                    //                   0xFFB100B1,
                    //                 ).withOpacity(0.08),
                    //                 borderRadius: BorderRadius.circular(6),
                    //               ),
                    //               child: const Text(
                    //                 'Offers fetched within 20 miles of your current device location',
                    //                 style: TextStyle(
                    //                   fontSize: 11,
                    //                   color: Color(0xFFB100B1),
                    //                   fontWeight: FontWeight.w600,
                    //                 ),
                    //               ),
                    //             ),
                    //           ],
                    //         ),
                    //       ),
                    //     ],
                    //   ),
                    // ),

                    // Verified Location Card
                    // Container(
                    //   width: double.infinity,
                    //   margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    //   padding: const EdgeInsets.all(20),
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
                    //   child: Row(
                    //     crossAxisAlignment: CrossAxisAlignment.start,
                    //     children: [
                    //       const Icon(
                    //         Icons.verified_user,
                    //         color: Color(0xFF14B8A6),
                    //         size: 22,
                    //       ),
                    //       const SizedBox(width: 12),
                    //       Expanded(
                    //         child: Column(
                    //           crossAxisAlignment: CrossAxisAlignment.start,
                    //           children: [
                    //             const Text(
                    //               'Verified Location',
                    //               style: TextStyle(
                    //                 fontSize: 16,
                    //                 fontWeight: FontWeight.w600,
                    //                 color: Colors.black87,
                    //               ),
                    //             ),
                    //             const SizedBox(height: 6),
                    //             Obx(
                    //               () => Text(
                    //                 _verifiedLocationName.value,
                    //                 style: const TextStyle(
                    //                   fontSize: 15,
                    //                   fontWeight: FontWeight.w600,
                    //                   color: Colors.black87,
                    //                 ),
                    //               ),
                    //             ),
                    //             const SizedBox(height: 4),
                    //             Obx(
                    //               () => _verifiedLocationCoords.value.isEmpty
                    //                   ? const SizedBox.shrink()
                    //                   : Text(
                    //                       _verifiedLocationCoords.value,
                    //                       style: const TextStyle(
                    //                         fontSize: 12,
                    //                         color: Colors.grey,
                    //                         fontWeight: FontWeight.w500,
                    //                       ),
                    //                     ),
                    //             ),
                    //             const SizedBox(height: 8),
                    //             Container(
                    //               padding: const EdgeInsets.symmetric(
                    //                 horizontal: 8,
                    //                 vertical: 4,
                    //               ),
                    //               decoration: BoxDecoration(
                    //                 color: const Color(
                    //                   0xFF14B8A6,
                    //                 ).withOpacity(0.1),
                    //                 borderRadius: BorderRadius.circular(6),
                    //               ),
                    //               child: const Text(
                    //                 'Offers can be availed within 20 miles of this location',
                    //                 style: TextStyle(
                    //                   fontSize: 11,
                    //                   color: Color(0xFF14B8A6),
                    //                   fontWeight: FontWeight.w600,
                    //                 ),
                    //               ),
                    //             ),
                    //           ],
                    //         ),
                    //       ),
                    //     ],
                    //   ),
                    // ),

                    // Menu Options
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
                            title: 'Notifications',
                            onTap: () {
                              Get.to(() => const CustomerNotificationsScreen());
                            },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            icon: Icons.location_on_outlined,
                            title: 'Change Location',
                            onTap: () async {
                              final result = await Get.to(
                                () => const ChangeLocationScreen(),
                              );
                              // Reload user data if location was changed
                              if (result == true) {
                                _loadUserData();
                              }
                            },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            icon: Icons.bug_report_outlined,
                            title: 'Report an Issue',
                            onTap: () {
                              Get.to(() => const ReportIssueScreen());
                            },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            icon: Icons.contact_mail_outlined,
                            title: 'Contact Us',
                            onTap: () {
                              Get.to(() => const ContactUsScreen());
                            },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            icon: Icons.settings_outlined,
                            title: 'Settings',
                            onTap: () {
                              Get.to(() => const CustomerSettingsScreen());
                            },
                          ),
                          _buildDivider(),
                          Obx(
                            () => _buildMenuItem(
                              icon: Icons.logout,
                              title: 'Logout',
                              onTap: _isLoggingOut.value ? null : _handleLogout,
                              isDestructive: true,
                              showLoading: _isLoggingOut.value,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback? onTap,
    bool isDestructive = false,
    bool showLoading = false,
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
              Icon(
                icon,
                size: 24,
                color: isDestructive ? Colors.red : Colors.black87,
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
              if (showLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                  ),
                )
              else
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
}
