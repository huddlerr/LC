import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/services/business_analytics_service.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:locals_only/services/personalization_service.dart';

class CustomerHomeController extends GetxController {
  // Observable variables
  final RxString selectedCategory = 'All'.obs;
  final RxList<String> categories = <String>['All'].obs;
  final RxList<OfferModel> offers = <OfferModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isTabLoading = false.obs;
  final RxString currentLocationName = 'Loading...'.obs;
  final RxMap<String, double> offerDistances = <String, double>{}.obs;

  // Pagination variables
  static const int _initialLimit = 50;
  static const int _paginationLimit = 50;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMoreOffers = true.obs;
  int _currentOffset = 0;

  // Filter variables - Initialize with no filters applied
  final RxDouble radiusFilter =
      double.infinity.obs; // No radius filter by default (shows all offers)
  final RxDouble discountFilter = 0.0.obs; // Default 0% minimum (no filter)
  final RxString popularityFilter =
      'all'.obs; // 'all', 'most_redeemed', 'top_rated', 'trending'
  final RxString sortBy = 'all'.obs; // 'all', 'newest'

  // Cache for performance optimization
  Position? _cachedUserLocation; // Current device location (for fetching offers)
  Position? _verifiedLocation; // Verified location from Firestore (for availability check)
  String? _cachedLocationName;
  DateTime? _lastLocationUpdate;
  static const Duration _locationCacheTimeout = Duration(minutes: 5);
  final RxMap<String, double> verifiedLocationDistances = <String, double>{}.obs; // Distances from verified location

  // Personalization state
  Map<String, double> _interestWeights = {};
  List<String> _prioritizedTypes = [];
  static const double _personalizationSignalThreshold = 5.0;
  final RxList<String> smartRecommendationIds = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  // Load initial data
  Future<void> loadData() async {
    try {
      isLoading.value = true;

      // Get both current device location and verified location
      await _getCachedOrFreshLocation();
      await _getVerifiedLocation();

      // Load dynamic categories based on offer counts
      final topCategories = await BusinessAnalyticsService.getTopBusinessTypes(
        limit: 6,
      );
      categories.value = ['All', ...topCategories];

      await _loadPersonalizationProfile();

      // Load offers for the selected category
      await loadOffers();
      final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
      final userType = UserType.customer;

      // Initialize notification service
      await FirebaseNotificationService.instance.initialize(
        userId: userId,
        userType: userType,
      );

      // Listen to notification stream for in-app handling
      FirebaseNotificationService.instance.notificationStream.listen((data) {
        debugPrint('📩 New notification received in app: $data');
        // Show in-app notification banner or update UI
        _showInAppNotification(data);
      });
    } catch (e) {
      print('Error loading data: $e');
      isLoading.value = false;
    }
  }

