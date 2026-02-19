import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:locals_only/models/offer_model.dart';

class AnalyticsController extends GetxController {
  // Reactive variables
  final RxBool _isLoading = true.obs;
  final RxString _errorMessage = ''.obs;

  // Analytics data
  final RxInt _totalOffers = 0.obs;
  final RxInt _activeOffers = 0.obs;
  final RxInt _totalRedemptions = 0.obs;
  final RxDouble _averageRating = 0.0.obs;

  // Chart data
  final RxList<Map<String, dynamic>> _weeklyRedemptions =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> _mostRedeemedOffers =
      <Map<String, dynamic>>[].obs;
  final RxList<OfferModel> _offersPerformance = <OfferModel>[].obs;
  final RxList<Map<String, dynamic>> _recentFeedbacks =
      <Map<String, dynamic>>[].obs;

  // Pagination for offers performance table
  final RxList<OfferModel> _allOffers = <OfferModel>[].obs;
  final RxInt _currentPage = 0.obs;
  final RxInt _itemsPerPage = 5.obs;
  final RxBool _hasMoreItems = true.obs;

  // Getters
  bool get isLoading => _isLoading.value;
  String get errorMessage => _errorMessage.value;
  int get totalOffers => _totalOffers.value;
  int get activeOffers => _activeOffers.value;
  int get totalRedemptions => _totalRedemptions.value;
  double get averageRating => _averageRating.value;
  List<Map<String, dynamic>> get weeklyRedemptions => _weeklyRedemptions;
  List<Map<String, dynamic>> get mostRedeemedOffers => _mostRedeemedOffers;
  List<OfferModel> get offersPerformance => _offersPerformance;
  List<Map<String, dynamic>> get recentFeedbacks => _recentFeedbacks;

  // Pagination getters
  List<OfferModel> get allOffers => _allOffers;
  int get currentPage => _currentPage.value;
  int get itemsPerPage => _itemsPerPage.value;
  bool get hasMoreItems => _hasMoreItems.value;

  @override
  void onInit() {
    super.onInit();
    _fetchAnalyticsData();
  }

