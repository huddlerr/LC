import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/screens/notifications/admin_notifications.dart';

class CreateOfferController extends GetxController {
  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final _offerTitleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _discountValueController = TextEditingController();
  final _actualPriceController = TextEditingController();
  final _locationController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _startTimeController = TextEditingController();
  final _endTimeController = TextEditingController();

  // Observable variables
  final Rx<String?> _selectedDiscountType = Rx<String?>(null);
  final Rx<File?> _selectedImage = Rx<File?>(null);
  final Rx<LatLng?> _selectedLocation = Rx<LatLng?>(null);
  final RxString _locationText = ''.obs;
  final RxBool _isLoading = false.obs;
  final RxString _errorMessage = ''.obs;

  // Getters
  GlobalKey<FormState> get formKey => _formKey;
  TextEditingController get offerTitleController => _offerTitleController;
  TextEditingController get descriptionController => _descriptionController;
  TextEditingController get discountValueController => _discountValueController;
  TextEditingController get actualPriceController => _actualPriceController;
  TextEditingController get locationController => _locationController;
  TextEditingController get startDateController => _startDateController;
  TextEditingController get endDateController => _endDateController;
  TextEditingController get startTimeController => _startTimeController;
  TextEditingController get endTimeController => _endTimeController;

  String? get selectedDiscountType => _selectedDiscountType.value;
  File? get selectedImage => _selectedImage.value;
  LatLng? get selectedLocation => _selectedLocation.value;
  String get locationText => _locationText.value;
  bool get isLoading => _isLoading.value;
  String get errorMessage => _errorMessage.value;

  // Discount types
  final List<String> discountTypes = [
    'Discount',
    'Deal',
    'Promotion',
    'Offer',
    'Cashback',
    'Voucher',
    'Coupon',
    'Buy One Get One (BOGO)',
    'Free Gift',
    'Loyalty Reward',
    'Seasonal Sale',
    'Limited Time Offer',
    'Referral Bonus',
    'Membership Discount',
    'Clearance Sale',
    'Other',
  ];

  @override
  void onInit() {
    super.onInit();
    _initializeControllers();
  }

  @override
  void onClose() {
    _disposeControllers();
    super.onClose();
  }

  void _initializeControllers() {
    // Initialize any default values if needed
  }

  void _disposeControllers() {
    _offerTitleController.dispose();
    _descriptionController.dispose();
    _discountValueController.dispose();
    _actualPriceController.dispose();
    _locationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
  }

