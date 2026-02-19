import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/controllers/customer_home_controller.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/services/business_service.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:locals_only/screens/location/location_picker_screen.dart';
import 'package:geocoding/geocoding.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:convert';
import 'package:locals_only/services/personalization_service.dart';
import 'package:locals_only/screens/notifications/admin_notifications.dart';

class OfferDetailScreen extends StatefulWidget {
  final OfferModel offer;
  final double? distance;

  const OfferDetailScreen({Key? key, required this.offer, this.distance})
    : super(key: key);

  @override
  State<OfferDetailScreen> createState() => _OfferDetailScreenState();
}

class _OfferDetailScreenState extends State<OfferDetailScreen> {
  UserModel? _businessDetails;
  bool _isLoadingBusiness = true;
  String? _locationName;
  bool _isLoadingLocation = false;
  String? _redemptionCode;
  DateTime? _qrCodeGeneratedAt;
  bool _isRedeemed = false;
  bool _isCheckingRedemption = true;
  StreamSubscription<QuerySnapshot>? _redemptionSubscription;
  bool? _hasSubmittedFeedback;
  bool _isRedeemDialogOpen = false;
  bool _hasLoggedRedemptionEvent = false;

  @override
  void initState() {
    super.initState();
    _loadBusinessDetails();
    _loadLocationName();
    _listenToRedemptionStatus();
    _checkExistingFeedback();
    _recordPersonalizationEvent(OfferInteractionType.view);
  }

