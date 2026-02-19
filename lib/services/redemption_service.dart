import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

class RedemptionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Validate and redeem a QR code
  /// Returns a map with validation result and details
  static Future<Map<String, dynamic>> validateAndRedeemQR(
    String qrData,
    String businessId,
  ) async {
    try {
      // Parse QR code data
      final Map<String, dynamic> data = jsonDecode(qrData);

      final String offerId = data['offerId'];
      final String qrBusinessId = data['businessId'];
      final String redemptionCode = data['redemptionCode'];
      final String? validUntilStr = data['validUntil'];

      // Verify business ID matches
      if (qrBusinessId != businessId) {
        return {
          'success': false,
          'message': 'This offer is not valid at this business',
        };
      }

      // Check if QR code is still valid (10 minutes)
      if (validUntilStr != null) {
        final validUntil = DateTime.parse(validUntilStr);
        if (DateTime.now().isAfter(validUntil)) {
          return {
            'success': false,
            'message': 'QR code has expired. Please regenerate.',
          };
        }
      }

      // Check if redemption code has already been used
      final redemptionDoc = await _firestore
          .collection('redemptions')
          .doc(redemptionCode)
          .get();

      if (redemptionDoc.exists) {
        return {
          'success': false,
          'message': 'This QR code has already been redeemed',
        };
      }

      // Get offer details
      final offerDoc = await _firestore.collection('offers').doc(offerId).get();

      if (!offerDoc.exists) {
        return {'success': false, 'message': 'Offer not found'};
      }

      final offerData = offerDoc.data()!;

      // Check if offer is still active
      if (offerData['expiresAt'] != null) {
        final expiresAt = (offerData['expiresAt'] as Timestamp).toDate();
        if (DateTime.now().isAfter(expiresAt)) {
          return {'success': false, 'message': 'This offer has expired'};
        }
      }

      // Record the redemption
      await _firestore.collection('redemptions').doc(redemptionCode).set({
        'offerId': offerId,
        'businessId': businessId,
        'redemptionCode': redemptionCode,
        'redeemedAt': FieldValue.serverTimestamp(),
        'discountPercentage': data['discountPercentage'],
        'discountType': data['discountType'],
      });

      // Update offer redemption count
      await _firestore.collection('offers').doc(offerId).update({
        'totalRedemptions': FieldValue.increment(1),
      });

      return {
        'success': true,
        'message': 'Offer redeemed successfully!',
        'offerData': offerData,
        'discount': data['discountPercentage'],
        'discountType': data['discountType'],
      };
    } catch (e) {
      print('Error validating QR code: $e');
      return {'success': false, 'message': 'Invalid QR code format'};
    }
  }

  /// Get redemption history for a business
  static Future<List<Map<String, dynamic>>> getBusinessRedemptions(
    String businessId, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection('redemptions')
          .where('businessId', isEqualTo: businessId)
          .orderBy('redeemedAt', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Error fetching redemptions: $e');
      return [];
    }
  }

  /// Get redemption statistics for a business
  static Future<Map<String, dynamic>> getRedemptionStats(
    String businessId,
  ) async {
    try {
      // Get total redemptions
      final totalSnapshot = await _firestore
          .collection('redemptions')
          .where('businessId', isEqualTo: businessId)
          .get();

      // Get redemptions today
      final todayStart = DateTime.now().copyWith(
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
      );

      final todaySnapshot = await _firestore
          .collection('redemptions')
          .where('businessId', isEqualTo: businessId)
          .where('redeemedAt', isGreaterThanOrEqualTo: todayStart)
          .get();

      // Get redemptions this week
      final weekStart = DateTime.now().subtract(const Duration(days: 7));

      final weekSnapshot = await _firestore
          .collection('redemptions')
          .where('businessId', isEqualTo: businessId)
          .where('redeemedAt', isGreaterThanOrEqualTo: weekStart)
          .get();

      return {
        'totalRedemptions': totalSnapshot.docs.length,
        'todayRedemptions': todaySnapshot.docs.length,
        'weekRedemptions': weekSnapshot.docs.length,
      };
    } catch (e) {
      print('Error fetching redemption stats: $e');
      return {
        'totalRedemptions': 0,
        'todayRedemptions': 0,
        'weekRedemptions': 0,
      };
    }
  }
}
