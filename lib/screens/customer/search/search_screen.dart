import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/controllers/customer_home_controller.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/services/business_analytics_service.dart';
import 'package:locals_only/screens/customer/offer_detail/offer_detail_screen.dart';
import 'package:locals_only/consts/colors.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  late CustomerHomeController _controller;

  List<OfferModel> _searchResults = [];
  List<OfferModel> _allOffers =
      []; // Store all offers within 20-mile radius of device location
  Map<String, double> _offerDistances =
      {}; // Store distances from device location for each offer
  Map<String, double> _verifiedLocationDistances =
      {}; // Store distances from verified location for availability check
  bool _isSearching = false;
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();

    // Try to get existing controller or create new one
    try {
      _controller = Get.find<CustomerHomeController>(tag: 'customer_home');
      print('🔍 Found existing controller');
    } catch (e) {
      print('⚠️ No existing controller found, creating new one');
      _controller = Get.put(
        CustomerHomeController(),
        tag: 'customer_home_search',
        permanent: false,
      );
    }

    print('🔍 SearchScreen initialized');
    print('📊 Controller offers count: ${_controller.offers.length}');
    print('📊 Controller loading state: ${_controller.isLoading.value}');

    // Use offers from controller if available, otherwise load them
    _initializeSearchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeSearchData() async {
    setState(() {
      _isSearching = true;
    });

    try {
      // Wait for controller to finish loading if it's still loading
      if (_controller.isLoading.value) {
        print('⏳ Waiting for controller to finish loading...');
        // Wait for loading to complete
        while (_controller.isLoading.value) {
          await Future.delayed(const Duration(milliseconds: 100));
        }
      }

      // Use offers from the controller (same ones shown on home screen)
      final controllerOffers = _controller.offers;
      final controllerDistances = _controller.offerDistances;
      final controllerVerifiedDistances = _controller.verifiedLocationDistances;

      print('🔍 Using ${controllerOffers.length} offers from controller');
      print('📊 Controller distances: ${controllerDistances.length}');
      print(
        '📊 Controller verified distances: ${controllerVerifiedDistances.length}',
      );

      setState(() {
        _allOffers = controllerOffers; // Use same offers as home screen
        _searchResults = controllerOffers; // Show all offers initially
        _offerDistances = Map<String, double>.from(controllerDistances);
        _verifiedLocationDistances = Map<String, double>.from(
          controllerVerifiedDistances,
        );
        _isSearching = false;
      });

      print(
        '✅ Initialized search with ${_allOffers.length} offers from home screen',
      );
    } catch (e) {
      print('❌ Error initializing search data: $e');
      setState(() {
        _isSearching = false;
      });
      Get.snackbar(
        'Error',
        'Failed to load offers. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      // Show all offers when search is cleared
      setState(() {
        _searchResults = _allOffers;
        _currentQuery = '';
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _currentQuery = query;
    });

    try {
      // Simulate server-side search (in real app, this would be an API call)
      await Future.delayed(const Duration(milliseconds: 300));

      // Filter offers based on search query from all offers
      final filteredOffers = _allOffers.where((offer) {
        final searchQuery = query.toLowerCase();
        return offer.title.toLowerCase().contains(searchQuery) ||
            offer.description.toLowerCase().contains(searchQuery) ||
            offer.location.toLowerCase().contains(searchQuery) ||
            offer.type.toLowerCase().contains(searchQuery);
      }).toList();

      setState(() {
        _searchResults = filteredOffers;
        _isSearching = false;
      });

      print(
        '🔍 Search completed: Found ${filteredOffers.length} results for "$query"',
      );
    } catch (e) {
      setState(() {
        _isSearching = false;
      });
      Get.snackbar(
        'Search Error',
        'Failed to search offers',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB100B1),
      body: Column(
        children: [
          // Header with search bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.arrow_back_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _performSearch,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search offers...',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    _performSearch('');
                                  },
                                  child: Icon(
                                    Icons.clear,
                                    color: Colors.grey[400],
                                    size: 20,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Search results
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: _buildSearchResults(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Appcolors.primary),
            ),
            SizedBox(height: 16),
            Text(
              'Searching...',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _currentQuery.isEmpty ? Icons.search : Icons.search_off,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _currentQuery.isEmpty
                  ? 'Search for offers'
                  : 'No results found for "$_currentQuery"',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _currentQuery.isEmpty
                  ? 'Find great deals near you'
                  : 'Try different keywords or check spelling',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
            if (_currentQuery.isEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  _initializeSearchData();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Appcolors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Results header
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                _currentQuery.isEmpty
                    ? 'All Offers (${_searchResults.length})'
                    : 'Results for "$_currentQuery" (${_searchResults.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Results list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _searchResults.length,
            itemBuilder: (context, index) {
              final offer = _searchResults[index];
              return _buildSearchResultCard(offer, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard(OfferModel offer, int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 200 + (index * 50)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 15 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: GestureDetector(
        onTap: () => _navigateToOfferDetail(offer),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Offer image
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: offer.imageUrl != null && offer.imageUrl!.isNotEmpty
                      ? Image.network(
                          offer.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[200],
                              child: _getBusinessTypeIcon(offer.type),
                            );
                          },
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: _getBusinessTypeIcon(offer.type),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              // Offer details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Appcolors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getDiscountText(offer),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 12,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 2),
                        Text(
                          _getDistanceString(offer),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _getTimingString(offer),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // View button
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _isOfferInRange(offer.id)
                      ? Appcolors.teal
                      : Colors.grey[400],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _isOfferInRange(offer.id) ? 'View' : 'Out of Range',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getBusinessTypeIcon(String businessType) {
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

    return Center(
      child: Text(
        icons[businessType] ?? '🏪',
        style: const TextStyle(fontSize: 28),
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

  String _getTimingString(OfferModel offer) {
    if (offer.expiresAt != null) {
      final now = DateTime.now();
      final endDate = offer.expiresAt!;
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

  String _getDistanceString(OfferModel offer) {
    // Show distance from verified location if available, otherwise from device location
    final distance =
        _verifiedLocationDistances[offer.id] ?? _offerDistances[offer.id];
    if (distance != null) {
      return BusinessAnalyticsService.getDistanceString(distance);
    }
    return 'Distance unavailable';
  }

  // Check if offer is within 20 miles radius of VERIFIED LOCATION (for availability)
  bool _isOfferInRange(String offerId) {
    final distance = _verifiedLocationDistances[offerId];
    // If no verified location distance, offer cannot be availed
    if (distance == null) {
      return false;
    }
    // Offer can be availed if within 20 miles of verified location
    return distance <= 20.0;
  }

  void _navigateToOfferDetail(OfferModel offer) {
    // Only navigate if offer is within 20 miles of verified location
    if (!_isOfferInRange(offer.id)) {
      return;
    }

    // Use verified location distance if available, otherwise device location distance
    final distance =
        _verifiedLocationDistances[offer.id] ?? _offerDistances[offer.id];

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            OfferDetailScreen(offer: offer, distance: distance),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0.0, 0.1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOut),
                  ),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }
}