  Future<void> _checkExistingFeedback() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _hasSubmittedFeedback = false;
        });
        return;
      }
      // no-op
      final query = await FirebaseFirestore.instance
          .collection('R&F')
          .where('offerId', isEqualTo: widget.offer.id)
          .where('customerId', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (mounted) {
        setState(() {
          _hasSubmittedFeedback = query.docs.isNotEmpty;
        });
      }
    } catch (e) {
      print('Error checking existing feedback: $e');
      // ignore
    }
  }

  void _showFeedbackDialog(BuildContext context) {
    double tempRating = 0;
    final TextEditingController feedbackController = TextEditingController();
    bool isSubmitting = false;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Feedback',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(
            begin: 0.9,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: FadeTransition(
            opacity: animation,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Rate Your Experience',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF14B8A6),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: List.generate(5, (index) {
                            final starIndex = index + 1;
                            final filled = tempRating >= starIndex;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  tempRating = starIndex.toDouble();
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Icon(
                                  filled ? Icons.star : Icons.star_border,
                                  size: 28,
                                  color: const Color(0xFFB100B1),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Feedback (optional)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: feedbackController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Tell us about your experience...',
                            filled: true,
                            fillColor: Colors.grey[100],
                            border: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: Color(0xFF14B8A6),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (tempRating == 0) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Please select a rating',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    setState(() {
                                      isSubmitting = true;
                                    });
                                    try {
                                      final currentUser =
                                          FirebaseAuth.instance.currentUser;
                                      final userId = currentUser?.uid ?? '';

                                      // Save rating & feedback
                                      final docRef = await FirebaseFirestore
                                          .instance
                                          .collection('R&F')
                                          .add({
                                            'offerId': widget.offer.id,
                                            'businessId':
                                                widget.offer.businessId,
                                            'customerId': userId,
                                            'rating': tempRating,
                                            'feedback': feedbackController.text
                                                .trim(),
                                            'createdAt':
                                                FieldValue.serverTimestamp(),
                                          });

                                      // Notify business about new review (non-blocking)
                                      try {
                                        String customerName = 'Customer';
                                        if (currentUser != null) {
                                          final userDoc =
                                              await FirebaseFirestore.instance
                                                  .collection('users')
                                                  .doc(currentUser.uid)
                                                  .get();
                                          final data = userDoc.data();
                                          if (data != null &&
                                              (data['name'] as String?)
                                                      ?.isNotEmpty ==
                                                  true) {
                                            customerName =
                                                data['name'] as String;
                                          }
                                        }

                                        final success =
                                            await AdminNotificationHelper
                                                .instance
                                                .notifyBusinessOfNewReview(
                                                  businessId:
                                                      widget.offer.businessId,
                                                  customerName: customerName,
                                                  rating: tempRating.toInt(),
                                                  reviewId: docRef.id,
                                                );

                                        if (success) {
                                          debugPrint(
                                            '✅ Review notification sent to business ${widget.offer.businessId} for review ${docRef.id}',
                                          );
                                        } else {
                                          debugPrint(
                                            '⚠️ Review notification call completed but reported failure for business ${widget.offer.businessId}, review ${docRef.id}',
                                          );
                                        }
                                      } catch (e) {
                                        // Do not block UX if notification fails
                                        debugPrint(
                                          'Failed to send review notification: $e',
                                        );
                                      }
                                      if (mounted) {
                                        setState(() {
                                          _hasSubmittedFeedback = true;
                                        });
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Thanks for your feedback!',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      print(
                                        'Error saving rating & feedback: $e',
                                      );
                                      if (mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Failed to submit. Please try again.',
                                            ),
                                          ),
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() {
                                          isSubmitting = false;
                                        });
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF14B8A6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Submit',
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
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _redemptionSubscription?.cancel();
    super.dispose();
  }

  // Generate a unique redemption code for the QR
  String _generateRedemptionCode() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final offerPrefix = widget.offer.id.substring(0, 4).toUpperCase();
    final randomSuffix = (timestamp % 10000).toString().padLeft(4, '0');
    return '$offerPrefix-$randomSuffix';
  }

  // Generate QR code data
  String _generateQRData() {
    final now = DateTime.now();

    // Check if QR code needs to be regenerated (null or expired)
    bool needsRegeneration = false;

    if (_redemptionCode == null || _qrCodeGeneratedAt == null) {
      needsRegeneration = true;
    } else {
      // Check if the current QR code has expired (10 minutes validity)
      final expiryTime = _qrCodeGeneratedAt!.add(const Duration(minutes: 10));
      if (now.isAfter(expiryTime)) {
        needsRegeneration = true;
      }
    }

    // Generate new code if needed
    if (needsRegeneration) {
      _redemptionCode = _generateRedemptionCode();
      _qrCodeGeneratedAt = now;
    }

    final qrData = {
      'offerId': widget.offer.id,
      'businessId': widget.offer.businessId,
      'redemptionCode': _redemptionCode,
      'customerId': FirebaseAuth.instance.currentUser?.uid ?? '',
      'discountPercentage': widget.offer.discountPercentage,
      'discountType': widget.offer.discountType,
      'generatedAt': _qrCodeGeneratedAt?.toIso8601String(),
      'validUntil': _qrCodeGeneratedAt
          ?.add(const Duration(minutes: 10))
          .toIso8601String(),
    };

    return jsonEncode(qrData);
  }

  Future<void> _loadBusinessDetails() async {
    try {
      final business = await BusinessService.getBusinessDetails(
        widget.offer.businessId,
      );
      if (mounted) {
        setState(() {
          _businessDetails = business;
          _isLoadingBusiness = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingBusiness = false;
        });
      }
      print('Error loading business details: $e');
    }
  }

  Future<void> _loadLocationName() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      // Check if the location is already a readable name or if it's coordinates
      if (_isCoordinateString(widget.offer.location)) {
        // If it's coordinates, use reverse geocoding to get the address
        final placemarks = await placemarkFromCoordinates(
          widget.offer.latitude,
          widget.offer.longitude,
        );

        if (placemarks.isNotEmpty) {
          final placemark = placemarks.first;
          final address = _formatAddress(placemark);
          if (mounted) {
            setState(() {
              _locationName = address;
              _isLoadingLocation = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _locationName = 'Location not found';
              _isLoadingLocation = false;
            });
          }
        }
      } else {
        // If it's already a readable name, use it directly
        if (mounted) {
          setState(() {
            _locationName = widget.offer.location;
            _isLoadingLocation = false;
          });
        }
      }
    } catch (e) {
      print('Error loading location name: $e');
      if (mounted) {
        setState(() {
          _locationName = widget.offer.location; // Fallback to original
          _isLoadingLocation = false;
        });
      }
    }
  }

  bool _isCoordinateString(String location) {
    // Check if the location string looks like coordinates
    final parts = location.split(',');
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0].trim());
      final lng = double.tryParse(parts[1].trim());
      return lat != null && lng != null;
    }
    return false;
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

  void _listenToRedemptionStatus() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _isCheckingRedemption = false;
        });
        return;
      }

      // Listen to redemptions in real-time for this offer and customer
      _redemptionSubscription = FirebaseFirestore.instance
          .collection('redemptions')
          .where('offerId', isEqualTo: widget.offer.id)
          .where('customerId', isEqualTo: user.uid)
          .limit(1)
          .snapshots()
          .listen(
            (snapshot) {
              if (mounted) {
                final redeemed = snapshot.docs.isNotEmpty;
                setState(() {
                  _isRedeemed = redeemed;
                  _isCheckingRedemption = false;
                });
                if (_isRedeemed) {
                  _checkExistingFeedback();
                  if (!_hasLoggedRedemptionEvent) {
                    _hasLoggedRedemptionEvent = true;
                    _recordPersonalizationEvent(OfferInteractionType.redeem);
                  }
                }
                if (_isRedeemDialogOpen && _isRedeemed) {
                  Navigator.of(context, rootNavigator: true).pop();
                  _isRedeemDialogOpen = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _showFeedbackDialog(context);
                  });
                }
              }
            },
            onError: (error) {
              print('Error listening to redemption status: $error');
              if (mounted) {
                setState(() {
                  _isCheckingRedemption = false;
                });
              }
            },
          );
    } catch (e) {
      print('Error setting up redemption listener: $e');
      if (mounted) {
        setState(() {
          _isCheckingRedemption = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB100B1),
      body: Column(
        children: [
          SizedBox(height: 10),
          // Header with back button
          SafeArea(
            child: Container(
              height: 20,
              child: Center(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(width: 20),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(
                        Icons.arrow_back_ios,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 20),
                    const Text(
                      'View Offer',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Content
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(20),
                  topLeft: Radius.circular(20),
                ),
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 30 * (1 - value)),
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        // Offer Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            children: [
                              // Offer Image
                              Container(
                                width: double.infinity,
                                height: 160,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child:
                                    widget.offer.imageUrl != null &&
                                        widget.offer.imageUrl!.isNotEmpty
                                    ? Image.network(
                                        widget.offer.imageUrl!,
                                        width: double.infinity,
                                        height: 160,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey[200],
                                                child: Center(
                                                  child: Text(
                                                    _getBusinessTypeIcon(
                                                      widget.offer.type,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 28,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                      )
                                    : Container(
                                        color: Colors.grey[200],
                                        child: Center(
                                          child: Text(
                                            _getBusinessTypeIcon(
                                              widget.offer.type,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 28,
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                              // Offer Tag
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB100B1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _getDiscountText(widget.offer),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Business Name
                        Text(
                          _isLoadingBusiness
                              ? 'Loading...'
                              : _businessDetails?.name ?? 'Unknown Business',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w300,
                            // color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Combined Discount and Offer Title
                        Text(
                          '${_getDiscountText(widget.offer)} - ${widget.offer.title}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildPriceSummary(),
                        const SizedBox(height: 3),
                        Text(
                          'Enjoy ${_getDiscountText(widget.offer)} at ${_businessDetails?.name ?? ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w300,
                            color: Colors.grey[600],
                          ),
                        ),

                        const SizedBox(height: 10),
                        // Location and Timing Info
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 16,
                              color: Colors.black,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              _getDistanceString(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black,
                              ),
                            ),

                            const SizedBox(width: 16),
                            Icon(
                              Icons.access_time,
                              size: 16,
                              color: Colors.black,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _getTimingString(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                        if (_isRedeemed && _hasSubmittedFeedback == false)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _showFeedbackDialog(context);
                                },
                                icon: const Icon(
                                  Icons.star_rate_rounded,
                                  size: 22,
                                  color: Color(0xFFB100B1),
                                ),
                                label: const Text(
                                  'Give Feedback',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFB100B1),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFB100B1),
                                  backgroundColor: const Color(0xFFF9F5FF),
                                  side: const BorderSide(
                                    color: Color(0xFFB100B1),
                                    width: 1.2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        // Offer Details Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Offer Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildBulletPoint(
                                'Actual Price: ${_formatPrice(widget.offer.actualPrice)}',
                              ),
                              _buildBulletPoint(
                                'You Pay: ${_formatPrice(widget.offer.discountedPrice)}',
                              ),
                              _buildBulletPoint(
                                'You Save: ${_formatPrice(_getSavings())}',
                              ),
                              _buildBulletPoint(widget.offer.description),
                              _buildBulletPoint(
                                'Show QR Code to cashier to redeem.',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Location & Contact Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Location & Contact',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    size: 18,
                                    color: Colors.grey[700],
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _isLoadingLocation
                                        ? Row(
                                            children: [
                                              SizedBox(
                                                width: 12,
                                                height: 12,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.grey[600]!),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Loading location...',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          )
                                        : Text(
                                            _locationName ??
                                                'Location not available',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () {
                                  // Navigate to location picker to show offer location and directions
                                  final locationString =
                                      '${widget.offer.latitude},${widget.offer.longitude}';
                                  print(
                                    'Opening map with location: $locationString',
                                  );

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          LocationPickerScreen(
                                            initialLocation: locationString,
                                            showDirections: true,
                                          ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        size: 16,
                                        color: Colors.grey[700],
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Open In Map',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    Icons.phone,
                                    size: 18,
                                    color: Colors.grey[700],
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _businessDetails?.phone ??
                                        'Contact not available',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Redeem Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isCheckingRedemption || _isRedeemed
                                ? null
                                : () {
                                    _showRedeemDialog(context);
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isRedeemed
                                  ? Colors.grey[400]
                                  : const Color(0xFF14B8A6),
                              disabledBackgroundColor: Colors.grey[400],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: _isCheckingRedemption
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    _isRedeemed ? 'Redeemed' : 'Redeem Now',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: Colors.black87,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSummary() {
    final actual = widget.offer.actualPrice;
    final discounted = widget.offer.discountedPrice;

    return Row(
      children: [
        Text(
          _formatPrice(actual),
          style: const TextStyle(
            fontSize: 16,
            color: Colors.grey,
            decoration: TextDecoration.lineThrough,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _formatPrice(discounted),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF14B8A6),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  double _getSavings() {
    final savings = widget.offer.actualPrice - widget.offer.discountedPrice;
    return savings < 0 ? 0 : savings;
  }

  String _formatPrice(double value) {
    return '\$${value.toStringAsFixed(2)}';
  }

  void _showRedeemDialog(BuildContext context) {
    _isRedeemDialogOpen = true;
    _recordPersonalizationEvent(OfferInteractionType.intent);
    final _redeemDialogFuture = showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Redeem',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(
            begin: 0.8,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: FadeTransition(
            opacity: animation,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top section with image, business name, and badges
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Business/Offer Image
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child:
                                      widget.offer.imageUrl != null &&
                                          widget.offer.imageUrl!.isNotEmpty
                                      ? Image.network(
                                          widget.offer.imageUrl!,
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Center(
                                                  child: Text(
                                                    _getBusinessTypeIcon(
                                                      widget.offer.type,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 28,
                                                    ),
                                                  ),
                                                );
                                              },
                                        )
                                      : Center(
                                          child: Text(
                                            _getBusinessTypeIcon(
                                              widget.offer.type,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 28,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Business info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _businessDetails?.name ??
                                          widget.offer.title,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 8),

                                    // Discount Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFB100B1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        _getDiscountText(widget.offer),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _buildPriceSummary(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Location and timing info
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 14,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _getDistanceString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.location_city,
                                size: 14,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Local',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _getTimingString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Verification Required Section
                          Row(
                            children: const [
                              Icon(
                                Icons.lock,
                                color: Color(0xFF14B8A6),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Verification Required',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Show this screen to cashier to redeem your discount',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // QR Code - Centered
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.black,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: QrImageView(
                                data: _generateQRData(),
                                version: QrVersions.auto,
                                size: 200.0,
                                backgroundColor: Colors.white,
                                errorStateBuilder: (cxt, err) {
                                  return const Center(
                                    child: Text(
                                      'Error generating QR code',
                                      textAlign: TextAlign.center,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Code - Centered
                          // QR data is already generated when building the QRImageView above
                          // This ensures a fresh code is generated if expired
                          Center(
                            child: Text(
                              _redemptionCode ?? _generateRedemptionCode(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: Text(
                              'Valid for 10 mints after opening',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Terms
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Terms:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Not valid with other offers',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Redeem Button
                          // SizedBox(
                          //   width: double.infinity,
                          //   height: 52,
                          //   child: ElevatedButton(
                          //     onPressed: () {
                          //       Navigator.pop(context);
                          //     },
                          //     style: ElevatedButton.styleFrom(
                          //       backgroundColor: const Color(0xFF14B8A6),
                          //       shape: RoundedRectangleBorder(
                          //         borderRadius: BorderRadius.circular(12),
                          //       ),
                          //       elevation: 0,
                          //     ),
                          //     child: const Text(
                          //       'Redeem Now',
                          //       style: TextStyle(
                          //         color: Colors.white,
                          //         fontSize: 16,
                          //         fontWeight: FontWeight.w600,
                          //       ),
                          //     ),
                          //   ),
                          // ),
                        ],
                      ),
                    ),

                    // Close Button - Top Right
                    Positioned(
                      top: 16,
                      right: 16,
                      child: GestureDetector(
                        onTap: () {
                          _isRedeemDialogOpen = false;
                          Navigator.pop(context);
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Color(0xFF14B8A6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    _redeemDialogFuture.then((_) {
      _isRedeemDialogOpen = false;
    });
  }

  void _recordPersonalizationEvent(OfferInteractionType interaction) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    unawaited(
      PersonalizationService.recordInteraction(
        userId: user.uid,
        offer: widget.offer,
        interaction: interaction,
      ),
    );

    if (Get.isRegistered<CustomerHomeController>(tag: 'customer_home')) {
      // Defer local feed reordering until after the current frame to avoid
      // triggering Obx updates during the build phase.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<CustomerHomeController>(tag: 'customer_home')) {
          final controller = Get.find<CustomerHomeController>(
            tag: 'customer_home',
          );
          controller.registerLocalPersonalizationSignal(
            widget.offer.type,
            interaction,
          );
        }
      });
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

  String _getDistanceString() {
    if (widget.distance != null) {
      if (widget.distance! < 1) {
        return '${(widget.distance! * 1000).toInt()}m away';
      } else {
        return '${widget.distance!.toStringAsFixed(1)} miles away';
      }
    }
    return 'Distance unavailable';
  }

  String _getTimingString() {
    if (widget.offer.expiresAt != null) {
      final now = DateTime.now();
      final endDate = widget.offer.expiresAt!;
      final difference = endDate.difference(now);

      if (difference.inDays > 0) {
        return '${difference.inDays}d left';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h left';
      } else {
        return 'Expires soon';
      }
    }
    return 'Available';
  }
}
