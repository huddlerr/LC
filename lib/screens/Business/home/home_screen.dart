import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/screens/Business/create_offer/create_offer_screen.dart';
import 'package:locals_only/screens/Business/analytics/analytics_screen.dart';
import 'package:locals_only/screens/Business/profile/profile_screen.dart';
import 'package:locals_only/screens/Business/scanner/scanner.dart';
import 'package:locals_only/screens/auth/auth_wrapper.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/controllers/business_home_controller.dart';
import 'package:locals_only/widgets/edit_offer_dialog.dart';
import 'package:locals_only/screens/message/message_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BusinessHomeScreen extends StatefulWidget {
  const BusinessHomeScreen({super.key});

  @override
  State<BusinessHomeScreen> createState() => _BusinessHomeScreenState();
}

class _BusinessHomeScreenState extends State<BusinessHomeScreen> {
  final RxList<OfferModel> _offers = <OfferModel>[].obs;
  late final BusinessHomeController _controller;
  final RxBool _isLoadingOffers = true.obs;
  final RxString _errorMessage = ''.obs;
  final RxString _userName = ''.obs;
  final RxString _memberSince = ''.obs;

  // Pagination for offers table
  final RxList<OfferModel> _allOffers = <OfferModel>[].obs;
  final RxInt _currentPage = 0.obs;
  final RxInt _itemsPerPage = 5.obs;
  final RxBool _hasMoreItems = true.obs;

  // Cache screens to avoid recreation
  late final List<Widget> _screens;

  // Track bottom navigation bar selected index
  final RxInt _selectedNavIndex = 0.obs;

  @override
  void initState() {
    super.initState();
    // Initialize controller
    _controller = Get.put(BusinessHomeController(), permanent: true);

    // Initialize screens once to avoid recreation
    _screens = [
      _buildHomeContent(),
      const CreateOfferScreen(),
      const AnalyticsScreen(),
      const ProfileScreen(),
    ];

    // Check business status first before loading data
    _checkBusinessStatus();

    // Fetch offers from Firestore
    _fetchOffers();
    // Fetch user data
    _fetchUserData();
  }

