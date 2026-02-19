import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:locals_only/models/offer_model.dart';

enum OfferInteractionType { view, intent, redeem }

class PersonalizationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'user_personalization';

  // Weights define how strongly each interaction should influence preferences.
  static const Map<OfferInteractionType, double> _interactionWeights = {
    OfferInteractionType.view: 1.0,
    OfferInteractionType.intent: 2.5,
    OfferInteractionType.redeem: 5.0,
  };

  /// Record an interaction for a user + offer combo.
  /// Uses Firestore atomic increments so it is safe to call frequently.
  static Future<void> recordInteraction({
    required String userId,
    required OfferModel offer,
    required OfferInteractionType interaction,
  }) async {
    if (userId.isEmpty) return;

    try {
      final weight = _interactionWeights[interaction] ?? 1.0;
      final typeKey = (offer.type.isNotEmpty ? offer.type : 'Other').trim();
      final docRef = _firestore.collection(_collectionName).doc(userId);

      await docRef.set({
        'categoryWeights.$typeKey': FieldValue.increment(weight),
        'lastInteractionAt': FieldValue.serverTimestamp(),
        'lastInteraction': {
          'offerId': offer.id,
          'offerTitle': offer.title,
          'businessId': offer.businessId,
          'type': typeKey,
          'interaction': interaction.name,
        },
      }, SetOptions(merge: true));
    } catch (e, stack) {
      debugPrint('⚠️ Failed to record personalization event: $e');
      debugPrint(stack.toString());
    }
  }

  /// Fetch the stored interest weights for the current user.
  /// Returns an empty map when no personalization data exists yet.
  static Future<Map<String, double>> getUserInterestProfile(
    String userId,
  ) async {
    if (userId.isEmpty) return {};

    try {
      final doc =
          await _firestore.collection(_collectionName).doc(userId).get();
      if (!doc.exists) return {};

      final data = doc.data();
      if (data == null) return {};

      final rawWeights = Map<String, dynamic>.from(
        data['categoryWeights'] ?? <String, dynamic>{},
      );

      return rawWeights.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      );
    } catch (e, stack) {
      debugPrint('⚠️ Failed to load personalization profile: $e');
      debugPrint(stack.toString());
      return {};
    }
  }

  /// Convenience helper to normalize weights so they sum to 1.
  static Map<String, double> normalizeWeights(Map<String, double> weights) {
    if (weights.isEmpty) return {};
    final total = weights.values.fold<double>(0, (sum, value) => sum + value);
    if (total == 0) return {};

    return weights.map((key, value) => MapEntry(key, value / total));
  }

  /// Returns the top-N categories based on weight (normalized).
  static List<String> getTopCategories(
    Map<String, double> weights, {
    int limit = 3,
    double minShare = 0.15,
  }) {
    if (weights.isEmpty) return [];
    final normalized = normalizeWeights(weights);

    final sortedEntries = normalized.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedEntries
        .where((entry) => entry.value >= minShare)
        .take(limit)
        .map((entry) => entry.key)
        .toList();
  }

  static double weightForInteraction(OfferInteractionType interaction) {
    return _interactionWeights[interaction] ?? 1.0;
  }
}