  // Validation methods
  String? validateOfferTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter offer title';
    }
    if (value.trim().length < 3) {
      return 'Offer title must be at least 3 characters';
    }
    if (value.trim().length > 100) {
      return 'Offer title must be less than 100 characters';
    }
    return null;
  }

  String? validateDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter description';
    }
    if (value.trim().length < 10) {
      return 'Description must be at least 10 characters';
    }
    if (value.trim().length > 500) {
      return 'Description must be less than 500 characters';
    }
    return null;
  }

  String? validateDiscountType(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select discount type';
    }
    return null;
  }

  String? validateDiscountValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter discount value';
    }

    // Check if it's a percentage (ends with %)
    if (value.trim().endsWith('%')) {
      final percentageStr = value.trim().substring(0, value.trim().length - 1);
      final percentage = double.tryParse(percentageStr);
      if (percentage == null) {
        return 'Please enter a valid percentage (e.g., 20%)';
      }
      if (percentage <= 0 || percentage > 100) {
        return 'Percentage must be between 1% and 100%';
      }
    } else {
      // Check if it's a fixed amount
      final amount = double.tryParse(value.trim());
      if (amount == null) {
        return 'Please enter a valid amount (e.g., 50 or 20%)';
      }
      if (amount <= 0) {
        return 'Amount must be greater than 0';
      }
    }
    return null;
  }

  String? validateActualPrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter actual price';
    }
    final price = double.tryParse(value.trim());
    if (price == null) {
      return 'Enter a valid price (e.g., 100 or 99.99)';
    }
    if (price <= 0) {
      return 'Price must be greater than 0';
    }
    return null;
  }

  String? validateLocation(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select a location';
    }
    return null;
  }

  String? validateStartDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select start date';
    }
    return null;
  }

  String? validateEndDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select end date';
    }

    // Check if end date is after start date
    if (_startDateController.text.isNotEmpty) {
      try {
        final startDateParts = _startDateController.text.split('/');
        final endDateParts = value.split('/');

        if (startDateParts.length == 3 && endDateParts.length == 3) {
          final startDate = DateTime(
            int.parse(startDateParts[2]), // year
            int.parse(startDateParts[1]), // month
            int.parse(startDateParts[0]), // day
          );
          final endDate = DateTime(
            int.parse(endDateParts[2]), // year
            int.parse(endDateParts[1]), // month
            int.parse(endDateParts[0]), // day
          );

          if (endDate.isBefore(startDate)) {
            return 'End date must be after start date';
          }
        }
      } catch (e) {
        return 'Invalid date format';
      }
    }

    return null;
  }

  String? validateStartTime(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select start time';
    }
    return null;
  }

  String? validateEndTime(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select end time';
    }

    // Check if end time is after start time (if same date)
    if (_startTimeController.text.isNotEmpty &&
        _startDateController.text == _endDateController.text) {
      try {
        final startTimeParts = _startTimeController.text.split(':');
        final endTimeParts = value.split(':');

        if (startTimeParts.length == 2 && endTimeParts.length == 2) {
          final startTime = TimeOfDay(
            hour: int.parse(startTimeParts[0]),
            minute: int.parse(startTimeParts[1]),
          );
          final endTime = TimeOfDay(
            hour: int.parse(endTimeParts[0]),
            minute: int.parse(endTimeParts[1]),
          );

          final startMinutes = startTime.hour * 60 + startTime.minute;
          final endMinutes = endTime.hour * 60 + endTime.minute;

          if (endMinutes <= startMinutes) {
            return 'End time must be after start time';
          }
        }
      } catch (e) {
        return 'Invalid time format';
      }
    }

    return null;
  }

  // Image handling
  Future<void> pickImage(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null) {
        _selectedImage.value = File(image.path);
        _errorMessage.value = '';
      }
    } catch (e) {
      _errorMessage.value = 'Error picking image: $e';
    }
  }

  // Location handling
  void setSelectedLocation(LatLng location, String address) {
    _selectedLocation.value = location;
    _locationController.text = address;
    _locationText.value = address;
  }

  // Date and time handling
  Future<void> selectStartDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      _startDateController.text = '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> selectEndDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      _endDateController.text = '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> selectStartTime(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      _startTimeController.text =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> selectEndTime(BuildContext context) async {
    final now = TimeOfDay.now();
    final endTime = TimeOfDay(hour: (now.hour + 1) % 24, minute: now.minute);

    final time = await showTimePicker(context: context, initialTime: endTime);
    if (time != null) {
      _endTimeController.text =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  // Form submission
  Future<bool> submitOffer() async {
    if (!_formKey.currentState!.validate()) {
      return false;
    }

    if (_selectedImage.value == null) {
      _errorMessage.value = 'Please upload an image for the offer';
      return false;
    }

    if (_selectedLocation.value == null) {
      _errorMessage.value = 'Please select a location for the offer';
      return false;
    }

    _isLoading.value = true;
    _errorMessage.value = '';

    try {
      // Get current user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _errorMessage.value = 'User not authenticated';
        return false;
      }

      // Get business type from user's account
      String businessType = 'Other';
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          businessType = userData['businessType'] ?? 'Other';
        }
      } catch (e) {
        print('Error getting business type: $e');
        // Continue with default 'Other' business type
      }

      // Upload image to Firebase Storage
      String? imageUrl;
      if (_selectedImage.value != null) {
        try {
          print('📤 Starting image upload...');
          imageUrl = await _uploadImageToStorage(_selectedImage.value!);
          print('✅ Image upload successful');
        } catch (e) {
          print('⚠️ Image upload failed: $e');
          // Show network error snackbar and return false to prevent offer creation
          Get.snackbar(
            'Network Error',
            'Unable to upload image due to network issues. Please check your internet connection and try again.',
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
            duration: const Duration(seconds: 4),
          );
          _isLoading.value = false;
          return false;
        }
      }

      // Parse discount value
      double discountPercentage = 0.0;
      String discountType = 'percentage';

      final discountValue = _discountValueController.text.trim();
      if (discountValue.endsWith('%')) {
        discountPercentage = double.parse(
          discountValue.substring(0, discountValue.length - 1),
        );
        discountType = 'percentage';
      } else {
        // If no % symbol, treat as percentage value
        discountPercentage = double.parse(discountValue);
        discountType = 'percentage';
      }

      final actualPrice = double.parse(_actualPriceController.text.trim());
      double discountedPrice =
          actualPrice - (actualPrice * (discountPercentage / 100));
      if (discountedPrice < 0) {
        discountedPrice = 0;
      }

      // Parse dates
      final startDateParts = _startDateController.text.split('/');
      final endDateParts = _endDateController.text.split('/');

      final startDate = DateTime(
        int.parse(startDateParts[2]),
        int.parse(startDateParts[1]),
        int.parse(startDateParts[0]),
      );

      final endDate = DateTime(
        int.parse(endDateParts[2]),
        int.parse(endDateParts[1]),
        int.parse(endDateParts[0]),
      );

      // Create offer model
      final offer = OfferModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        businessId: user.uid,
        title: _offerTitleController.text.trim(),
        description: _descriptionController.text.trim(),
        type: businessType, // Store business type instead of discount type
        discountPercentage: discountPercentage,
        redemptions: 0,
        monthlyRedemptions: 0,
        totalRedemptions: 0,
        rating: 0.0,
        status: 'active',
        createdAt: DateTime.now(),
        startDate: startDate,
        expiresAt: endDate,
        imageUrl: imageUrl,
        location: _locationText.value,
        latitude: _selectedLocation.value!.latitude,
        longitude: _selectedLocation.value!.longitude,
        startTime: _startTimeController.text.trim(),
        endTime: _endTimeController.text.trim(),
        discountType: discountType,
        actualPrice: actualPrice,
        discountedPrice: discountedPrice,
      );

      // Save to Firestore with timeout
      print('💾 Saving offer to Firestore...');
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(offer.id)
          .set(offer.toMap())
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Firestore save timeout after 15 seconds');
            },
          );

      print('✅ Offer saved successfully!');

      // If this is a "special" high-discount offer, notify nearby customers
      if (discountType == 'percentage' && discountPercentage >= 50.0) {
        try {
          await AdminNotificationHelper.instance.sendOfferToNearbyCustomers(
            businessId: user.uid,
            offerId: offer.id,
            title: '🔥 Special offer near you!',
            body:
                '${_offerTitleController.text.trim()} - ${discountPercentage.toInt()}% off',
            latitude: _selectedLocation.value!.latitude,
            longitude: _selectedLocation.value!.longitude,
            // You can adjust this radius if needed
            radiusInKm: 5.0,
          );
        } catch (e) {
          // Don't block offer creation if notifications fail
          print('⚠️ Failed to send nearby offer notification: $e');
        }
      }

      _isLoading.value = false;
      return true;
    } catch (e) {
      _isLoading.value = false;
      _errorMessage.value = 'Error creating offer: $e';
      return false;
    }
  }

  Future<String?> _uploadImageToStorage(File imageFile) async {
    const int maxRetries = 3; // Increased retries for better reliability
    const Duration timeoutDuration = Duration(seconds: 20); // Increased timeout

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        print('🔄 Uploading image (attempt $attempt/$maxRetries)...');

        // Show progress to user for first attempt
        if (attempt == 1) {
          // Get.snackbar(
          //   'Uploading Image',
          //   'Please wait while your image is being uploaded...',
          //   backgroundColor: Colors.blue,
          //   colorText: Colors.white,
          //   snackPosition: SnackPosition.TOP,
          //   duration: const Duration(seconds: 2),
          // );
        }

        final ref = FirebaseStorage.instance
            .ref()
            .child('offers')
            .child('${DateTime.now().millisecondsSinceEpoch}_$attempt.jpg');

        // Upload with timeout
        final uploadTask = ref.putFile(imageFile);

        // Wait for upload completion with timeout
        final snapshot = await uploadTask.timeout(
          timeoutDuration,
          onTimeout: () {
            throw Exception(
              'Upload timeout after ${timeoutDuration.inSeconds} seconds',
            );
          },
        );

        // Get download URL with timeout
        final downloadUrl = await snapshot.ref.getDownloadURL().timeout(
          timeoutDuration,
          onTimeout: () {
            throw Exception(
              'Get download URL timeout after ${timeoutDuration.inSeconds} seconds',
            );
          },
        );

        print('✅ Image uploaded successfully: $downloadUrl');
        return downloadUrl;
      } catch (e) {
        print('❌ Upload attempt $attempt failed: $e');

        // Check if it's a network connectivity issue
        if (e.toString().contains('Unable to resolve host') ||
            e.toString().contains('network unavailable') ||
            e.toString().contains('SocketException') ||
            e.toString().contains('HandshakeException') ||
            e.toString().contains('Connection refused') ||
            e.toString().contains('Connection timed out') ||
            e.toString().contains('No internet connection') ||
            e.toString().contains('Network is unreachable')) {
          print('🌐 Network connectivity issue detected');
          if (attempt == maxRetries) {
            print('💥 Network unavailable, cannot upload image');
            // Throw a specific network error instead of returning null
            throw Exception(
              'Network connection failed. Please check your internet connection and try again.',
            );
          }
        }

        if (attempt == maxRetries) {
          print('💥 All upload attempts failed');
          return null;
        }

        // Wait before retry (exponential backoff)
        final waitTime = Duration(seconds: attempt * 2);
        print('⏳ Waiting ${waitTime.inSeconds}s before retry...');

        // Show retry notification
        if (attempt < maxRetries) {
          Get.snackbar(
            'Retrying Upload',
            'Network issue detected. Retrying upload in ${waitTime.inSeconds} seconds...',
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP,
            duration: Duration(seconds: waitTime.inSeconds),
          );
        }

        await Future.delayed(waitTime);
      }
    }

    return null;
  }

  // Reset form
  void resetForm() {
    _offerTitleController.clear();
    _descriptionController.clear();
    _discountValueController.clear();
    _locationController.clear();
    _startDateController.clear();
    _endDateController.clear();
    _startTimeController.clear();
    _endTimeController.clear();
    _actualPriceController.clear();
    _selectedDiscountType.value = null;
    _selectedImage.value = null;
    _selectedLocation.value = null;
    _locationText.value = '';
    _errorMessage.value = '';
  }

  // Setters
  void setSelectedDiscountType(String? value) {
    _selectedDiscountType.value = value;
  }
}
