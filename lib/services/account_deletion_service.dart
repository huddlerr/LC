import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:locals_only/services/firebase_service.dart';

class AccountDeletionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Delete user account and all related data
  static Future<void> deleteAccount() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user logged in');
      }

      final userId = currentUser.uid;

      // Get user data to determine account type
      final userData = await FirebaseService.getUserFromFirestore(userId);
      if (userData == null) {
        throw Exception('User data not found');
      }

      final accountType = userData.accountType; // 'customer' or 'business'

      debugPrint('🗑️ Starting account deletion for user: $userId');
      debugPrint('Account type: $accountType');

      // Delete all related data in parallel where possible
      await Future.wait([
        _deleteUserDocument(userId, accountType),
        _deleteRedemptions(userId, accountType),
        _deleteOffers(userId, accountType),
        _deleteReviewsAndFeedback(userId, accountType),
        _deleteNotifications(userId),
        _deleteNotificationSettings(userId),
        _deletePrivacySettings(userId),
      ]);

      // Delete Firebase Auth user (must be last)
      await currentUser.delete();

      debugPrint('✅ Account deleted successfully');
    } catch (e) {
      debugPrint('❌ Error deleting account: $e');
      rethrow;
    }
  }

  /// Delete user document from customers or businesses collection
  static Future<void> _deleteUserDocument(
    String userId,
    String accountType,
  ) async {
    try {
      final collection = accountType == 'customer' ? 'customers' : 'businesses';

      await _firestore.collection(collection).doc(userId).delete();

      // Also try to delete from 'users' collection if it exists
      try {
        await _firestore.collection('users').doc(userId).delete();
      } catch (e) {
        // Ignore if doesn't exist
        debugPrint('⚠️ users collection document not found: $e');
      }

      debugPrint('✅ Deleted user document from $collection');
    } catch (e) {
      debugPrint('❌ Error deleting user document: $e');
      rethrow;
    }
  }

  /// Delete redemptions related to the user
  static Future<void> _deleteRedemptions(
    String userId,
    String accountType,
  ) async {
    try {
      Query query;

      if (accountType == 'customer') {
        // Delete redemptions where customerId matches
        query = _firestore
            .collection('redemptions')
            .where('customerId', isEqualTo: userId);
      } else {
        // Delete redemptions where businessId matches
        query = _firestore
            .collection('redemptions')
            .where('businessId', isEqualTo: userId);
      }

      final querySnapshot = await query.get();

      // Delete in batches (Firestore batch limit is 500)
      final batch = _firestore.batch();
      int batchCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        batchCount++;

        // Commit batch if it reaches 500 operations
        if (batchCount >= 500) {
          await batch.commit();
          batchCount = 0;
        }
      }

      // Commit remaining deletions
      if (batchCount > 0) {
        await batch.commit();
      }

      debugPrint(
        '✅ Deleted ${querySnapshot.docs.length} redemption documents',
      );
    } catch (e) {
      debugPrint('❌ Error deleting redemptions: $e');
      // Don't throw - continue with other deletions
    }
  }

  /// Delete offers (only for business accounts)
  static Future<void> _deleteOffers(String userId, String accountType) async {
    if (accountType != 'business') {
      return; // Customers don't have offers
    }

    try {
      final querySnapshot = await _firestore
          .collection('offers')
          .where('businessId', isEqualTo: userId)
          .get();

      // Delete in batches
      final batch = _firestore.batch();
      int batchCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        batchCount++;

        if (batchCount >= 500) {
          await batch.commit();
          batchCount = 0;
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }

      debugPrint('✅ Deleted ${querySnapshot.docs.length} offer documents');
    } catch (e) {
      debugPrint('❌ Error deleting offers: $e');
      // Don't throw - continue with other deletions
    }
  }

  /// Delete reviews and feedback (R&F collection)
  static Future<void> _deleteReviewsAndFeedback(
    String userId,
    String accountType,
  ) async {
    try {
      Query query;

      if (accountType == 'customer') {
        // Delete reviews where customerId matches
        query = _firestore
            .collection('R&F')
            .where('customerId', isEqualTo: userId);
      } else {
        // Delete reviews where businessId matches
        query = _firestore
            .collection('R&F')
            .where('businessId', isEqualTo: userId);
      }

      final querySnapshot = await query.get();

      // Delete in batches
      final batch = _firestore.batch();
      int batchCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        batchCount++;

        if (batchCount >= 500) {
          await batch.commit();
          batchCount = 0;
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }

      debugPrint(
        '✅ Deleted ${querySnapshot.docs.length} review/feedback documents',
      );
    } catch (e) {
      debugPrint('❌ Error deleting reviews and feedback: $e');
      // Don't throw - continue with other deletions
    }
  }

  /// Delete notifications
  static Future<void> _deleteNotifications(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      // Delete in batches
      final batch = _firestore.batch();
      int batchCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        batchCount++;

        if (batchCount >= 500) {
          await batch.commit();
          batchCount = 0;
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }

      debugPrint(
        '✅ Deleted ${querySnapshot.docs.length} notification documents',
      );
    } catch (e) {
      debugPrint('❌ Error deleting notifications: $e');
      // Don't throw - continue with other deletions
    }
  }

  /// Delete notification settings
  static Future<void> _deleteNotificationSettings(String userId) async {
    try {
      await _firestore
          .collection('notificationSettings')
          .doc(userId)
          .delete();

      debugPrint('✅ Deleted notification settings');
    } catch (e) {
      debugPrint('❌ Error deleting notification settings: $e');
      // Don't throw - continue with other deletions
    }
  }

  /// Delete privacy settings
  static Future<void> _deletePrivacySettings(String userId) async {
    try {
      await _firestore.collection('privacySettings').doc(userId).delete();

      debugPrint('✅ Deleted privacy settings');
    } catch (e) {
      debugPrint('❌ Error deleting privacy settings: $e');
      // Don't throw - continue with other deletions
    }
  }
}