  Future<void> _fetchAnalyticsData() async {
    try {
      _isLoading.value = true;
      _errorMessage.value = '';

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _errorMessage.value = 'User not authenticated';
        return;
      }

      // Fetch offers for the current business
      final offersSnapshot = await FirebaseFirestore.instance
          .collection('offers')
          .where('businessId', isEqualTo: user.uid)
          .get();

      debugPrint('📊 Found ${offersSnapshot.docs.length} offers in database');

      final List<OfferModel> offers = [];
      for (var doc in offersSnapshot.docs) {
        try {
          final data = doc.data();
          
          // Convert Firestore Timestamps to ISO strings if needed
          final processedData = Map<String, dynamic>.from(data);
          
          // Add document ID
          processedData['id'] = doc.id;
          
          // Convert createdAt if it's a Timestamp
          if (processedData['createdAt'] is Timestamp) {
            processedData['createdAt'] = (processedData['createdAt'] as Timestamp).toDate().toIso8601String();
          } else if (processedData['createdAt'] == null) {
            processedData['createdAt'] = DateTime.now().toIso8601String();
          }
          
          // Convert startDate if it's a Timestamp
          if (processedData['startDate'] is Timestamp) {
            processedData['startDate'] = (processedData['startDate'] as Timestamp).toDate().toIso8601String();
          }
          
          // Convert expiresAt if it's a Timestamp
          if (processedData['expiresAt'] is Timestamp) {
            processedData['expiresAt'] = (processedData['expiresAt'] as Timestamp).toDate().toIso8601String();
          }
          
          final offer = OfferModel.fromMap(processedData);
          offers.add(offer);
          debugPrint('✅ Loaded offer: ${offer.title} (ID: ${offer.id})');
        } catch (e, stackTrace) {
          debugPrint('❌ Error parsing offer ${doc.id}: $e');
          debugPrint('Stack trace: $stackTrace');
          debugPrint('Document data: ${doc.data()}');
        }
      }
      
      debugPrint('✅ Successfully parsed ${offers.length} offers');

      // Basic offer counts
      _totalOffers.value = offers.length;
      _activeOffers.value = offers.where((offer) => offer.status == 'active').length;

      debugPrint('📊 Total offers: ${_totalOffers.value}, Active: ${_activeOffers.value}');

      // Fetch redemptions/feedback from separate collections for analytics
      await _aggregateFromCollections(user.uid, offers);

      // Store all offers sorted by redemptions for pagination
      final sortedOffers = List<OfferModel>.from(offers)
        ..sort((a, b) => b.totalRedemptions.compareTo(a.totalRedemptions));
      _allOffers.value = sortedOffers;

      debugPrint('📊 Stored ${_allOffers.length} offers in _allOffers');

      // Initialize pagination
      _currentPage.value = 0;
      _hasMoreItems.value = sortedOffers.length > _itemsPerPage.value;
      _loadOffersPage();
      
      debugPrint('📊 After _loadOffersPage: ${_offersPerformance.length} offers in offersPerformance');

      _isLoading.value = false;
    } catch (e) {
      print('❌ Error fetching analytics data: $e');
      _errorMessage.value = 'Failed to load analytics data: $e';
      _isLoading.value = false;
    }
  }

  Future<void> _aggregateFromCollections(String businessId, List<OfferModel> offers) async {
    // Fetch redemptions and feedback (ratings)
    final redemptionsFuture = FirebaseFirestore.instance
        .collection('redemptions')
        .where('businessId', isEqualTo: businessId)
        .get();
    final feedbackFuture = FirebaseFirestore.instance
        .collection('R&F')
        .where('businessId', isEqualTo: businessId)
        .get();

    final results = await Future.wait([redemptionsFuture, feedbackFuture]);
    final QuerySnapshot redemptionsSnap = results[0];
    final QuerySnapshot feedbackSnap = results[1];

    // Totals
    _totalRedemptions.value = redemptionsSnap.docs.length;

    // Average rating
    double totalRating = 0.0;
    for (final d in feedbackSnap.docs) {
      final rating = (d['rating'] as num?)?.toDouble() ?? 0.0;
      totalRating += rating;
    }
    _averageRating.value = feedbackSnap.docs.isEmpty
        ? 0.0
        : totalRating / feedbackSnap.docs.length;

    // Weekly redemptions (last 7 days)
    final now = DateTime.now();
    final List<Map<String, dynamic>> weeklyData = [];
    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final nextDate = date.add(const Duration(days: 1));
      final count = redemptionsSnap.docs.where((doc) {
        final ts = doc['createdAt'] ?? doc['redeemedAt'];
        DateTime? dt;
        if (ts is Timestamp) dt = ts.toDate();
        if (ts is String) dt = DateTime.tryParse(ts);
        if (dt == null) return false;
        return !dt.isBefore(date) && dt.isBefore(nextDate);
      }).length.toDouble();
      weeklyData.add({'day': _getDayName(date.weekday), 'value': count});
    }
    _weeklyRedemptions.value = weeklyData;

    // Most redeemed offers (top 3 by redemptions)
    final Map<String, int> offerIdToCount = {};
    for (final doc in redemptionsSnap.docs) {
      final offerId = doc['offerId'] as String?;
      if (offerId == null) continue;
      offerIdToCount.update(offerId, (v) => v + 1, ifAbsent: () => 1);
    }
    final sortedEntries = offerIdToCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sortedEntries.take(3).toList();

    final List<Color> colors = [
      const Color(0xFF8A56AC),
      const Color(0xFFFFA8A8),
      const Color(0xFF20C997),
    ];
    final List<Map<String, dynamic>> pieData = [];
    for (int i = 0; i < top.length; i++) {
      final offerId = top[i].key;
      final count = top[i].value;
      final offerTitle = offers.firstWhereOrNull((o) => o.id == offerId)?.title ?? 'Offer';
      final totalTop = top.fold<int>(0, (s, e) => s + e.value);
      final percentage = totalTop > 0 ? (count / totalTop * 100).roundToDouble() : 0.0;
      pieData.add({'label': offerTitle, 'percentage': percentage, 'color': colors[i], 'redemptions': count});
    }
    _mostRedeemedOffers.value = pieData;

    // Recent feedback list (latest 10)
    final latestFeedbackSnap = await FirebaseFirestore.instance
        .collection('R&F')
        .where('businessId', isEqualTo: businessId)
        .orderBy('createdAt', descending: true)
        .limit(10)
        .get();

    final List<Map<String, dynamic>> items = [];
    for (final fb in latestFeedbackSnap.docs) {
      final data = fb.data();
      String? name;
      String? photoUrl;
      try {
        final userId = data['customerId'] as String?;
        if (userId != null && userId.isNotEmpty) {
          final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
          if (userDoc.exists) {
            final u = userDoc.data() as Map<String, dynamic>;
            name = (u['name'] as String?) ?? 'Customer';
            photoUrl = u['imageUrl'] as String?;
          }
        }
      } catch (_) {}
      items.add({
        'name': name ?? 'Customer',
        'photoUrl': photoUrl,
        'rating': (data['rating'] as num?)?.toDouble() ?? 0.0,
        'feedback': data['feedback'] as String? ?? '',
        'createdAt': data['createdAt'],
      });
    }
    _recentFeedbacks.value = items;
  }

  String _getDayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }

  Future<void> refreshData() async {
    await _fetchAnalyticsData();
  }

  /// Load offers for current page
  void _loadOffersPage() {
    if (_allOffers.isEmpty) {
      _offersPerformance.value = [];
      _hasMoreItems.value = false;
      return;
    }

    final startIndex = _currentPage.value * _itemsPerPage.value;
    final endIndex = (startIndex + _itemsPerPage.value).clamp(
      0,
      _allOffers.length,
    );

    if (startIndex >= _allOffers.length) {
      _offersPerformance.value = [];
      _hasMoreItems.value = false;
      return;
    }

    _offersPerformance.value = _allOffers.sublist(startIndex, endIndex);
    debugPrint('📊 Loaded ${_offersPerformance.length} offers for display');
  }

  /// Load more offers (next 10 items)
  void loadMoreOffers() {
    if (!_hasMoreItems.value) return;

    _currentPage.value++;
    final startIndex = _currentPage.value * _itemsPerPage.value;
    final endIndex = (startIndex + _itemsPerPage.value).clamp(
      0,
      _allOffers.length,
    );

    // Add more items to existing list
    final newItems = _allOffers.sublist(startIndex, endIndex);
    _offersPerformance.addAll(newItems);

    // Check if there are more items to load
    _hasMoreItems.value = endIndex < _allOffers.length;
  }

  /// Reset pagination to first page
  void resetPagination() {
    _currentPage.value = 0;
    _hasMoreItems.value = _allOffers.length > _itemsPerPage.value;
    _loadOffersPage();
  }

  String getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Active';
      case 'expired':
        return 'Expired';
      case 'pending':
        return 'Pending';
      case 'deleted':
        return 'Deleted';
      default:
        return status;
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const Color(0xFF20C997); // Green
      case 'expired':
        return const Color(0xFFFFB4A2); // Orange
      case 'pending':
        return const Color(0xFFFFC107); // Yellow
      case 'deleted':
        return const Color(0xFFFFB4A2); // Orange similar to expired
      default:
        return Colors.grey;
    }
  }

  Color getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const Color(0xFF0E8F73); // Dark green
      case 'expired':
        return const Color(0xFFB26455); // Dark orange
      case 'pending':
        return const Color(0xFFB8860B); // Dark yellow
      case 'deleted':
        return const Color(0xFFB26455); // Dark orange
      default:
        return Colors.grey.shade700;
    }
  }
}