  // Check business status and redirect if pending/rejected
  Future<void> _checkBusinessStatus() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userData = await FirebaseService.getUserFromFirestore(user.uid);
      if (userData != null && userData.accountType == 'business') {
        // Only redirect if status is pending or rejected
        // Verified and approved users should stay on home screen
        if (userData.status == 'pending' || userData.status == 'rejected') {
          print(
            'Business user status is ${userData.status} - redirecting to MessageScreen',
          );
          // Navigate to MessageScreen with appropriate status
          Get.offAll(
            () => MessageScreen(isVerified: false, status: userData.status),
          );
          return;
        }
        // If status is verified or approved, allow access to home screen
        print(
          'Business user status is ${userData.status} - allowing access to home screen',
        );
      }
    } catch (e) {
      print('Error checking business status: $e');
      // Continue to home screen if check fails
    }
  }

  @override
  void dispose() {
    // Controllers are managed globally and persist throughout app lifecycle
    super.dispose();
  }

  void _openScanner() async {
    final result = await Get.to(() => const ScannerScreen());

    if (result != null && result is Map<String, dynamic>) {
      await _processQRCodeResult(result);
    }
  }

  Future<void> _processQRCodeResult(Map<String, dynamic> qrData) async {
    try {
      // Validate required fields
      final validationError = _validateQRData(qrData);
      if (validationError != null) {
        _showErrorDialog('Invalid QR Code', validationError);
        return;
      }

      // Extract data
      final offerId = qrData['offerId'] as String;
      final businessId = qrData['businessId'] as String;
      final customerId = qrData['customerId'] as String;
      final redemptionCode = qrData['redemptionCode'] as String;
      final discountPercentage = qrData['discountPercentage'] as double;
      final discountType = qrData['discountType'] as String;
      final isManualEntry = qrData['isManualEntry'] as bool? ?? false;

      // Check if already used
      final bool isAlreadyUsed = await _checkIfAlreadyUsed(
        offerId: offerId,
        customerId: customerId,
        redemptionCode: redemptionCode,
      );

      if (isAlreadyUsed) {
        _showAlreadyUsedDialog();
        return;
      }

      // Save to offerUsage collection
      await _saveOfferUsage(
        qrData: qrData,
        offerId: offerId,
        businessId: businessId,
        customerId: customerId,
        redemptionCode: redemptionCode,
        discountPercentage: discountPercentage,
        discountType: discountType,
        isManualEntry: isManualEntry,
      );

      // Show success dialog
      _showSuccessDialog(
        discountPercentage: discountPercentage,
        discountType: discountType,
        isManualEntry: isManualEntry,
      );
    } catch (e) {
      print('❌ Error processing QR code: $e');
      _showErrorDialog(
        'Processing Error',
        'Failed to process redemption: ${e.toString()}',
      );
    }
  }

  String? _validateQRData(Map<String, dynamic> qrData) {
    final requiredFields = [
      'offerId',
      'businessId',
      'customerId',
      'redemptionCode',
      'discountPercentage',
      'discountType',
    ];

    for (final field in requiredFields) {
      if (!qrData.containsKey(field) || qrData[field] == null) {
        return 'Missing required field: $field';
      }
    }

    // Validate data types
    if (qrData['offerId'] is! String || (qrData['offerId'] as String).isEmpty) {
      return 'Invalid offer ID';
    }

    if (qrData['businessId'] is! String ||
        (qrData['businessId'] as String).isEmpty) {
      return 'Invalid business ID';
    }

    if (qrData['customerId'] is! String ||
        (qrData['customerId'] as String).isEmpty) {
      return 'Invalid customer ID';
    }

    if (qrData['redemptionCode'] is! String ||
        (qrData['redemptionCode'] as String).isEmpty) {
      return 'Invalid redemption code';
    }

    if (qrData['discountPercentage'] is! double &&
        qrData['discountPercentage'] is! int) {
      return 'Invalid discount percentage';
    }

    if (qrData['discountType'] is! String ||
        (qrData['discountType'] as String).isEmpty) {
      return 'Invalid discount type';
    }

    return null;
  }

  Future<bool> _checkIfAlreadyUsed({
    required String offerId,
    required String customerId,
    required String redemptionCode,
  }) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('offerUsage')
          .where('offerId', isEqualTo: offerId)
          .where('customerId', isEqualTo: customerId)
          .where('redemptionCode', isEqualTo: redemptionCode)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking offer usage: $e');
      rethrow;
    }
  }

  Future<void> _saveOfferUsage({
    required Map<String, dynamic> qrData,
    required String offerId,
    required String businessId,
    required String customerId,
    required String redemptionCode,
    required double discountPercentage,
    required String discountType,
    required bool isManualEntry,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final usageId =
          '${offerId}_${customerId}_${DateTime.now().millisecondsSinceEpoch}';

      final usageData = {
        'usageId': usageId,
        'offerId': offerId,
        'businessId': businessId,
        'customerId': customerId,
        'redemptionCode': redemptionCode,
        'discountPercentage': discountPercentage,
        'discountType': discountType,
        'isManualEntry': isManualEntry,
        'redeemedAt': FieldValue.serverTimestamp(),
        'redeemedBy': user.uid,
        'status': 'redeemed',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        // Include additional QR data for reference
        'qrData': {
          'generatedAt': qrData['generatedAt'],
          'validUntil': qrData['validUntil'],
          'isManualEntry': qrData['isManualEntry'],
        },
      };

      await FirebaseFirestore.instance
          .collection('offerUsage')
          .doc(usageId)
          .set(usageData);

      print('✅ Offer usage saved successfully: $usageId');

      // Optional: Update offer redemption counts
      await _updateOfferRedemptionCount(offerId);
    } catch (e) {
      print('❌ Error saving offer usage: $e');
      rethrow;
    }
  }

  Future<void> _updateOfferRedemptionCount(String offerId) async {
    try {
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(offerId)
          .update({
            'totalRedemptions': FieldValue.increment(1),
            'monthlyRedemptions': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('⚠️ Error updating offer redemption count: $e');
      // Don't throw error here as main operation is complete
    }
  }

  Future<void> _fetchOffers() async {
    try {
      _isLoadingOffers.value = true;
      _errorMessage.value = '';

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _errorMessage.value = 'User not authenticated';
        _isLoadingOffers.value = false;
        return;
      }

      print('📡 Fetching offers for user: ${user.uid}');

      // Query all offers (including deleted) - remove status filter to show all offers
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('offers')
          .where('businessId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .get();

      debugPrint('📊 Found ${snapshot.docs.length} offers in database');

      final List<OfferModel> allOffers = [];
      for (var doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;

          // Convert Firestore Timestamps to ISO strings if needed
          final processedData = Map<String, dynamic>.from(data);

          // Add document ID
          processedData['id'] = doc.id;

          // Convert createdAt if it's a Timestamp
          if (processedData['createdAt'] is Timestamp) {
            processedData['createdAt'] =
                (processedData['createdAt'] as Timestamp)
                    .toDate()
                    .toIso8601String();
          } else if (processedData['createdAt'] == null) {
            processedData['createdAt'] = DateTime.now().toIso8601String();
          }

          // Convert startDate if it's a Timestamp
          if (processedData['startDate'] is Timestamp) {
            processedData['startDate'] =
                (processedData['startDate'] as Timestamp)
                    .toDate()
                    .toIso8601String();
          }

          // Convert expiresAt if it's a Timestamp
          if (processedData['expiresAt'] is Timestamp) {
            processedData['expiresAt'] =
                (processedData['expiresAt'] as Timestamp)
                    .toDate()
                    .toIso8601String();
          }

          final offer = OfferModel.fromMap(processedData);
          allOffers.add(offer);
          debugPrint(
            '✅ Loaded offer: ${offer.title} (ID: ${offer.id}, Status: ${offer.status})',
          );
        } catch (e, stackTrace) {
          debugPrint('❌ Error parsing offer ${doc.id}: $e');
          debugPrint('Stack trace: $stackTrace');
          debugPrint('Document data: ${doc.data()}');
        }
      }

      debugPrint('✅ Successfully parsed ${allOffers.length} offers');

      // Filter offers based on current date and time
      // Include deleted offers - they should be shown as well
      final now = DateTime.now();
      final filteredOffers = allOffers.where((offer) {
        // Include deleted offers - they should be shown
        if (offer.status == 'deleted') {
          return true;
        }

        // For active offers, check date/time validity
        if (offer.status != 'active') {
          return false;
        }

        // Calculate start DateTime (startDate + startTime)
        DateTime? startDateTime;
        if (offer.startDate != null && offer.startTime.isNotEmpty) {
          startDateTime = _combineDateAndTime(
            offer.startDate!,
            offer.startTime,
          );
        } else if (offer.startDate != null) {
          // If startDate exists but no startTime, use start of day
          startDateTime = DateTime(
            offer.startDate!.year,
            offer.startDate!.month,
            offer.startDate!.day,
          );
        } else if (offer.startTime.isNotEmpty) {
          // If no startDate but has startTime, use today's date with the time
          final todayStartTime = _parseTimeString(offer.startTime);
          if (todayStartTime != null) {
            startDateTime = DateTime(
              now.year,
              now.month,
              now.day,
              todayStartTime.hour,
              todayStartTime.minute,
            );
          }
        }

        // Calculate end DateTime (expiresAt + endTime)
        DateTime? endDateTime;
        if (offer.expiresAt != null && offer.endTime.isNotEmpty) {
          endDateTime = _combineDateAndTime(offer.expiresAt!, offer.endTime);
        } else if (offer.expiresAt != null) {
          // If expiresAt exists but no endTime, use end of day
          endDateTime = DateTime(
            offer.expiresAt!.year,
            offer.expiresAt!.month,
            offer.expiresAt!.day,
            23,
            59,
            59,
          );
        } else if (offer.endTime.isNotEmpty) {
          // If no expiresAt but has endTime, use today's date with the time
          final todayEndTime = _parseTimeString(offer.endTime);
          if (todayEndTime != null) {
            endDateTime = DateTime(
              now.year,
              now.month,
              now.day,
              todayEndTime.hour,
              todayEndTime.minute,
            );
          }
        }

        // Check if current time is within the valid range
        // If startDateTime is defined, current time must be >= startDateTime
        if (startDateTime != null && now.isBefore(startDateTime)) {
          return false;
        }

        // If endDateTime is defined, current time must be <= endDateTime
        if (endDateTime != null && now.isAfter(endDateTime)) {
          return false;
        }

        // If both are defined, ensure current time is within range (already checked above)
        // If neither is defined but status is active, include it
        return true;
      }).toList();

      print(
        '✅ Fetched ${filteredOffers.length} active, valid offers (from ${allOffers.length} active offers)',
      );

      // Debug: Print offer details
      for (var offer in filteredOffers) {
        print(
          '📋 Offer: ${offer.title} - Status: ${offer.status} - Monthly: ${offer.monthlyRedemptions} - Total: ${offer.totalRedemptions} - Rating: ${offer.rating}',
        );
      }

      // Store filtered offers for pagination
      _allOffers.clear();
      _allOffers.addAll(filteredOffers);

      // Initialize pagination
      _currentPage.value = 0;
      _hasMoreItems.value = filteredOffers.length > _itemsPerPage.value;
      _loadOffersPage();

      _isLoadingOffers.value = false;
    } catch (e) {
      print('❌ Error fetching offers: $e');
      _errorMessage.value = 'Failed to load offers: $e';
      _isLoadingOffers.value = false;
    }
  }

  Future<void> _refreshOffers() async {
    await _fetchOffers();
    await _fetchUserData();
  }

  /// Helper function to parse time string (e.g., "09:00", "09:00 AM", "9:00 PM")
  DateTime? _parseTimeString(String timeString) {
    try {
      // Remove whitespace and convert to uppercase
      final cleaned = timeString.trim().toUpperCase();

      // Try to parse as HH:mm format
      if (cleaned.contains(':')) {
        final parts = cleaned.split(':');
        if (parts.length >= 2) {
          var hour = int.parse(parts[0]);
          final minutePart = parts[1].split(RegExp(r'[^0-9]')).first;
          final minute = int.parse(minutePart);

          // Check for AM/PM
          if (cleaned.contains('PM') && hour != 12) {
            hour += 12;
          } else if (cleaned.contains('AM') && hour == 12) {
            hour = 0;
          }

          return DateTime(2000, 1, 1, hour, minute);
        }
      }

      // Try to parse as 24-hour format
      final timeRegex = RegExp(r'(\d{1,2}):(\d{2})');
      final match = timeRegex.firstMatch(cleaned);
      if (match != null) {
        final hour = int.parse(match.group(1)!);
        final minute = int.parse(match.group(2)!);
        return DateTime(2000, 1, 1, hour, minute);
      }
    } catch (e) {
      print('⚠️ Error parsing time string "$timeString": $e');
    }
    return null;
  }

  /// Helper function to combine date and time string
  DateTime _combineDateAndTime(DateTime date, String timeString) {
    final time = _parseTimeString(timeString);
    if (time != null) {
      return DateTime(date.year, date.month, date.day, time.hour, time.minute);
    }
    // If time parsing fails, use start of day
    return DateTime(date.year, date.month, date.day);
  }

  /// Load offers for current page
  void _loadOffersPage() {
    final startIndex = _currentPage.value * _itemsPerPage.value;
    final endIndex = (startIndex + _itemsPerPage.value).clamp(
      0,
      _allOffers.length,
    );

    _offers.clear();
    _offers.addAll(_allOffers.sublist(startIndex, endIndex));
  }

  /// Load more offers (next 5 items)
  void _loadMoreOffers() {
    if (!_hasMoreItems.value) return;

    _currentPage.value++;
    final startIndex = _currentPage.value * _itemsPerPage.value;
    final endIndex = (startIndex + _itemsPerPage.value).clamp(
      0,
      _allOffers.length,
    );

    // Add more items to existing list
    final newItems = _allOffers.sublist(startIndex, endIndex);
    _offers.addAll(newItems);

    // Check if there are more items to load
    _hasMoreItems.value = endIndex < _allOffers.length;
  }

  /// Show edit offer dialog
  void _showEditOfferDialog(OfferModel offer) {
    Get.dialog(EditOfferDialog(offer: offer, onSave: _updateOffer));
  }

  /// Update offer in Firestore and local state
  Future<void> _updateOffer(OfferModel updatedOffer) async {
    try {
      // Show loading
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      // Update in Firestore
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(updatedOffer.id)
          .update(updatedOffer.toMap());

      // Update in local lists
      final allOffersIndex = _allOffers.indexWhere(
        (o) => o.id == updatedOffer.id,
      );
      if (allOffersIndex != -1) {
        _allOffers[allOffersIndex] = updatedOffer;
      }

      final offersIndex = _offers.indexWhere((o) => o.id == updatedOffer.id);
      if (offersIndex != -1) {
        _offers[offersIndex] = updatedOffer;
      }

      // Close loading dialog
      Get.back();

      // Show success message
      Get.snackbar(
        'Success',
        'Offer updated successfully',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      // Close loading dialog
      Get.back();

      // Show error message
      Get.snackbar(
        'Error',
        'Failed to update offer: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  Future<void> _fetchUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        // Get user name
        _userName.value = userData['name'] ?? 'User';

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
      } else {
        _userName.value = 'User';
        _memberSince.value = 'Member since ${DateTime.now().year}';
      }
    } catch (e) {
      print('❌ Error fetching user data: $e');
      _userName.value = 'User';
      _memberSince.value = 'Member since ${DateTime.now().year}';
    }
  }

  // Helper methods for calculating stats
  int _getActiveOffersCount() {
    // Exclude deleted offers from active count
    final count = _offers
        .where(
          (offer) =>
              offer.status == 'active' &&
              offer.status.toLowerCase() != 'deleted',
        )
        .length;
    debugPrint('📊 Active Offers Count: $count');
    return count;
  }

  int _getMonthlyRedemptions() {
    // Sum monthly redemptions from all offers (including deleted - they have historical data)
    final total = _offers.fold(
      0,
      (sum, offer) => sum + offer.monthlyRedemptions,
    );
    debugPrint('📊 Monthly Redemptions: $total');
    return total;
  }

  int _getTotalRedemptions() {
    // Sum total redemptions from all offers (including deleted - they have historical data)
    final total = _offers.fold(0, (sum, offer) => sum + offer.totalRedemptions);
    debugPrint('📊 Total Redemptions: $total');
    return total;
  }

  double _getAverageRating() {
    if (_offers.isEmpty) return 0.0;

    // Only include non-deleted offers with ratings > 0
    final offersWithRatings = _offers
        .where(
          (offer) =>
              offer.rating > 0 && offer.status.toLowerCase() != 'deleted',
        )
        .toList();
    if (offersWithRatings.isEmpty) return 0.0;

    final totalRating = offersWithRatings.fold(
      0.0,
      (sum, offer) => sum + offer.rating,
    );
    final average = totalRating / offersWithRatings.length;
    debugPrint(
      '📊 Average Rating: $average (from ${offersWithRatings.length} offers)',
    );
    return average;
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
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop(); // Close dialog
                    await _performLogout();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Appcolors.softGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Logout',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
      // Show loading indicator
      Get.dialog(
        Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
          ),
        ),
        barrierDismissible: false,
      );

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

      // Navigate to AuthWrapper which will show login screen
      Get.offAll(() => const AuthWrapper());
    } catch (e) {
      // Close loading dialog
      Get.back();

      Get.snackbar(
        'Logout Failed',
        'An error occurred while logging out. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  void _onTabTapped(int index) {
    // Handle scanner button (index 2) - open scanner dialog instead
    if (index == 2) {
      _openScanner();
      // Don't update selected index for scanner
      return;
    }

    // Update selected navigation index
    _selectedNavIndex.value = index;

    // Map bottom nav indices to screen indices:
    // Nav index 0 -> Screen 0 (Home)
    // Nav index 1 -> Screen 1 (Create Offer)
    // Nav index 2 -> Scanner (handled above)
    // Nav index 3 -> Screen 2 (Analytics)
    // Nav index 4 -> Screen 3 (Profile)
    int screenIndex;
    if (index == 0) {
      screenIndex = 0;
      _refreshOffers();
    } else if (index == 1) {
      screenIndex = 1;
    } else if (index == 3) {
      screenIndex = 2; // Analytics
    } else if (index == 4) {
      screenIndex = 3; // Profile
    } else {
      screenIndex = 0; // Default to home
    }

    _controller.setCurrentIndex(screenIndex);
  }

  Widget _getCurrentScreen() {
    return Obx(() {
      final index = _controller.currentIndex;

      // Rebuild home content when data changes
      if (index == 0) {
        return _buildHomeContent();
      }

      // Add bounds checking to prevent RangeError
      if (index >= 0 && index < _screens.length) {
        return _screens[index];
      }

      // Fallback to home if index is out of bounds
      return _buildHomeContent();
    });
  }

  Widget _buildHomeContent() {
    return Stack(
      children: [
        // Purple Background - Fills entire screen
        Container(
          width: double.infinity,
          height: double.infinity,
          color: Appcolors.primary,
        ),

        // White Content Container - Positioned above purple background
        Positioned(
          top: 150, // Start below the header content
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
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
            child: RefreshIndicator(
              onRefresh: _refreshOffers,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Stats',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.refresh,
                            color: Appcolors.primary,
                            size: 18,
                          ),
                          onPressed: _refreshOffers,
                          tooltip: 'Refresh Data',
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // Calculate responsive grid based on screen width
                          final screenWidth = constraints.maxWidth;
                          final crossAxisCount = screenWidth > 600 ? 4 : 2;
                          final childAspectRatio = screenWidth > 600
                              ? 1.5
                              : 1.2;

                          return Obx(
                            () => GridView.count(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              childAspectRatio: childAspectRatio,
                              children: [
                                _buildStatCard(
                                  _isLoadingOffers.value
                                      ? '...'
                                      : _getActiveOffersCount().toString(),
                                  'Active Offers',
                                  Icons.local_offer,
                                ),
                                _buildStatCard(
                                  _isLoadingOffers.value
                                      ? '...'
                                      : _getMonthlyRedemptions().toString(),
                                  'Offers Redeemed this month',
                                  Icons.redeem,
                                ),
                                _buildStatCard(
                                  _isLoadingOffers.value
                                      ? '...'
                                      : _getTotalRedemptions().toString(),
                                  'Total Redemptions',
                                  Icons.trending_up,
                                ),
                                _buildStatCard(
                                  _isLoadingOffers.value
                                      ? '...'
                                      : _getAverageRating().toStringAsFixed(1),
                                  'Ratings',
                                  Icons.star,
                                  isRating: true,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Offers Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'My Offers',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Appcolors.slateDark,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Obx(() {
                          if (_offers.isNotEmpty) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Appcolors.softGreen.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Appcolors.softGreen.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '${_offers.length} ${_offers.length == 1 ? 'offer' : 'offers'}',
                                style: TextStyle(
                                  color: Appcolors.softGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Obx(() => _buildOffersContent()),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Header Content - Logo, Title, and Logout (positioned on top)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Row(
                children: [
                  // Logo
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(200),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: Image.asset(
                          'assets/images/Group 1000006765.png',
                          width: 20,
                          height: 20,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            // Fallback to icon if image fails to load
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.home,
                                  color: Appcolors.primary,
                                  size: 20,
                                ),
                                Text(
                                  'Locals Only',
                                  style: TextStyle(
                                    color: Appcolors.primary,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // App Title and Status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Locals Only',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Expanded(
                              child: Obx(
                                () => Text(
                                  _memberSince.value.isNotEmpty
                                      ? _memberSince.value
                                      : 'Member since ${DateTime.now().year}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Logout Button
                  IconButton(
                    icon: const Icon(
                      Icons.logout,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: _handleLogout,
                    tooltip: 'Logout',
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    IconData icon, {
    bool isRating = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Value with responsive font size
          LayoutBuilder(
            builder: (context, constraints) {
              final fontSize = constraints.maxWidth > 150 ? 32.0 : 24.0;
              return Text(
                value,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                  color: Appcolors.slateDark,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              );
            },
          ),
          const SizedBox(height: 6),
          // Label with responsive font size and better text handling
          LayoutBuilder(
            builder: (context, constraints) {
              final fontSize = constraints.maxWidth > 150 ? 11.0 : 9.0;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isRating) ...[
                    Icon(
                      Icons.star,
                      color: Colors.amber,
                      size: constraints.maxWidth > 150 ? 16 : 12,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: fontSize,
                        color: Appcolors.slateGray,
                        height: 1.2,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOffersContent() {
    if (_isLoadingOffers.value) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              CircularProgressIndicator(color: Appcolors.primary),
              const SizedBox(height: 16),
              const Text(
                'Loading offers...',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage.value.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(
                _errorMessage.value,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _refreshOffers,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Appcolors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_offers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              const Icon(
                Icons.local_offer_outlined,
                color: Colors.grey,
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'No offers yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create your first offer to get started',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  // Update both the controller and navigation bar index
                  _selectedNavIndex.value = 1; // Update bottom nav bar
                  _controller.setCurrentIndex(
                    1,
                  ); // Navigate to Create Offer tab
                },
                icon: const Icon(Icons.add),
                label: const Text('Create Offer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Appcolors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildOffersTable();
  }

  Widget _buildOffersTable() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Appcolors.softGreen,
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 180,
                            child: Text(
                              'Offer Title',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.left,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 120,
                            child: Text(
                              'Type',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 120,
                            child: Text(
                              'Redemptions',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 100,
                            child: Text(
                              'Status',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 120,
                            child: Text(
                              'Action',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Data Rows
                    ..._offers.asMap().entries.map((entry) {
                      final index = entry.key;
                      final offer = entry.value;
                      return _buildOfferRow(offer, index == _offers.length - 1);
                    }).toList(),
                    // Show More Button
                    Obx(() {
                      if (_hasMoreItems.value) {
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            border: Border(
                              top: BorderSide(
                                color: Colors.grey.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Center(
                            child: ElevatedButton.icon(
                              onPressed: _loadMoreOffers,
                              icon: const Icon(Icons.expand_more, size: 18),
                              label: const Text('Show More'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Appcolors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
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
        );
      },
    );
  }

  Widget _buildOfferRow(OfferModel offer, bool isLastRow) {
    final bool isDeleted = offer.status.toLowerCase() == 'deleted';
    Color statusColor = offer.status == 'active'
        ? Colors.green
        : offer.status == 'inactive'
        ? Colors.orange
        : offer.status == 'deleted'
        ? Colors.grey
        : Colors.red;

    return Container(
      height: 64, // Fixed height for all rows
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDeleted ? Colors.grey[50] : Colors.white,
        border: isLastRow
            ? null
            : Border(
                bottom: BorderSide(
                  color: Colors.grey.withOpacity(0.08),
                  width: 1,
                ),
              ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(
              offer.title,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: isDeleted ? Colors.grey[600] : Appcolors.slateDark,
                fontSize: 13,
                decoration: isDeleted ? TextDecoration.lineThrough : null,
                decorationColor: Colors.grey[400],
              ),
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDeleted ? Colors.grey[100] : Appcolors.slateLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                offer.type,
                style: TextStyle(
                  color: isDeleted ? Colors.grey[500] : Appcolors.slateMedium,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  decoration: isDeleted ? TextDecoration.lineThrough : null,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: Text(
              offer.totalRedemptions.toString(),
              style: TextStyle(
                color: isDeleted ? Colors.grey[500] : const Color(0xFF4A5568),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                decoration: isDeleted ? TextDecoration.lineThrough : null,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 100,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: statusColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  offer.status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: isDeleted
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Deleted',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _showEditOfferDialog(offer),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _markOfferDeleted(offer),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: Colors.red[700],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _markOfferDeleted(OfferModel offer) async {
    try {
      // Confirm action
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Offer?'),
          content: const Text(
            'This will mark the offer as deleted. It will no longer appear in this list.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      // Update Firestore status to 'deleted'
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(offer.id)
          .update({
            'status': 'deleted',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Remove from local lists (since table only shows active)
      _allOffers.removeWhere((o) => o.id == offer.id);
      _offers.removeWhere((o) => o.id == offer.id);

      // Recompute pagination flags
      _hasMoreItems.value = _allOffers.length > _offers.length;

      Get.snackbar(
        'Deleted',
        'Offer has been marked as deleted',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to delete offer: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _getCurrentScreen(),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 1,
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Obx(
          () => BottomNavigationBar(
            currentIndex: _selectedNavIndex.value,
            onTap: _onTabTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: Appcolors.primary,
            unselectedItemColor: Colors.grey,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Home',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.add_circle_outline),
                label: 'New Offer',
              ),
              // Center Scanner Button
              BottomNavigationBarItem(
                icon: Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  child: GestureDetector(
                    onTap: _openScanner,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Appcolors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Appcolors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                label: 'Scan',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.analytics),
                label: 'Analytics',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showSuccessDialog({
  required double discountPercentage,
  required String discountType,
  required bool isManualEntry,
}) {
  Get.dialog(
    AlertDialog(
      title: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 24),
          SizedBox(width: 8),
          Text('Redemption Successful'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Offer redeemed successfully!'),
          SizedBox(height: 8),
          Text(
            'Discount: $discountPercentage% $discountType',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          if (isManualEntry)
            Text(
              'Manual Entry',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
        ],
      ),
      actions: [TextButton(onPressed: () => Get.back(), child: Text('OK'))],
    ),
    barrierDismissible: false,
  );
}

void _showAlreadyUsedDialog() {
  Get.dialog(
    AlertDialog(
      title: Row(
        children: [
          Icon(Icons.warning, color: Colors.orange, size: 24),
          SizedBox(width: 8),
          Text('Already Redeemed'),
        ],
      ),
      content: Text('This offer has already been redeemed by this customer.'),
      actions: [TextButton(onPressed: () => Get.back(), child: Text('OK'))],
    ),
    barrierDismissible: false,
  );
}

void _showErrorDialog(String title, String message) {
  Get.dialog(
    AlertDialog(
      title: Row(
        children: [
          Icon(Icons.error, color: Colors.red, size: 24),
          SizedBox(width: 8),
          Text(title),
        ],
      ),
      content: Text(message),
      actions: [TextButton(onPressed: () => Get.back(), child: Text('OK'))],
    ),
    barrierDismissible: false,
  );
}
