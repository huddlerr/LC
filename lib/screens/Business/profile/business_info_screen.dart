import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:image_picker/image_picker.dart';
import 'package:locals_only/screens/auth/business_type.dart';
import 'package:locals_only/screens/location/location_picker_screen.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:io';

class BusinessInfoScreen extends StatefulWidget {
  const BusinessInfoScreen({super.key});

  @override
  State<BusinessInfoScreen> createState() => _BusinessInfoScreenState();
}

class _BusinessInfoScreenState extends State<BusinessInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _addressController = TextEditingController();

  String _selectedCategory = 'Restaurant';
  String _profileImageUrl = '';
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  // Map related variables
  double? _selectedLatitude;
  double? _selectedLongitude;

  @override
  void initState() {
    super.initState();
    _loadBusinessData();
  }

  // Map business type variations to our comprehensive list
  String _mapBusinessType(String businessType) {
    // Check if the business type exists in the comprehensive list
    if (BusinessTypeData.categories.contains(businessType)) {
      return businessType;
    }

    final type = businessType.toLowerCase();

    // Handle common variations and map to closest match
    if (type.contains('cafe') || type.contains('coffee')) {
      return 'Coffee Shop';
    } else if (type.contains('restaurant') || type.contains('dining')) {
      return 'Restaurant';
    } else if (type.contains('fast food') || type.contains('fastfood')) {
      return 'Fast Food';
    } else if (type.contains('bakery') || type.contains('bread')) {
      return 'Bakery';
    } else if (type.contains('pizza')) {
      return 'Pizza Place';
    } else if (type.contains('ice cream') || type.contains('dessert')) {
      return 'Ice Cream Shop';
    } else if (type.contains('clothing') || type.contains('fashion')) {
      return 'Clothing Store';
    } else if (type.contains('shoes') || type.contains('footwear')) {
      return 'Shoe Store';
    } else if (type.contains('electronics') || type.contains('tech')) {
      return 'Electronics Store';
    } else if (type.contains('gym') || type.contains('fitness')) {
      return 'Gym';
    } else if (type.contains('spa') || type.contains('salon')) {
      return 'Spa';
    } else if (type.contains('pharmacy') || type.contains('drug')) {
      return 'Pharmacy';
    } else if (type.contains('cinema') || type.contains('movie')) {
      return 'Movie Theater';
    }

    // Default fallback
    return 'Restaurant';
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadBusinessData() async {
    try {
      setState(() => _isLoading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        _businessNameController.text = userData['name'] ?? '';
        final businessType = userData['businessType'] ?? 'Restaurant';
        // Handle category mapping for common variations
        _selectedCategory = _mapBusinessType(businessType);
        _profileImageUrl = userData['profileImagePath'] ?? '';

        // Load location data
        final latitude = userData['businessLatitude'];
        final longitude = userData['businessLongitude'];
        final location = userData['businessLocation'];

        if (latitude != null && longitude != null) {
          _selectedLatitude = latitude.toDouble();
          _selectedLongitude = longitude.toDouble();

          // If location name is empty or contains coordinates, get address from coordinates
          if (location == null ||
              location.isEmpty ||
              _isCoordinateString(location)) {
            await _getAddressFromCoordinates(
              _selectedLatitude!,
              _selectedLongitude!,
            );
          } else {
            _addressController.text = location;
          }
        } else if (location != null &&
            location.isNotEmpty &&
            !_isCoordinateString(location)) {
          _addressController.text = location;
        }
      }
    } catch (e) {
      print('Error loading business data: $e');
      Get.snackbar(
        'Error',
        'Failed to load business data',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveBusinessInfo() async {
    print('Save button pressed - starting validation');

    if (!_formKey.currentState!.validate()) {
      print('Form validation failed');
      return;
    }

    if (_selectedLatitude == null || _selectedLongitude == null) {
      print('Location not selected');
      Get.snackbar(
        'Location Required',
        'Please select your business location',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    try {
      print('Starting save process...');
      setState(() => _isSaving = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('No user found');
        return;
      }

      print('Updating Firestore...');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'name': _businessNameController.text.trim(),
            'businessType': _selectedCategory,
            'businessLocation': _addressController.text.trim(),
            'businessLatitude': _selectedLatitude!,
            'businessLongitude': _selectedLongitude!,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      print('Firestore update successful');

      Get.snackbar(
        'Success',
        'Business information updated successfully!',
        backgroundColor: Appcolors.softGreen,
        colorText: Colors.white,
      );

      print('Waiting for snackbar to show...');
      // Wait for snackbar to be displayed before navigating back
      await Future.delayed(const Duration(milliseconds: 1500));

      print('Navigating back...');
      print('Can pop: ${Navigator.canPop(context)}');

      if (Navigator.canPop(context)) {
        print('Using Navigator.pop()');
        Navigator.pop(context);
      } else {
        print('Using Get.back()');
        Get.back();
      }

      print('Navigation command executed');
    } catch (e) {
      print('Error saving business data: $e');
      Get.snackbar(
        'Error',
        'Failed to save business information: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });

        // Upload image to Firebase Storage
        await _uploadImageToFirebase();
      }
    } catch (e) {
      print('Error picking image: $e');
      Get.snackbar(
        'Error',
        'Failed to pick image. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });

        // Upload image to Firebase Storage
        await _uploadImageToFirebase();
      }
    } catch (e) {
      print('Error taking photo: $e');
      Get.snackbar(
        'Error',
        'Failed to take photo. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _uploadImageToFirebase() async {
    if (_selectedImage == null) return;

    try {
      setState(() => _isUploadingImage = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Upload to Firebase Storage
      final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(
        'users/${user.uid}/$fileName',
      );

      final uploadTask = ref.putFile(_selectedImage!);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Update user document in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'profileImagePath': downloadUrl,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      setState(() {
        _profileImageUrl = downloadUrl;
      });

      Get.snackbar(
        'Success',
        'Profile image updated successfully!',
        backgroundColor: Appcolors.softGreen,
        colorText: Colors.white,
      );
    } catch (e) {
      print('Error uploading image: $e');
      Get.snackbar(
        'Error',
        'Failed to upload image. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Profile Image',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildImageOption(
                    icon: Icons.photo_library,
                    label: 'Gallery',
                    onTap: _pickImage,
                  ),
                  _buildImageOption(
                    icon: Icons.camera_alt,
                    label: 'Camera',
                    onTap: _takePhoto,
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImageOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Appcolors.softGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Appcolors.softGreen),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Appcolors.softGreen),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Appcolors.softGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isCoordinateString(String location) {
    // Check if the location string contains coordinate patterns
    final coordinatePattern = RegExp(r'^-?\d+\.?\d*,\s*-?\d+\.?\d*$');
    return coordinatePattern.hasMatch(location.trim());
  }

  Future<void> _getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final address = _formatAddress(placemark);
        _addressController.text = address;
      } else {
        _addressController.text = 'Location at $latitude, $longitude';
      }
    } catch (e) {
      print('Error getting address from coordinates: $e');
      _addressController.text = 'Location at $latitude, $longitude';
    }
  }

  String _formatAddress(Placemark placemark) {
    final parts = <String>[];

    if (placemark.street != null && placemark.street!.isNotEmpty) {
      parts.add(placemark.street!);
    }
    if (placemark.locality != null && placemark.locality!.isNotEmpty) {
      parts.add(placemark.locality!);
    }
    if (placemark.administrativeArea != null &&
        placemark.administrativeArea!.isNotEmpty) {
      parts.add(placemark.administrativeArea!);
    }
    if (placemark.country != null && placemark.country!.isNotEmpty) {
      parts.add(placemark.country!);
    }

    return parts.join(', ');
  }

  Future<void> _selectLocationOnMap() async {
    try {
      final result = await Get.to(() => const LocationPickerScreen());

      if (result != null && result is Map<String, dynamic>) {
        final location = result['location'];
        final address = result['address'] ?? 'Selected Location';

        if (location != null) {
          setState(() {
            _selectedLatitude = location.latitude;
            _selectedLongitude = location.longitude;
            _addressController.text = address;
          });

          Get.snackbar(
            'Location Updated',
            'Business location has been updated successfully',
            backgroundColor: Appcolors.softGreen,
            colorText: Colors.white,
          );
        }
      }
    } catch (e) {
      print('Error selecting location: $e');
      Get.snackbar(
        'Error',
        'Failed to select location. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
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
              height: 50,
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
                    'Business Info',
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
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(30),
                topRight: Radius.circular(30),
              ),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: _isLoading ? _buildLoadingWidget() : _buildContent(),
              ),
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
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
          ),
          const SizedBox(height: 16),
          const Text('Loading business information...'),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Debug info
              // Container(
              //   padding: const EdgeInsets.all(10),
              //   margin: const EdgeInsets.only(bottom: 20),
              //   decoration: BoxDecoration(
              //     color: Colors.blue[50],
              //     borderRadius: BorderRadius.circular(8),
              //     border: Border.all(color: Colors.blue[200]!),
              //   ),
              //   child: Text(
              //     'Debug: Content loaded - ${_businessNameController.text.isNotEmpty ? "Data loaded" : "No data"}',
              //     style: TextStyle(color: Colors.blue[800]),
              //   ),
              // ),

              // Business Profile Header
              _buildBusinessProfileHeader(),

              const SizedBox(height: 30),

              // Business Name Field
              _buildFormField(
                label: 'Business Name',
                controller: _businessNameController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Business name is required';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Category Field
              _buildCategoryField(),

              const SizedBox(height: 20),

              // Location Section
              _buildLocationSection(),

              const SizedBox(height: 30),

              // Action Buttons
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          // Profile Image
          GestureDetector(
            onTap: _showImageOptions,
            child: Stack(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey[200],
                    border: Border.all(color: Appcolors.softGreen, width: 2),
                  ),
                  child: _isUploadingImage
                      ? Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Appcolors.softGreen,
                            ),
                            strokeWidth: 2,
                          ),
                        )
                      : _selectedImage != null
                      ? ClipOval(
                          child: Image.file(
                            _selectedImage!,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        )
                      : _profileImageUrl.isNotEmpty
                      ? ClipOval(
                          child: Image.network(
                            _profileImageUrl,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.business,
                                size: 40,
                                color: Colors.grey,
                              );
                            },
                          ),
                        )
                      : const Icon(
                          Icons.business,
                          size: 40,
                          color: Colors.grey,
                        ),
                ),
                // Camera overlay
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Appcolors.softGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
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
                Text(
                  _businessNameController.text.isNotEmpty
                      ? _businessNameController.text
                      : 'Business Name',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Appcolors.softGreen,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: Colors.white, size: 12),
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
                ),
                const SizedBox(height: 4),
                Text(
                  'Member since ${DateTime.now().year}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    int maxLines = 1,
    String? hintText,
  }) {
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
        TextFormField(
          controller: controller,
          validator: validator,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Appcolors.softGreen, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Business Type',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        BusinessTypeField(
          selectedValue: _selectedCategory,
          onChanged: (value) {
            setState(() {
              _selectedCategory = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Business Location',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        _buildLocationCard(),
      ],
    );
  }

  Widget _buildLocationCard() {
    final hasLocation = _selectedLatitude != null && _selectedLongitude != null;
    final locationName = _addressController.text.isNotEmpty
        ? _addressController.text
        : 'Select business location';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
        color: Colors.white,
      ),
      child: Column(
        children: [
          // Location Name Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: hasLocation
                          ? Appcolors.softGreen
                          : Colors.grey[400],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        locationName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: hasLocation
                              ? Colors.black87
                              : Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Map Preview Section
          Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
              child: hasLocation ? _buildMapPreview() : _buildMapPlaceholder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapPreview() {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(_selectedLatitude!, _selectedLongitude!),
        zoom: 15.0,
      ),
      markers: {
        Marker(
          markerId: const MarkerId('business_location'),
          position: LatLng(_selectedLatitude!, _selectedLongitude!),
          infoWindow: const InfoWindow(title: 'Business Location'),
        ),
      },
      mapType: MapType.normal,
      zoomControlsEnabled: false,
      scrollGesturesEnabled: false,
      zoomGesturesEnabled: false,
      tiltGesturesEnabled: false,
      rotateGesturesEnabled: false,
      myLocationButtonEnabled: false,
    );
  }

  Widget _buildMapPlaceholder() {
    return Container(
      color: Colors.grey[50],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_searching, size: 32, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              'Location not selected',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveBusinessInfo,
            style: ElevatedButton.styleFrom(
              backgroundColor: Appcolors.softGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Save Changes',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: OutlinedButton(
            onPressed: _isSaving ? null : () => Get.back(),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black87,
              side: BorderSide(color: Colors.grey[300]!),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