  void _showInAppNotification(Map<String, dynamic> data) {
    Get.snackbar(
      data['title'] ?? 'Notification',
      data['body'] ?? '',
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.purple[700],
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.notifications, color: Colors.white),
      shouldIconPulse: true,
      onTap: (_) {
        // Navigate to notification details
        final route = data['route'] as String?;
        if (route != null) {
          Get.toNamed(route, arguments: data);
        } else {
          Get.toNamed('/customer/notifications');
        }
      },
    );
  }

  // Load offers for selected category
  Future<void> loadOffers({bool isLoadingMore = false}) async {
    try {
      // Ensure we have both current device location and verified location
      if (_cachedUserLocation == null) {
        await _getCachedOrFreshLocation();
      }
      if (_verifiedLocation == null) {
        await _getVerifiedLocation();
      }

      // Reset pagination when loading initial data or switching categories
      if (!isLoadingMore) {
        _currentOffset = 0;
        hasMoreOffers.value = true;
      }

      // Fetch offers within 20 miles of CURRENT DEVICE LOCATION
      // Always use 20 miles radius for fetching offers (not filter)
      final fetchRadius = radiusFilter.value >= 20.0 ? 20.0 : radiusFilter.value;

      // Use optimized method that returns both offers and distances
      final result = await BusinessAnalyticsService.getOffersWithDistances(
        businessType: selectedCategory.value == 'All'
            ? null
            : selectedCategory.value,
        limit: isLoadingMore ? _paginationLimit : _initialLimit,
        offset: _currentOffset,
        userLocation: _cachedUserLocation, // Use current device location for fetching
        radiusFilter: fetchRadius == double.infinity ? 20.0 : fetchRadius, // Always fetch within 20 miles
        discountFilter: discountFilter.value,
        popularityFilter: popularityFilter.value,
        sortBy: sortBy.value,
      );

      final newOffers = result['offers'] as List<OfferModel>;
      final newDistances = result['distances'] as Map<String, double>;

      // Calculate distances from verified location for each offer
      final newVerifiedDistances = <String, double>{};
      if (_verifiedLocation != null) {
        for (final offer in newOffers) {
          final distanceInMeters = BusinessAnalyticsService.calculateDistanceToOffer(
            offer,
            _verifiedLocation!,
          );
          // Convert meters to miles
          final distanceInMiles = distanceInMeters * 0.000621371;
          newVerifiedDistances[offer.id] = distanceInMiles;
        }
      }

      if (isLoadingMore) {
        // Append to existing offers
        final combined = [...offers, ...newOffers];
        offers.assignAll(_applyPersonalization(combined));
        offerDistances.addAll(newDistances);
        verifiedLocationDistances.addAll(newVerifiedDistances);
      } else {
        // Replace existing offers
        offers.assignAll(_applyPersonalization(newOffers));
        offerDistances.value = newDistances;
        verifiedLocationDistances.value = newVerifiedDistances;
      }

      // Update pagination state
      _currentOffset += newOffers.length;
      hasMoreOffers.value =
          newOffers.length >=
          (isLoadingMore ? _paginationLimit : _initialLimit);

      isLoading.value = false;
      isTabLoading.value = false;
      this.isLoadingMore.value = false;
    } catch (e) {
      print('Error loading offers: $e');
      isLoading.value = false;
      isTabLoading.value = false;
      this.isLoadingMore.value = false;
    }
  }

  // Switch category
  Future<void> switchCategory(String category) async {
    print('🔄 Switching category to: $category');
    print('📊 Current category before: ${selectedCategory.value}');

    selectedCategory.value = category;
    isTabLoading.value = true;

    print('📊 Current category after: ${selectedCategory.value}');
    print('⏳ Loading offers for category: $category');

    await loadOffers();

    print('✅ Finished loading offers for category: $category');
    print('📦 Total offers loaded: ${offers.length}');
  }

  // Load more offers (pagination)
  Future<void> loadMoreOffers() async {
    if (isLoadingMore.value || !hasMoreOffers.value) {
      return;
    }

    try {
      isLoadingMore.value = true;
      await loadOffers(isLoadingMore: true);
      print('✅ Loaded more offers. Total: ${offers.length}');
    } catch (e) {
      print('Error loading more offers: $e');
      isLoadingMore.value = false;
    }
  }

  // Apply filters
  Future<void> applyFilters({
    double? radius,
    double? discount,
    String? popularity,
    String? sort,
  }) async {
    try {
      // Update filter values
      if (radius != null) radiusFilter.value = radius;
      if (discount != null) discountFilter.value = discount;
      if (popularity != null) popularityFilter.value = popularity;
      if (sort != null) sortBy.value = sort;

      // Reset pagination
      _currentOffset = 0;
      hasMoreOffers.value = true;

      // Reload offers with filters
      await loadOffers();
      final radiusText = radiusFilter.value >= 20.0
          ? 'No Limit'
          : '${radiusFilter.value.toInt()}mi';
      print(
        '✅ Applied filters - Radius: $radiusText, Discount: ${discountFilter.value.toInt()}%, Popularity: ${popularityFilter.value}',
      );
    } catch (e) {
      print('Error applying filters: $e');
    }
  }

  // Reset filters to default (no filters)
  Future<void> resetFilters() async {
    try {
      radiusFilter.value =
          double.infinity; // No radius filter (shows all offers)
      discountFilter.value = 0.0; // No discount filter
      popularityFilter.value = 'all'; // Show all
      sortBy.value = 'all'; // Default sorting

      // Reset pagination
      _currentOffset = 0;
      hasMoreOffers.value = true;

      // Reload offers without filters
      await loadOffers();
      print('✅ Reset filters to default');
    } catch (e) {
      print('Error resetting filters: $e');
    }
  }

  // Check if offer is within 20 miles radius of VERIFIED LOCATION (for availability)
  bool isOfferInRange(String offerId) {
    final distance = verifiedLocationDistances[offerId];
    // If no verified location, offer cannot be availed
    if (_verifiedLocation == null) {
      return false;
    }
    // Offer can be availed if within 20 miles of verified location
    return distance != null && distance <= 20.0;
  }

  // Refresh data
  Future<void> refreshData() async {
    await loadData();
  }

  // Get filtered offers
  List<OfferModel> get filteredOffers => offers;

  bool get hasSmartFeed => smartRecommendationIds.isNotEmpty;

  List<OfferModel> get smartFeedOffers {
    if (smartRecommendationIds.isEmpty) return const <OfferModel>[];
    final idSet = smartRecommendationIds.toSet();
    return offers.where((offer) => idSet.contains(offer.id)).toList();
  }

  // Get recommended offers
  List<OfferModel> get recommendedOffers => offers.take(3).toList();

  // Get current device location (for fetching offers)
  Future<void> _getCachedOrFreshLocation() async {
    final now = DateTime.now();

    // Check if we have valid cached location
    if (_cachedUserLocation != null &&
        _lastLocationUpdate != null &&
        now.difference(_lastLocationUpdate!) < _locationCacheTimeout) {
      return;
    }

    try {
      // Always use current device location for fetching offers
      final deviceLocation = await BusinessAnalyticsService.getCurrentLocation();
      if (deviceLocation != null) {
        _cachedUserLocation = deviceLocation;
        _lastLocationUpdate = now;

        // Get location name if not cached
        if (_cachedLocationName == null) {
          _cachedLocationName =
              await BusinessAnalyticsService.getCurrentLocationName();
          currentLocationName.value = _cachedLocationName ?? 'Current Location';
        }

        print('✅ Using current device location for fetching offers');
        print('📍 Device Location: ${deviceLocation.latitude}, ${deviceLocation.longitude}');
      }
    } catch (e) {
      print('Error getting device location: $e');
    }
  }

  // Get verified location from Firestore (for availability check)
  Future<void> _getVerifiedLocation() async {
    try {
      // Get current authenticated user
      final currentUser = FirebaseService.currentUser;

      if (currentUser != null) {
        // Get user data from Firestore
        final UserModel? userModel = await FirebaseService.getUserFromFirestore(
          currentUser.uid,
        );

        if (userModel != null &&
            userModel.accountType == 'customer' &&
            userModel.customerLatitude != null &&
            userModel.customerLongitude != null) {
          // Create Position from stored verified coordinates
          _verifiedLocation = Position(
            latitude: userModel.customerLatitude!,
            longitude: userModel.customerLongitude!,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            heading: 0,
            speed: 0,
            speedAccuracy: 0,
            altitudeAccuracy: 0,
            headingAccuracy: 0,
          );

          // Update location name for display from verified location
          final locationName = _extractCityAndCountry(
            userModel.customerLocation ?? 'Current Location',
          );
          _cachedLocationName = locationName;
          currentLocationName.value = locationName;

          print('✅ Using verified location from Firestore for availability');
          print('📍 Verified Location: ${userModel.customerLatitude}, ${userModel.customerLongitude}');
          print('📍 Display: $locationName');
        } else {
          print('⚠️ No verified location in Firestore - offers will show as out of range');
        }
      }
    } catch (e) {
      print('Error getting verified location: $e');
    }
  }

  // Extract city and country from full location string
  String _extractCityAndCountry(String fullLocation) {
    if (fullLocation.isEmpty || fullLocation == 'Current Location') {
      return 'Current Location';
    }

    // Split by comma to get parts
    final parts = fullLocation.split(',');

    if (parts.length == 1) {
      return fullLocation;
    }

    if (parts.length == 2) {
      // Already simple format, return as is
      return fullLocation;
    }

    // Get last two parts (typically city/state, country)
    if (parts.length >= 2) {
      return parts.sublist(parts.length - 2).join(', ').trim();
    }

    return fullLocation;
  }

  Future<void> _loadPersonalizationProfile() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        _interestWeights = {};
        _prioritizedTypes = [];
        return;
      }

      final profile = await PersonalizationService.getUserInterestProfile(
        userId,
      );
      _interestWeights = profile;
      _prioritizedTypes = PersonalizationService.getTopCategories(
        profile,
        limit: 3,
        minShare: 0.2,
      );
    } catch (e) {
      print('Error loading personalization profile: $e');
    }
  }

  bool get _hasPersonalizationSignals {
    if (_prioritizedTypes.isEmpty) return false;
    final total =
        _interestWeights.values.fold<double>(0, (sum, value) => sum + value);
    return total >= _personalizationSignalThreshold;
  }

  List<OfferModel> _applyPersonalization(List<OfferModel> source) {
    if (!_hasPersonalizationSignals || source.isEmpty) {
      smartRecommendationIds.clear();
      return source;
    }

    final prioritizedSet = _prioritizedTypes.toSet();
    final prioritized = <OfferModel>[];
    final remainder = <OfferModel>[];

    for (final offer in source) {
      if (prioritizedSet.contains(offer.type)) {
        prioritized.add(offer);
      } else {
        remainder.add(offer);
      }
    }

    smartRecommendationIds
      ..clear()
      ..addAll(prioritized.map((offer) => offer.id));

    return [...prioritized, ...remainder];
  }

  void _applyPersonalizationToCurrentFeed() {
    if (offers.isEmpty) return;
    final reordered = _applyPersonalization(List<OfferModel>.from(offers));
    offers.assignAll(reordered);
  }

  Future<void> refreshPersonalizationProfile() async {
    await _loadPersonalizationProfile();
    _applyPersonalizationToCurrentFeed();
  }

  void registerLocalPersonalizationSignal(
    String businessType,
    OfferInteractionType interaction,
  ) {
    if (businessType.isEmpty) return;
    final increment = PersonalizationService.weightForInteraction(interaction);
    final typeKey = businessType.trim();
    _interestWeights[typeKey] = (_interestWeights[typeKey] ?? 0) + increment;
    _prioritizedTypes = PersonalizationService.getTopCategories(
      _interestWeights,
      limit: 3,
      minShare: 0.2,
    );
    _applyPersonalizationToCurrentFeed();
  }
}
