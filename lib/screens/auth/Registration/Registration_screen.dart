import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/screens/auth/business_type.dart';
import 'package:locals_only/screens/auth/login/login_screen.dart';
import 'package:locals_only/screens/customer/customer_navbar/cutomer_navbar.dart';
import 'package:locals_only/screens/Business/home/home_screen.dart';
import 'package:locals_only/screens/location/location_permission_screen.dart';
import 'package:locals_only/screens/location/location_picker_screen.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:locals_only/screens/message/message_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String? preFilledEmail;

  const RegisterScreen({super.key, this.preFilledEmail});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with WidgetsBindingObserver {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _accountType = 'customer'; // 'customer' or 'business'
  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  // Document upload variables (for business users)
  File? _idDocument;
  File? _residencyDocument;

  // Location variables
  LatLng? _userLocation;
  String? _userAddress;
  bool _isLoadingLocation = false;
  bool _locationPermissionGranted = false;
  String? selectedBusinessType;

  bool get _isGoogleUser =>
      widget.preFilledEmail != null && widget.preFilledEmail!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLocationPermission();

    // Pre-fill email if provided
    if (_isGoogleUser) {
      _emailController.text = widget.preFilledEmail!;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // When app comes back to foreground, check if location permission was granted
    if (state == AppLifecycleState.resumed) {
      print('App resumed, checking location permission...');
      _checkLocationPermissionOnResume();
    }
  }

  Future<void> _checkLocationPermissionOnResume() async {
    try {
      final status = await LocationService.checkLocationPermission();
      print('Permission status on resume: $status');

      if (status == PermissionStatus.granted && !_locationPermissionGranted) {
        print('Location permission granted on resume');
        setState(() {
          _locationPermissionGranted = true;
        });
        // Fetch location now that permission is granted
        _fetchCurrentLocation();
      }
    } catch (e) {
      print('Error checking permission on resume: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    try {
      final isGranted = await LocationService.initializeLocationService();
      if (isGranted) {
        setState(() {
          _locationPermissionGranted = true;
        });
        // Automatically fetch location
        _fetchCurrentLocation();
      } else {
        setState(() {
          _locationPermissionGranted = false;
        });
      }
    } catch (e) {
      print('Error checking location permission: $e');
      setState(() {
        _locationPermissionGranted = false;
      });
    }
  }

  Future<void> _fetchCurrentLocation() async {
    if (!_locationPermissionGranted) {
      // Navigate to location permission screen
      Get.to(() => const LocationPermissionScreen());
      return;
    }

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      // First try to get fast location (cached or last known)
      Position? position = await LocationService.getFastLocation();

      // If no fast location available, get current position
      if (position == null) {
        position = await LocationService.getCurrentPosition();
      }

      if (position != null) {
        final location = LatLng(position.latitude, position.longitude);

        // Get address from coordinates
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );

        String address = 'Current Location';
        if (placemarks.isNotEmpty) {
          final placemark = placemarks.first;
          final addressParts = <String>[];

          if (placemark.street != null && placemark.street!.isNotEmpty) {
            addressParts.add(placemark.street!);
          }
          if (placemark.locality != null && placemark.locality!.isNotEmpty) {
            addressParts.add(placemark.locality!);
          }
          if (placemark.administrativeArea != null &&
              placemark.administrativeArea!.isNotEmpty) {
            addressParts.add(placemark.administrativeArea!);
          }
          if (placemark.country != null && placemark.country!.isNotEmpty) {
            addressParts.add(placemark.country!);
          }

          address = addressParts.join(', ');
        }

        setState(() {
          _userLocation = location;
          _userAddress = address;
        });
      }
    } catch (e) {
      print('Error fetching current location: $e');
      Get.snackbar(
        'Location Error',
        'Failed to get your current location. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  // Navigate to location picker to select custom location
  Future<void> _selectCustomLocation() async {
    if (!_locationPermissionGranted) {
      Get.snackbar(
        'Permission Required',
        'Please grant location permission first.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    final result = await Get.to(
      () => LocationPickerScreen(
        initialLocation: _userLocation != null
            ? '${_userLocation!.latitude},${_userLocation!.longitude}'
            : null,
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        _userLocation = result['location'] as LatLng;
        _userAddress = result['address'] as String;
      });

      print('Custom location selected: $_userAddress');
      print(
        'Coordinates: ${_userLocation!.latitude}, ${_userLocation!.longitude}',
      );
    }
  }

  // Calculate distance between two locations in miles
  double _calculateDistanceInMiles(LatLng location1, LatLng location2) {
    return Geolocator.distanceBetween(
          location1.latitude,
          location1.longitude,
          location2.latitude,
          location2.longitude,
        ) *
        0.000621371; // Convert meters to miles
  }

  // Verify selected location is within 20 miles of actual current location
  Future<bool> _verifyLocationProximity() async {
    try {
      // Get actual current location from device
      Position? currentPosition = await LocationService.getCurrentPosition();

      if (currentPosition == null) {
        Get.snackbar(
          'Location Error',
          'Unable to verify your current location. Please try again.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        return false;
      }

      final actualLocation = LatLng(
        currentPosition.latitude,
        currentPosition.longitude,
      );

      // Calculate distance between selected location and actual current location
      final distance = _calculateDistanceInMiles(
        actualLocation,
        _userLocation!,
      );

      print(
        '📍 Actual current location: ${actualLocation.latitude}, ${actualLocation.longitude}',
      );
      print(
        '📍 Selected location: ${_userLocation!.latitude}, ${_userLocation!.longitude}',
      );
      print('📏 Distance: ${distance.toStringAsFixed(2)} miles');

      if (distance > 20) {
        Get.snackbar(
          'Location Verification Failed',
          'Your selected location is ${distance.toStringAsFixed(1)} miles away from your current location. Please select a location within 20 miles.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 5),
        );
        return false;
      }

      print(
        '✅ Location verified: ${distance.toStringAsFixed(2)} miles from current location',
      );
      return true;
    } catch (e) {
      print('Error verifying location proximity: $e');
      Get.snackbar(
        'Verification Error',
        'Failed to verify your location. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return false;
    }
  }

  // Validation methods
  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Full name is required';
    }
    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }
    if (value.length < 10) {
      return 'Phone number must be at least 10 digits';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    // Password is optional for Google users
    if (_isGoogleUser) {
      return null;
    }
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    // Password is optional for Google users
    if (_isGoogleUser) {
      return null;
    }
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  // Image picker methods (only for profile picture now)
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _profileImage = File(image.path);
        });

        // Show success message
        Get.snackbar(
          'Profile Picture Uploaded',
          'Profile picture uploaded successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      print('Error picking image: $e');
      Get.snackbar(
        'Upload Error',
        'Failed to upload profile picture. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  // Document picker methods (for business verification)
  Future<void> _pickDocument(
    ImageSource source, {
    required bool isIdDocument,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          if (isIdDocument) {
            _idDocument = File(image.path);
          } else {
            _residencyDocument = File(image.path);
          }
        });

        // Show success message
        Get.snackbar(
          'Document Uploaded',
          'Document uploaded successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      print('Error picking document: $e');
      Get.snackbar(
        'Upload Error',
        'Failed to upload document. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  void _showDocumentSourceDialog({required bool isIdDocument}) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickDocument(ImageSource.camera, isIdDocument: isIdDocument);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickDocument(
                    ImageSource.gallery,
                    isIdDocument: isIdDocument,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Register customer with auto-approval
  void _registerCustomer() async {
    // Validate user location
    if (_userLocation == null || _userAddress == null) {
      Get.snackbar(
        'Location Required',
        'Please wait for your location to be detected before registering.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    // Show loading
    Get.dialog(
      Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      if (_isGoogleUser) {
        // Use Google registration method (user already authenticated)
        await FirebaseService.completeGoogleRegistration(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          accountType: _accountType,
          profileImage: _profileImage,
          status: 'verified', // Customer accounts are verified
          customerLocation: _userAddress,
          customerLatitude: _userLocation!.latitude,
          customerLongitude: _userLocation!.longitude,
        );
      } else {
        // Use regular registration method
        await FirebaseService.completeRegistration(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          accountType: _accountType,
          profileImage: _profileImage,
          status: 'verified', // Customer accounts are verified
          customerLocation: _userAddress,
          customerLatitude: _userLocation!.latitude,
          customerLongitude: _userLocation!.longitude,
        );
      }

      print('Customer registration completed successfully');
      Get.back(); // Close loading dialog

      // Navigate to customer home screen for approved customers
      Get.offAll(() => CustomCurvedNavBar());
    } catch (e) {
      Get.back(); // Close loading dialog

      // Handle specific PigeonUserDetails error
      if (e.toString().contains('PigeonUserDetails') ||
          e.toString().contains('technical issue')) {
        // Show success message for this specific error
        Get.snackbar(
          'Registration Successful',
          'Your account has been created. Please try logging in.',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 5),
        );

        // Navigate to login screen
        Get.offAll(() => const LoginScreen());
      } else {
        // Show error message for other errors
        Get.snackbar(
          'Registration Failed',
          e.toString(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
      }
    }
  }

  void _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      // Validate location for all users
      if (_userLocation == null || _userAddress == null) {
        Get.snackbar(
          'Location Required',
          'Please select your location before registering.',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      // Verify location proximity (within 20 miles) for ALL users
      final isLocationValid = await _verifyLocationProximity();
      if (!isLocationValid) {
        return; // Error message already shown in _verifyLocationProximity
      }

      if (_accountType == 'customer') {
        // Register customer directly with auto-approval
        _registerCustomer();
      } else {
        // Handle business registration with Firebase
        _registerBusiness();
      }
    }
  }

  void _registerBusiness() async {
    // Validate user location
    if (_userLocation == null || _userAddress == null) {
      Get.snackbar(
        'Location Required',
        'Please wait for your location to be detected before registering.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }
    if (selectedBusinessType == null) {
      Get.snackbar(
        'Type Required',
        'Please select your business type before registering.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    // Show loading
    Get.dialog(
      Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      if (_isGoogleUser) {
        // Use Google registration method (user already authenticated)
        await FirebaseService.completeGoogleRegistration(
          businessType: selectedBusinessType ?? '',
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          accountType: _accountType,
          profileImage: _profileImage,
          idImage: _idDocument,
          documentImage: _residencyDocument,
          status: 'pending', // Business users need approval
          businessLocation: _userAddress,
          businessLatitude: _userLocation!.latitude,
          businessLongitude: _userLocation!.longitude,
        );
      } else {
        // Use regular registration method
        await FirebaseService.completeRegistration(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          businessType: selectedBusinessType ?? '',
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          accountType: _accountType,
          profileImage: _profileImage,
          idImage: _idDocument,
          documentImage: _residencyDocument,
          status: 'pending', // Business users need approval
          businessLocation: _userAddress,
          businessLatitude: _userLocation!.latitude,
          businessLongitude: _userLocation!.longitude,
        );
      }

      // Get the registered business user ID
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        print('✅ Business registered successfully with ID: ${currentUser.uid}');
      } else {
        print('⚠️ Business registration completed but user ID not found');
      }

      print('Business registration completed successfully');
      Get.back(); // Close loading dialog

      // Check business status and navigate accordingly
      if (currentUser != null) {
        try {
          final userData = await FirebaseService.getUserFromFirestore(
            currentUser.uid,
          );
          if (userData != null) {
            print('Business user status: ${userData.status}');

            // If status is pending or rejected, redirect to MessageScreen
            if (userData.status == 'pending' || userData.status == 'rejected') {
              print(
                'Business user with status ${userData.status} - navigating to MessageScreen',
              );
              Get.offAll(
                () => MessageScreen(isVerified: false, status: userData.status),
              );
              return;
            } else if (userData.status == 'approved' || userData.status == 'verified') {
              // Business users with approved/verified status go to home screen
              print('Business user ${userData.status} - navigating to home screen');
              Get.offAll(() => const BusinessHomeScreen());
              return;
            } else {
              // Unknown status, default to MessageScreen with pending
              print(
                'Unknown business status: ${userData.status}, defaulting to pending',
              );
              Get.offAll(
                () => const MessageScreen(isVerified: false, status: 'pending'),
              );
              return;
            }
          }
        } catch (e) {
          print('Error checking business status: $e');
          // On error, navigate to MessageScreen as fallback
          Get.offAll(
            () => const MessageScreen(isVerified: false, status: 'pending'),
          );
          return;
        }
      }

      // Fallback: Navigate to home screen if user check fails
      Get.offAll(() => const BusinessHomeScreen());
    } catch (e) {
      Get.back(); // Close loading dialog

      // Show error message
      Get.snackbar(
        'Registration Failed',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      print(e);
      print('Registration Failed');
      print(e.toString());
      print('Registration Failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Appcolors.primary,
        child: Column(
          children: [
            // Top Bar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () {
                        Get.back();
                      },
                    ),
                    OutlinedButton(
                      onPressed: () {
                        Get.off(() => const LoginScreen());
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'Login',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Welcome Text
            const Text(
              'Create Your Account',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Sign up to explore offers near you and get started with your business profile.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),

            const Spacer(),

            // Form Container
            Expanded(
              flex: 9,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),

                        // Profile Image Section
                        _buildLabel('Profile Picture'),
                        const SizedBox(height: 12),
                        Center(
                          child: GestureDetector(
                            onTap: () => _showImageSourceDialog(),
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.grey[200]!,
                                  width: 2,
                                ),
                                color: Colors.grey[200],
                              ),
                              child: _profileImage != null
                                  ? ClipOval(
                                      child: Image.file(
                                        _profileImage!,
                                        width: 120,
                                        height: 120,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 40,
                                          color: Colors.grey[600],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Add Photo',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Full Name Field
                        _buildLabel('Full Name'),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _nameController,
                          hintText: 'Enter full name...',
                          validator: _validateName,
                        ),

                        const SizedBox(height: 24),

                        // Email Field
                        _buildLabel('Email Address'),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _emailController,
                          hintText: 'Enter Email Address',
                          validator: _validateEmail,
                          readOnly:
                              _isGoogleUser, // Make read-only for Google users
                        ),

                        const SizedBox(height: 24),

                        // Phone Number Field
                        _buildLabel('Phone Number'),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _phoneController,
                          hintText: 'Enter phone number...',
                          validator: _validatePhone,
                        ),

                        // Password fields (only show for non-Google users)
                        if (!_isGoogleUser) ...[
                          const SizedBox(height: 24),

                          // Password Field
                          _buildLabel('Password'),
                          const SizedBox(height: 12),
                          _buildPasswordField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            validator: _validatePassword,
                            onToggle: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),

                          const SizedBox(height: 24),

                          // Confirm Password Field
                          _buildLabel('Confirm Password'),
                          const SizedBox(height: 12),
                          _buildPasswordField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            validator: _validateConfirmPassword,
                            onToggle: () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                          ),
                        ],

                        const SizedBox(height: 32),

                        // Account Type Selection
                        const Text(
                          'Select Account Type:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Customer Radio
                        InkWell(
                          onTap: () {
                            setState(() {
                              _accountType = 'customer';
                            });
                          },
                          child: Row(
                            children: [
                              Radio<String>(
                                value: 'customer',
                                groupValue: _accountType,
                                onChanged: (value) {
                                  setState(() {
                                    _accountType = value!;
                                  });
                                },
                                activeColor: Appcolors.accentTeal,
                              ),
                              const Text(
                                'Join as a Customer',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Business Radio
                        InkWell(
                          onTap: () {
                            setState(() {
                              _accountType = 'business';
                            });
                          },
                          child: Row(
                            children: [
                              Radio<String>(
                                value: 'business',
                                groupValue: _accountType,
                                onChanged: (value) {
                                  setState(() {
                                    _accountType = value!;
                                  });
                                },
                                activeColor: Appcolors.accentTeal,
                              ),
                              const Text(
                                'Join as a Business',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Business Type Section (only for business users)
                        if (_accountType == 'business') ...[
                          _buildLabel('Business Type'),
                          const SizedBox(height: 12),
                          BusinessTypeField(
                            selectedValue: selectedBusinessType,
                            onChanged: (value) {
                              setState(() {
                                selectedBusinessType = value;
                              });
                              print('Selected: $value');
                            },
                          ),
                          const SizedBox(height: 24),

                          // Document Upload Section
                          _buildLabel('Verify Your Identity & Address'),
                          const SizedBox(height: 12),

                          // Upload ID Document
                          _buildDocumentUploadButton(
                            label: 'Upload ID',
                            hintText:
                                "Eg. Driver's Licence, Utility Bill, Student/Military/Work ID...",
                            document: _idDocument,
                            onTap: () =>
                                _showDocumentSourceDialog(isIdDocument: true),
                          ),

                          const SizedBox(height: 16),

                          // Upload Residency Document
                          _buildDocumentUploadButton(
                            label: 'Upload Document',
                            hintText:
                                'Upload Official Document To Proof Residency',
                            document: _residencyDocument,
                            onTap: () =>
                                _showDocumentSourceDialog(isIdDocument: false),
                          ),

                          const SizedBox(height: 24),
                        ],

                        // Location Section (for all users)
                        _buildLabel('Your Location'),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _selectCustomLocation,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _userLocation != null
                                    ? Appcolors.softGreen
                                    : Colors.grey[200]!,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (_isLoadingLocation) ...[
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Appcolors.softGreen,
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  Icon(
                                    Icons.location_on,
                                    color: _userLocation != null
                                        ? Appcolors.softGreen
                                        : Colors.grey[400],
                                    size: 24,
                                  ),
                                ],
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isLoadingLocation
                                            ? 'Detecting your location...'
                                            : (_userAddress ??
                                                  'Tap to select location'),
                                        style: TextStyle(
                                          color: _isLoadingLocation
                                              ? Colors.grey[600]
                                              : (_userLocation != null
                                                    ? Colors.black87
                                                    : Colors.grey[600]),
                                          fontSize: 15,
                                          fontWeight: _isLoadingLocation
                                              ? FontWeight.normal
                                              : (_userLocation != null
                                                    ? FontWeight.w500
                                                    : FontWeight.normal),
                                        ),
                                      ),
                                      if (_userLocation != null &&
                                          !_isLoadingLocation) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tap to change location',
                                          style: TextStyle(
                                            color: Appcolors.softGreen,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!_isLoadingLocation) ...[
                                  Icon(
                                    Icons.edit_location_alt,
                                    color: Appcolors.softGreen,
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Register Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Appcolors.softGreen,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'REGISTER',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Divider with text
                        // Row(
                        //   children: [
                        //     Expanded(child: Divider(color: Colors.grey[300])),
                        //     Padding(
                        //       padding: const EdgeInsets.symmetric(
                        //         horizontal: 16,
                        //       ),
                        //       child: Text(
                        //         'or Continue with',
                        //         style: TextStyle(
                        //           color: Colors.grey[500],
                        //           fontSize: 15,
                        //         ),
                        //       ),
                        //     ),
                        //     Expanded(child: Divider(color: Colors.grey[300])),
                        //   ],
                        // ),

                        // const SizedBox(height: 24),

                        // // Social Login Buttons
                        // Row(
                        //   children: [
                        //     Expanded(
                        //       child: ElevatedButton.icon(
                        //         onPressed: () {},
                        //         icon: Image.asset(
                        //           'assets/images/Google__G__logo.svg 1.png',
                        //           height: 24,
                        //           width: 24,
                        //           errorBuilder: (context, error, stackTrace) {
                        //             return const Icon(
                        //               Icons.g_mobiledata,
                        //               color: Colors.white,
                        //               size: 24,
                        //             );
                        //           },
                        //         ),
                        //         label: const Text(
                        //           'Google',
                        //           style: TextStyle(
                        //             color: Colors.white,
                        //             fontSize: 16,
                        //           ),
                        //         ),
                        //         style: ElevatedButton.styleFrom(
                        //           backgroundColor: const Color(0xFF2C2C2C),
                        //           padding: const EdgeInsets.symmetric(
                        //             vertical: 14,
                        //           ),
                        //           shape: RoundedRectangleBorder(
                        //             borderRadius: BorderRadius.circular(12),
                        //           ),
                        //         ),
                        //       ),
                        //     ),
                        //     const SizedBox(width: 16),
                        //     Expanded(
                        //       child: OutlinedButton.icon(
                        //         onPressed: () {},
                        //         icon: const Icon(
                        //           Icons.apple,
                        //           color: Colors.black,
                        //           size: 28,
                        //         ),
                        //         label: const Text(
                        //           'Apple',
                        //           style: TextStyle(
                        //             color: Colors.black,
                        //             fontSize: 16,
                        //           ),
                        //         ),
                        //         style: OutlinedButton.styleFrom(
                        //           padding: const EdgeInsets.symmetric(
                        //             vertical: 14,
                        //           ),
                        //           side: BorderSide(color: Colors.grey[300]!),
                        //           shape: RoundedRectangleBorder(
                        //             borderRadius: BorderRadius.circular(12),
                        //           ),
                        //         ),
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      readOnly: readOnly,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[600], fontSize: 15),
        filled: true,
        fillColor: Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Appcolors.accentTeal, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        hintText: '••••••••',
        hintStyle: TextStyle(color: Colors.grey[300], fontSize: 15),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Appcolors.accentTeal, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: Colors.grey[400],
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }

  Widget _buildDocumentUploadButton({
    required String label,
    required String hintText,
    required File? document,
    required VoidCallback onTap,
  }) {
    final bool isUploaded = document != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUploaded ? Appcolors.softGreen : Colors.grey[300]!,
                width: isUploaded ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hintText,
                    style: TextStyle(
                      color: isUploaded ? Colors.black87 : Colors.grey[600],
                      fontSize: 15,
                      fontWeight: isUploaded
                          ? FontWeight.w500
                          : FontWeight.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (isUploaded)
                  Icon(Icons.check_circle, color: Appcolors.softGreen, size: 24)
                else
                  Icon(Icons.upload_file, color: Colors.grey[400], size: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
