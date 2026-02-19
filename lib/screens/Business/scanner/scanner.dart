import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:locals_only/screens/notifications/admin_notifications.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _cameraController = MobileScannerController();
  String scannedResult = '';
  bool isScanning = true;
  final TextEditingController manualCodeController = TextEditingController();

  // New state variables for offers
  List<OfferModel> _offers = [];
  bool _isLoadingOffers = false;
  String _errorMessage = '';
  OfferModel? _selectedOffer;
  bool _showOfferSelection = false;

  @override
  void initState() {
    super.initState();
    _fetchOffers();
    // Ensure scanner is always active
    isScanning = true;
  }

  @override
  void dispose() {
    _cameraController.dispose();
    manualCodeController.dispose();
    super.dispose();
  }

  // Add these new state variables
  final TextEditingController customerPhoneController = TextEditingController();
  String? _customerId;
  bool _isSearchingCustomer = false;

  // Scanned QR code data
  Map<String, dynamic>? _scannedQRData;
  OfferModel? _scannedOffer;
  bool _isLoadingOffer = false;
  bool _isRedeeming = false;
  String? _redemptionError;
  UserModel? _customerInfo;
  bool _isLoadingCustomer = false;

  // Add this method to search customer by phone
  Future<void> _searchCustomerByPhone() async {
    final phone = customerPhoneController.text.trim();

    if (phone.isEmpty) {
      Get.snackbar('Error', 'Please enter customer phone number');
      return;
    }

    setState(() {
      _isSearchingCustomer = true;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        Get.snackbar('Not Found', 'Customer not found with this phone number');
        setState(() {
          _customerId = null;
          _isSearchingCustomer = false;
        });
        return;
      }

      final customerData = snapshot.docs.first.data();
      setState(() {
        _customerId = snapshot.docs.first.id;
        _isSearchingCustomer = false;
      });

      Get.snackbar(
        'Success',
        'Customer found: ${customerData['name'] ?? 'Unknown'}',
      );
    } catch (e) {
      setState(() {
        _isSearchingCustomer = false;
      });
      Get.snackbar('Error', 'Failed to search customer: $e');
    }
  }

  Future<void> _fetchOffers() async {
    try {
      setState(() {
        _isLoadingOffers = true;
        _errorMessage = '';
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _errorMessage = 'User not authenticated';
          _isLoadingOffers = false;
        });
        return;
      }

      print('📡 Fetching offers for user: ${user.uid}');

      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('offers')
          .where('businessId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'active') // Only active offers
          .orderBy('createdAt', descending: true)
          .get();

      final List<OfferModel> offers = [];
      for (var doc in snapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final offer = OfferModel.fromMap({...data, 'id': doc.id});
          offers.add(offer);
        } catch (e) {
          print('⚠️ Error parsing offer ${doc.id}: $e');
        }
      }

      print('✅ Fetched ${offers.length} offers');

      setState(() {
        _offers = offers;
        _isLoadingOffers = false;
      });
    } catch (e) {
      print('❌ Error fetching offers: $e');
      setState(() {
        _errorMessage = 'Failed to load offers: $e';
        _isLoadingOffers = false;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) async {
    final barcode = capture.barcodes.first;
    final code = barcode.rawValue ?? '';

    if (code.isNotEmpty) {
      try {
        // Parse the scanned JSON
        final Map<String, dynamic> data = Map<String, dynamic>.from(
          jsonDecode(code),
        );

        // Stop scanning temporarily
        _cameraController.stop();

        setState(() {
          scannedResult = code;
          isScanning = false;
          _scannedQRData = data;
          _redemptionError = null;
        });

        // Fetch offer details from Firestore
        await _loadOfferFromQR(data);
      } catch (e) {
        // Restart camera on parsing error
        _cameraController.start();
        setState(() {
          isScanning = true;
        });
        Get.snackbar(
          'Invalid QR',
          'This QR code is not valid or has been tampered.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _loadOfferFromQR(Map<String, dynamic> qrData) async {
    try {
      setState(() {
        _isLoadingOffer = true;
        _isLoadingCustomer = true;
        _redemptionError = null;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError = 'User not authenticated';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        return;
      }

      final offerId = qrData['offerId'] as String?;
      if (offerId == null) {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError = 'Invalid QR code: Missing offer ID';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        return;
      }

      // Fetch offer from Firestore
      final offerDoc = await FirebaseFirestore.instance
          .collection('offers')
          .doc(offerId)
          .get();

      if (!offerDoc.exists) {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError = 'Offer not found';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        return;
      }

      final offerData = offerDoc.data()!;
      final offer = OfferModel.fromMap({...offerData, 'id': offerDoc.id});

      // Validate offer belongs to this business
      if (offer.businessId != user.uid) {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedOffer = null;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError =
              'This offer does not belong to your business. Please scan a valid QR code.';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        Get.snackbar(
          'Invalid Offer',
          'This offer does not belong to your business',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      // Validate offer is within valid date/time range
      final now = DateTime.now();
      bool isValidTimeRange = true;
      String? timeValidationError;

      // Calculate start DateTime (startDate + startTime)
      DateTime? startDateTime;
      if (offer.startDate != null && offer.startTime.isNotEmpty) {
        startDateTime = _combineDateAndTime(offer.startDate!, offer.startTime);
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

      // Check if current time is before start DateTime
      if (startDateTime != null && now.isBefore(startDateTime)) {
        isValidTimeRange = false;
        timeValidationError =
            'This offer has not started yet. It will be valid from ${_formatDate(startDateTime)} at ${_formatTimeOnly(startDateTime)}.';
      }

      // Check if current time is after end DateTime
      if (endDateTime != null && now.isAfter(endDateTime)) {
        isValidTimeRange = false;
        timeValidationError = 'This offer has expired and cannot be redeemed.';
      }

      if (!isValidTimeRange) {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedOffer = null;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError =
              timeValidationError ?? 'This offer is not currently valid.';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        Get.snackbar(
          now.isBefore(startDateTime ?? DateTime.now())
              ? 'Offer Not Started'
              : 'Expired Offer',
          timeValidationError ?? 'This offer is not currently valid.',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      // Validate offer status is active
      if (offer.status != 'active') {
        setState(() {
          _isLoadingOffer = false;
          _isLoadingCustomer = false;
          _scannedOffer = null;
          _scannedQRData = null; // Clear scanned data to show scanner view
          _redemptionError =
              'This offer is ${offer.status} and cannot be redeemed.';
          isScanning = true;
        });
        // Restart camera for next scan
        _cameraController.start();
        Get.snackbar(
          'Offer Not Active',
          'This offer is ${offer.status}',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      // All validations passed, load offer details
      setState(() {
        _scannedOffer = offer;
        _isLoadingOffer = false;
      });

      // Fetch customer information
      final customerId = qrData['customerId'] as String?;
      if (customerId != null && customerId.isNotEmpty) {
        await _loadCustomerInfo(customerId);
      } else {
        setState(() {
          _isLoadingCustomer = false;
        });
      }
    } catch (e) {
      print('❌ Error loading offer: $e');
      setState(() {
        _isLoadingOffer = false;
        _isLoadingCustomer = false;
        _scannedQRData = null; // Clear scanned data to show scanner view
        _redemptionError = 'Failed to load offer details: ${e.toString()}';
        isScanning = true;
      });
      // Restart camera for next scan
      _cameraController.start();
    }
  }

  Future<void> _loadCustomerInfo(String customerId) async {
    try {
      final customerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(customerId)
          .get();

      if (customerDoc.exists) {
        final customerData = customerDoc.data()!;
        setState(() {
          _customerInfo = UserModel.fromMap(customerData);
          _isLoadingCustomer = false;
        });
      } else {
        setState(() {
          _isLoadingCustomer = false;
        });
      }
    } catch (e) {
      print('❌ Error loading customer info: $e');
      setState(() {
        _isLoadingCustomer = false;
      });
    }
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

  /// Helper function to format time only (HH:MM AM/PM)
  String _formatTimeOnly(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final displayMinute = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  Future<void> _redeemOffer() async {
    if (_scannedQRData == null || _scannedOffer == null) {
      return;
    }

    try {
      setState(() {
        _isRedeeming = true;
        _redemptionError = null;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _redemptionError = 'User not authenticated';
          _isRedeeming = false;
        });
        return;
      }

      // Validate business ID matches
      final qrBusinessId = _scannedQRData!['businessId'] as String?;
      if (qrBusinessId != user.uid) {
        setState(() {
          _redemptionError = 'This offer is not valid at this business';
          _isRedeeming = false;
        });
        return;
      }

      // Check if QR code has expired (10 minutes)
      final validUntilStr = _scannedQRData!['validUntil'] as String?;
      if (validUntilStr != null) {
        final validUntil = DateTime.parse(validUntilStr);
        if (DateTime.now().isAfter(validUntil)) {
          setState(() {
            _redemptionError = 'QR code has expired.';
            _isRedeeming = false;
          });
          return;
        }
      }

      final redemptionCode = _scannedQRData!['redemptionCode'] as String?;
      if (redemptionCode == null) {
        setState(() {
          _redemptionError = 'Invalid redemption code';
          _isRedeeming = false;
        });
        return;
      }

      final customerId = _scannedQRData!['customerId'] as String?;
      if (customerId != null && customerId.isNotEmpty) {
        // Check if this customer has already redeemed this offer
        final existingRedemption = await FirebaseFirestore.instance
            .collection('redemptions')
            .where('offerId', isEqualTo: _scannedOffer!.id)
            .where('customerId', isEqualTo: customerId)
            .limit(1)
            .get();

        if (existingRedemption.docs.isNotEmpty) {
          Get.snackbar(
            'Already Redeemed',
            'This offer has already been redeemed by this customer',
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
          setState(() {
            _redemptionError =
                'This offer has already been redeemed by this customer';
            _isRedeeming = false;
          });
          return;
        }
      }

      // Check if this specific QR code has already been redeemed
      final redemptionDoc = await FirebaseFirestore.instance
          .collection('redemptions')
          .doc(redemptionCode)
          .get();

      if (redemptionDoc.exists) {
        Get.snackbar(
          'Already Redeemed',
          'This QR code has already been redeemed',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        setState(() {
          _redemptionError = 'This QR code has already been redeemed';
          _isRedeeming = false;
        });
        return;
      }

      // Save to redemptions collection
      await FirebaseFirestore.instance
          .collection('redemptions')
          .doc(redemptionCode)
          .set({
            'offerId': _scannedOffer!.id,
            'businessId': user.uid,
            'customerId': _scannedQRData!['customerId'] ?? '',
            'redemptionCode': redemptionCode,
            'discountPercentage': _scannedQRData!['discountPercentage'],
            'discountType': _scannedQRData!['discountType'],
            'actualPrice': _scannedOffer!.actualPrice,
            'amountPayable': _scannedOffer!.discountedPrice,
            'redeemedAt': FieldValue.serverTimestamp(),
            'redeemedBy': user.uid,
            'status': 'redeemed',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'qrData': {
              'generatedAt': _scannedQRData!['generatedAt'],
              'validUntil': _scannedQRData!['validUntil'],
            },
          });

      // Send redemption confirmation notification to customer (if we have an ID)
      if (customerId != null && customerId.isNotEmpty) {
        try {
          // Get business name for a nicer message
          final businessDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          final businessName =
              (businessDoc.data() ?? const {})['name'] as String? ??
              'Your favorite local business';

          await AdminNotificationHelper.instance.sendRedemptionConfirmation(
            customerId: customerId,
            businessName: businessName,
            offerTitle: _scannedOffer!.title,
            redemptionCode: redemptionCode,
          );
        } catch (e) {
          // Don't block redemption flow if notification fails
          debugPrint('❌ Failed to send redemption notification: $e');
        }
      }

      // Update offer redemption count
      await FirebaseFirestore.instance
          .collection('offers')
          .doc(_scannedOffer!.id)
          .update({
            'totalRedemptions': FieldValue.increment(1),
            'monthlyRedemptions': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Show success dialog
      Get.snackbar(
        'Success',
        'Offer redeemed successfully!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

      // Reset scanner for next scan
      Future.delayed(const Duration(seconds: 2), () {
        setState(() {
          _scannedQRData = null;
          _scannedOffer = null;
          _customerInfo = null;
          _isRedeeming = false;
          _redemptionError = null;
          isScanning = true;
        });
        _cameraController.start();
      });
    } catch (e) {
      print('❌ Error redeeming offer: $e');
      setState(() {
        _redemptionError = 'Failed to redeem offer: ${e.toString()}';
        _isRedeeming = false;
      });
    }
  }

  void _resetScanner() {
    setState(() {
      _scannedQRData = null;
      _scannedOffer = null;
      _customerInfo = null;
      _redemptionError = null;
      isScanning = true;
    });
    _cameraController.start();
  }

  void _toggleFlash() {
    _cameraController.toggleTorch();
  }

  void _switchCamera() {
    _cameraController.switchCamera();
  }

  void _submitManualCode() {
    final manualCode = manualCodeController.text.trim();

    if (manualCode.isEmpty) {
      Get.snackbar(
        'Error',
        'Please enter a valid code',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (_selectedOffer == null) {
      Get.snackbar(
        'Error',
        'Please select an offer first',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    // Build QR data with selected offer details
    final qrData = {
      'offerId': _selectedOffer!.id,
      'businessId': _selectedOffer!.businessId,
      'redemptionCode': manualCode,
      'customerId': _customerId ?? '', // Now we have customer ID
      'discountPercentage': _selectedOffer!.discountPercentage,
      'discountType': _selectedOffer!.discountType,
      'generatedAt': DateTime.now().toIso8601String(),
      'validUntil': DateTime.now()
          .add(const Duration(minutes: 10))
          .toIso8601String(),
      'isManualEntry': true,
    };

    Get.back(result: qrData);
  }

  void _selectOffer(OfferModel offer) {
    setState(() {
      _selectedOffer = offer;
      _showOfferSelection = false;
    });

    // Switch to manual input after selecting offer
    setState(() {
      isScanning = false;
    });
    _cameraController.pause();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (_scannedQRData != null) {
              _resetScanner();
            } else {
              Get.back();
            }
          },
        ),
        title: Text(
          _scannedQRData != null ? 'Scanned Offer' : 'Scan & Enter Code',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _showOfferSelection
          ? _buildOfferSelectionView()
          : Column(
              children: [
                // Selected Offer Banner
                // if (_selectedOffer != null) _buildSelectedOfferBanner(),

                // Tabs for switching between scan and manual input
                // Container(
                //   height: 50,
                //   margin: const EdgeInsets.all(16),
                //   decoration: BoxDecoration(
                //     color: Colors.grey[100],
                //     borderRadius: BorderRadius.circular(25),
                //   ),
                //   child: Row(
                //     children: [
                //       Expanded(
                //         child: GestureDetector(
                //           onTap: () {
                //             _cameraController.resetZoomScale();
                //             _cameraController.start();
                //             setState(() {
                //               isScanning = true;
                //             });
                //           },
                //           child: Container(
                //             decoration: BoxDecoration(
                //               color: isScanning
                //                   ? const Color(0xFF6B46C1)
                //                   : Colors.transparent,
                //               borderRadius: BorderRadius.circular(25),
                //             ),
                //             child: Center(
                //               child: Text(
                //                 'QR Scanner',
                //                 style: TextStyle(
                //                   color: isScanning
                //                       ? Colors.white
                //                       : Colors.grey[600],
                //                   fontWeight: FontWeight.bold,
                //                 ),
                //               ),
                //             ),
                //           ),
                //         ),
                //       ),
                //       Expanded(
                //         child: GestureDetector(
                //           onTap: () {
                //             if (_selectedOffer == null) {
                //               setState(() {
                //                 _showOfferSelection = true;
                //               });
                //               return;
                //             }
                //             setState(() {
                //               isScanning = false;
                //             });
                //             _cameraController.pause();
                //           },
                //           child: Container(
                //             decoration: BoxDecoration(
                //               color: !isScanning
                //                   ? const Color(0xFF6B46C1)
                //                   : Colors.transparent,
                //               borderRadius: BorderRadius.circular(25),
                //             ),
                //             child: Center(
                //               child: Text(
                //                 'Enter Code',
                //                 style: TextStyle(
                //                   color: !isScanning
                //                       ? Colors.white
                //                       : Colors.grey[600],
                //                   fontWeight: FontWeight.bold,
                //                 ),
                //               ),
                //             ),
                //           ),
                //         ),
                //       ),
                //     ],
                //   ),
                // ),

                // Show scanner or offer details
                Expanded(
                  child: _scannedQRData != null && _scannedOffer != null
                      ? _buildOfferDetailsView()
                      : _buildScannerView(),
                ),
              ],
            ),
      // // Floating action button to change offer
      // floatingActionButton: !_showOfferSelection
      //     ? FloatingActionButton(
      //         onPressed: () {
      //           setState(() {
      //             _showOfferSelection = true;
      //           });
      //         },
      //         backgroundColor: const Color(0xFF6B46C1),
      //         child: const Icon(Icons.local_offer, color: Colors.white),
      //       )
      //     : null,
    );
  }

  Widget _buildSelectedOfferBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF6B46C1).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6B46C1)),
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer, color: const Color(0xFF6B46C1), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedOffer!.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF6B46C1),
                  ),
                ),
                Text(
                  '${_selectedOffer!.discountPercentage}% ${_selectedOffer!.discountType}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.cancel, size: 18),
            onPressed: () {
              setState(() {
                _cameraController.resetZoomScale();
                _cameraController.start();
                setState(() {
                  isScanning = true;
                  _selectedOffer = null;
                });
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOfferSelectionView() {
    return Column(
      children: [
        // Offers List
        Expanded(
          child: _isLoadingOffers
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchOffers,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _offers.isEmpty
              ? const Center(
                  child: Text(
                    'No active offers found',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _offers.length,
                  itemBuilder: (context, index) {
                    final offer = _offers[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B46C1).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.local_offer,
                            color: const Color(0xFF6B46C1),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          offer.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${offer.discountPercentage}% ${offer.discountType}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _selectOffer(offer),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildScannerView() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Position QR code within the frame to scan',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6B46C1), width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: MobileScanner(
                useAppLifecycleState: false,
                controller: _cameraController,
                onDetect: _onDetect,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(Icons.flash_on, 'Flash', _toggleFlash),
              _buildControlButton(
                Icons.cameraswitch,
                'Switch Camera',
                _switchCamera,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildManualInputView() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF6B46C1).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.code, size: 40, color: Color(0xFF6B46C1)),
          ),
          const SizedBox(height: 24),

          Center(
            child: const Text(
              'Enter Customer Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please enter customer phone number and redemption code',
            style: TextStyle(color: Colors.grey, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Customer Phone Input
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customerPhoneController,
                    decoration: const InputDecoration(
                      hintText: 'Customer phone number...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    style: const TextStyle(fontSize: 16),
                    keyboardType: TextInputType.phone,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: _isSearchingCustomer
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.search,
                            color: Color(0xFF6B46C1),
                          ),
                          onPressed: _searchCustomerByPhone,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Customer Found Indicator
          if (_customerId != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Customer verified',
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Redemption Code Input
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: TextField(
              controller: manualCodeController,
              decoration: const InputDecoration(
                hintText: 'Enter redemption code...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _customerId != null ? _submitManualCode : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _customerId != null
                    ? const Color(0xFF6B46C1)
                    : Colors.grey,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: const Text(
                'Submit Redemption',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFF6B46C1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildOfferDetailsView() {
    if (_isLoadingOffer) {
      return const Center(child: CircularProgressIndicator());
    }

    // Show error view if there's an error and no offer (validation failed)
    if (_redemptionError != null && _scannedOffer == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline,
                  size: 60,
                  color: Colors.red[400],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Validation Failed',
                style: TextStyle(
                  color: Colors.red[700],
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _redemptionError!,
                  style: TextStyle(
                    color: Colors.red[600],
                    fontSize: 16,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _resetScanner,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_scanner, color: Colors.white),
                      const SizedBox(width: 8),
                      const Text(
                        'Scan Again',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_scannedOffer == null) {
      return const Center(
        child: Text(
          'No offer data available',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    final offer = _scannedOffer!;
    final discountText = _getDiscountText(offer);
    final redemptionCode = _scannedQRData!['redemptionCode'] ?? 'N/A';
    final validUntilStr = _scannedQRData!['validUntil'] as String?;
    final generatedAtStr = _scannedQRData!['generatedAt'] as String?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Offer Header Card
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                // Offer Image
                Container(
                  width: double.infinity,
                  height: 220,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: offer.imageUrl != null && offer.imageUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                          child: Image.network(
                            offer.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Text(
                                  _getBusinessTypeIcon(offer.type),
                                  style: const TextStyle(fontSize: 80),
                                ),
                              );
                            },
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF6B46C1).withOpacity(0.1),
                                const Color(0xFF6B46C1).withOpacity(0.05),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _getBusinessTypeIcon(offer.type),
                              style: const TextStyle(fontSize: 80),
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              offer.title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6B46C1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              discountText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        offer.description,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Offer Details Card
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: const Color(0xFF6B46C1),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Offer Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                    Icons.access_time,
                    'Valid Hours',
                    '${offer.startTime} - ${offer.endTime}',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(Icons.location_on, 'Location', offer.location),
                  const SizedBox(height: 12),
                  if (offer.expiresAt != null)
                    _buildInfoRow(
                      Icons.calendar_today,
                      'Expires',
                      _formatDate(offer.expiresAt!),
                    ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.analytics,
                    'Total Redemptions',
                    '${offer.totalRedemptions}',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.star,
                    'Rating',
                    offer.rating > 0
                        ? '${offer.rating.toStringAsFixed(1)} ⭐'
                        : 'No ratings yet',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Redemption Code Card
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.qr_code,
                        color: const Color(0xFF6B46C1),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Redemption Code',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B46C1).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF6B46C1).withOpacity(0.3),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        redemptionCode,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                          color: Color(0xFF6B46C1),
                        ),
                      ),
                    ),
                  ),
                  if (generatedAtStr != null || validUntilStr != null) ...[
                    const SizedBox(height: 12),
                    if (generatedAtStr != null)
                      Text(
                        'Generated: ${_formatDateTime(generatedAtStr)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    if (validUntilStr != null)
                      Text(
                        'Valid Until: ${_formatDateTime(validUntilStr)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Customer Information Card
          if (_customerInfo != null)
            Card(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          color: const Color(0xFF6B46C1),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Customer Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: const Color(
                            0xFF6B46C1,
                          ).withOpacity(0.1),
                          backgroundImage:
                              _customerInfo!.profileImagePath != null &&
                                  _customerInfo!.profileImagePath!.isNotEmpty
                              ? NetworkImage(_customerInfo!.profileImagePath!)
                              : null,
                          child:
                              _customerInfo!.profileImagePath == null ||
                                  _customerInfo!.profileImagePath!.isEmpty
                              ? Text(
                                  _customerInfo!.name.isNotEmpty
                                      ? _customerInfo!.name[0].toUpperCase()
                                      : 'C',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6B46C1),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _customerInfo!.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _customerInfo!.email,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _customerInfo!.phone,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_customerInfo!.customerLocation != null &&
                        _customerInfo!.customerLocation!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildInfoRow(
                        Icons.location_on,
                        'Customer Location',
                        _customerInfo!.customerLocation!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (_isLoadingCustomer)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          const SizedBox(height: 20),

          // Error Message
          if (_redemptionError != null)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[300]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red[700], size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _redemptionError!,
                      style: TextStyle(
                        color: Colors.red[700],
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Redeem Button or Scan Button (if error)
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isRedeeming
                  ? null
                  : _redemptionError != null
                  ? _resetScanner
                  : _redeemOffer,
              style: ElevatedButton.styleFrom(
                backgroundColor: _redemptionError != null
                    ? Colors.blue
                    : const Color(0xFF6B46C1),
                disabledBackgroundColor: Colors.grey[400],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
              ),
              child: _isRedeeming
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _redemptionError != null
                              ? Icons.qr_code_scanner
                              : Icons.check_circle_outline,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _redemptionError != null
                              ? 'Scan Again'
                              : 'Redeem Offer',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          // Scan Again Button
          // SizedBox(
          //   width: double.infinity,
          //   height: 50,
          //   child: OutlinedButton(
          //     onPressed: _resetScanner,
          //     style: OutlinedButton.styleFrom(
          //       side: const BorderSide(color: Color(0xFF6B46C1)),
          //       shape: RoundedRectangleBorder(
          //         borderRadius: BorderRadius.circular(12),
          //       ),
          //     ),
          //     child: const Text(
          //       'Scan Another QR',
          //       style: TextStyle(
          //         fontSize: 16,
          //         fontWeight: FontWeight.bold,
          //         color: Color(0xFF6B46C1),
          //       ),
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  String _getDiscountText(OfferModel offer) {
    if (offer.discountPercentage <= 0) {
      return 'Special Offer';
    }
    if (offer.discountType == 'percentage') {
      return '${offer.discountPercentage.toInt()}% off';
    } else {
      return '\$${offer.discountPercentage.toInt()} off';
    }
  }

  String _getBusinessTypeIcon(String businessType) {
    final icons = {
      'Restaurant': '🍽️',
      'Fast Food': '🍔',
      'Cafe & Coffee Shop': '☕',
      'Bakery': '🥖',
      'Pizza Shop': '🍕',
      'Ice Cream Parlor': '🍦',
      'Clothing Store': '👕',
      'Shoes Store': '👟',
      'Electronics Store': '📱',
      'Gym & Fitness Center': '💪',
      'Spa & Salon': '💅',
      'Pharmacy': '💊',
      'Cinema': '🎬',
      'Other': '🏪',
    };
    return icons[businessType] ?? '🏪';
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey[600], size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Tomorrow';
    } else if (difference.inDays == -1) {
      return 'Yesterday';
    } else if (difference.inDays > 0 && difference.inDays < 7) {
      return ' ${difference.inDays} days';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _formatDateTime(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString);
      final now = DateTime.now();
      final difference = dateTime.difference(now);

      if (difference.inMinutes.abs() < 1) {
        return 'Just now';
      } else if (difference.inMinutes.abs() < 60) {
        final minutes = difference.inMinutes.abs();
        return '$minutes minute${minutes > 1 ? 's' : ''} ${difference.isNegative ? 'ago' : 'from now'}';
      } else if (difference.inHours.abs() < 24) {
        final hours = difference.inHours.abs();
        return '$hours hour${hours > 1 ? 's' : ''} ${difference.isNegative ? 'ago' : 'from now'}';
      } else {
        final month = _getMonthName(dateTime.month);
        return '${dateTime.day} $month ${dateTime.year}, ${_formatTime(dateTime)}';
      }
    } catch (e) {
      return dateTimeString;
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final displayMinute = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }
}
