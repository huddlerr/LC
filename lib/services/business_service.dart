import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locals_only/models/user_model.dart';

class BusinessService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Fetch business details by businessId from users collection
  static Future<UserModel?> getBusinessDetails(String businessId) async {
    try {
      final doc = await _firestore.collection('users').doc(businessId).get();

      if (doc.exists) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error fetching business details: $e');
      return null;
    }
  }

  /// Fetch multiple business details by businessIds
  static Future<Map<String, UserModel>> getBusinessDetailsBatch(
    List<String> businessIds,
  ) async {
    try {
      final Map<String, UserModel> businessDetails = {};

      // Firestore 'in' queries are limited to 10 items, so we need to batch them
      const batchSize = 10;
      for (int i = 0; i < businessIds.length; i += batchSize) {
        final batch = businessIds.skip(i).take(batchSize).toList();

        final querySnapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        for (final doc in querySnapshot.docs) {
          businessDetails[doc.id] = UserModel.fromMap(doc.data());
        }
      }

      return businessDetails;
    } catch (e) {
      print('Error fetching business details batch: $e');
      return {};
    }
  }

  /// Get business name by businessId with caching
  static Future<String> getBusinessName(String businessId) async {
    try {
      final business = await getBusinessDetails(businessId);
      return business?.name ?? 'Unknown Business';
    } catch (e) {
      print('Error fetching business name: $e');
      return 'Unknown Business';
    }
  }
}
