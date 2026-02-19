import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:locals_only/services/business_analytics_service.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/controllers/customer_home_controller.dart';
import 'package:locals_only/screens/customer/search/search_screen.dart';
import 'package:locals_only/screens/customer/offer_detail/offer_detail_screen.dart';
import 'package:locals_only/screens/customer/home/home_screen_filter_dialog.dart';
import 'package:locals_only/consts/colors.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Initialize controller only once
    final controller = Get.put(
      CustomerHomeController(),
      tag: 'customer_home',
      permanent: false,
    );

    return _HomeScreenContent(controller: controller);
  }
}

class _HomeScreenContent extends StatefulWidget {
  final CustomerHomeController controller;

  const _HomeScreenContent({Key? key, required this.controller})
    : super(key: key);

  @override
  State<_HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<_HomeScreenContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isSearchLoading = false;

  // Get controller instance from widget
  CustomerHomeController get controller => widget.controller;

  final List<Service> services = [
    Service(
      name: 'Pizza Palace',
      discount: '20% off',
      distance: '1.5 miles away',
      location: 'Local',
      timing: 'ends in 2d',
      image: 'pizza',
      category: 'Restaurants',
    ),
    Service(
      name: 'Coffee Spot',
      discount: '10% off',
      distance: '2.3 miles away',
      location: 'Local, midway',
      timing: 'ends in 3h',
      image: 'coffee',
      category: 'Restaurants',
    ),
    Service(
      name: 'Burger Joint',
      discount: '15% off',
      distance: '1.02 miles away',
      location: 'Local, midway',
      timing: 'ends in 1d',
      image: 'burger',
      category: 'Restaurants',
    ),
    Service(
      name: 'T-Shirt',
      discount: 'Buy 2 Get 1 Free',
      distance: '3.5 miles away',
      location: 'Local',
      timing: 'Available today',
      image: 'tshirt',
      category: 'Retail',
    ),
    Service(
      name: 'Shoes',
      discount: '15% OFF All Footwear',
      distance: '2.3 miles away',
      location: 'Work, Shoppers',
      timing: 'ends in 3d',
      image: 'shoes',
      category: 'Retail',
    ),
    Service(
      name: 'Watch',
      discount: '35% off',
      distance: '1.01 miles away',
      location: 'Local, midway',
      timing: 'ends in 1d',
      image: 'watch',
      category: 'Retail',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.primary,
      body: RefreshIndicator(
        onRefresh: () async {
          await controller.refreshData();
        },
        color: const Color(0xFFB100B1),
        backgroundColor: Colors.white,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 140,
              floating: false,
              pinned: true,
              backgroundColor: Appcolors.primary,
              systemOverlayStyle: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
              ),
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  final top = constraints.biggest.height;
                  final isCollapsed = top <= kToolbarHeight + 50;
                  return FlexibleSpaceBar(
                    titlePadding: EdgeInsets.zero,
                    title: AnimatedOpacity(
                      opacity: isCollapsed ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        padding: const EdgeInsets.only(left: 16, bottom: 16),
                        alignment: Alignment.bottomLeft,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Obx(
                              () => Expanded(
                                child: Text(
                                  controller.currentLocationName.value,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    background: Container(
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Obx(
                                    () => Expanded(
                                      child: Text(
                                        controller.currentLocationName.value,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () async {
                                        if (_isSearchLoading) return;

                                        setState(() {
                                          _isSearchLoading = true;
                                        });

                                        try {
                                          await Get.to(
                                            () => const SearchScreen(),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(() {
                                              _isSearchLoading = false;
                                            });
                                          }
                                        }
                                      },
                                      child: Container(
                                        height: 45,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey[300]!,
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const SizedBox(width: 12),
                                            _isSearchLoading
                                                ? SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(Colors.grey[400]!),
                                                    ),
                                                  )
                                                : Icon(
                                                    Icons.search,
                                                    color: Colors.grey[400],
                                                    size: 20,
                                                  ),
                                            const SizedBox(width: 12),
                                            Text(
                                              _isSearchLoading
                                                  ? 'Loading...'
                                                  : 'Search offer...',
                                              style: TextStyle(
                                                color: Colors.grey[400],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () {
                                      _showFilterDialog(context);
                                    },
                                    child: Container(
                                      height: 45,
                                      width: 45,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.tune,
                                        color: Appcolors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(20),
                    topLeft: Radius.circular(20),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Obx(() {
                        // Access selectedCategory.value to trigger rebuild
                        final selected = controller.selectedCategory.value;
                        return ListView.builder(
                          key: ValueKey(
                            selected,
                          ), // Force rebuild when category changes
                          scrollDirection: Axis.horizontal,
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: controller.categories.length,
                          itemBuilder: (context, index) {
                            final category = controller.categories[index];
                            final isSelected = category == selected;
                            return GestureDetector(
                              onTap: () async {
                                await controller.switchCategory(category);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: isSelected
                                          ? Appcolors.teal
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Appcolors.teal
                                          : Colors.grey[600],
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                    const Divider(height: 1),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Container(
                color: Colors.white,
                child: Obx(
                  () => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child:
                        controller.isLoading.value ||
                            controller.isTabLoading.value
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Appcolors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    controller.isLoading.value
                                        ? 'Loading offers...'
                                        : 'Switching category...',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : controller.filteredOffers.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.local_offer_outlined,
                                    size: 64,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    'No offers available',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Check back later for new offers!',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Column(
                                key: ValueKey(
                                  controller.selectedCategory.value,
                                ),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ..._buildSmartFeedSection(),
                                  const SizedBox(height: 16),
                                  // Load More Button
                                  Obx(() {
                                    if (!controller.hasMoreOffers.value) {
                                      return const SizedBox.shrink();
                                    }
                                    return Center(
                                      child: Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: controller.isLoadingMore.value
                                            ? const Padding(
                                                padding: EdgeInsets.all(16.0),
                                                child: CircularProgressIndicator(
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Color(0xFFB100B1)),
                                                ),
                                              )
                                            : ElevatedButton(
                                                onPressed: () {
                                                  controller.loadMoreOffers();
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(
                                                    0xFF14B8A6,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 32,
                                                        vertical: 12,
                                                      ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Load More Offers',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    );
                                  }),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSmartFeedSection() {
    final hasSmartFeed = controller.hasSmartFeed;
    final Set<String> smartIds = controller.smartRecommendationIds.toSet();
    final List<OfferModel> smartOffers = hasSmartFeed
        ? controller.smartFeedOffers
        : const <OfferModel>[];
    final List<OfferModel> regularOffers = hasSmartFeed
        ? controller.filteredOffers
              .where((offer) => !smartIds.contains(offer.id))
              .toList()
        : controller.filteredOffers;

    final widgets = <Widget>[];

    if (hasSmartFeed && smartOffers.isNotEmpty) {
      widgets.add(_buildSmartFeedHeader());
      widgets.addAll(
        smartOffers.map(
          (offer) =>
              _buildAnimatedOfferCard(offer, isSmartRecommendation: true),
        ),
      );

      if (regularOffers.isNotEmpty) {
        widgets.add(const SizedBox(height: 16));
        widgets.add(_buildSectionHeader('All offers near you'));
      }
    }

    widgets.addAll(
      regularOffers.map((offer) => _buildAnimatedOfferCard(offer)),
    );

    if (widgets.isEmpty) {
      widgets.add(const SizedBox.shrink());
    }

    return widgets;
  }

  Widget _buildAnimatedOfferCard(
    OfferModel offer, {
    bool isSmartRecommendation = false,
  }) {
    final index = controller.filteredOffers.indexOf(offer);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 200 + (index * 30)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 15 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: OfferCard(
        offer: offer,
        distance:
            controller.verifiedLocationDistances[offer.id] ??
            controller.offerDistances[offer.id],
        isInRange: controller.isOfferInRange(offer.id),
        isSmartRecommendation: isSmartRecommendation,
        onTap: () {
          if (controller.isOfferInRange(offer.id)) {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    OfferDetailScreen(
                      offer: offer,
                      distance:
                          controller.verifiedLocationDistances[offer.id] ??
                          controller.offerDistances[offer.id],
                    ),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position:
                              Tween<Offset>(
                                begin: const Offset(0.0, 0.1),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOut,
                                ),
                              ),
                          child: child,
                        ),
                      );
                    },
                transitionDuration: const Duration(milliseconds: 250),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildSmartFeedHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8, top: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Appcolors.teal.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.auto_awesome, color: Appcolors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart picks for you',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Appcolors.darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Based on what you viewed and redeemed recently',
                  style: TextStyle(fontSize: 12, color: Appcolors.grayText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Appcolors.grayText,
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    // Initialize with current filter values
    // Clamp radiusValue to be within Slider's range (1.0 to 20.0)
    // If value is >= 20.0 or Infinity, set to 20.0 for display
    final initialRadius = controller.radiusFilter.value;
    final initialRadiusValue =
        (initialRadius >= 20.0 || initialRadius.isInfinite)
        ? 20.0
        : initialRadius.clamp(1.0, 20.0);
    final initialDiscountValue = controller.discountFilter.value;
    final initialPopularityValue = controller.popularityFilter.value;
    final initialSortValue = controller.sortBy.value;

    // Debug print to check filter values
    final radiusText = initialRadius >= 20.0 || initialRadius.isInfinite
        ? 'No Limit'
        : '${initialRadiusValue.toInt()}mi';
    print(
      '🔍 Filter Dialog - Radius: $radiusText, Discount: ${initialDiscountValue.toInt()}%, Popularity: $initialPopularityValue, Sort: $initialSortValue',
    );

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Filter',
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
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: FilterDialogContent(
                initialRadius: initialRadiusValue,
                initialDiscount: initialDiscountValue,
                initialPopularity: initialPopularityValue,
                initialSort: initialSortValue,
                controller: controller,
              ),
            ),
          ),
        );
      },
    );
  }
}

class OfferCard extends StatelessWidget {
  final OfferModel offer;
  final double? distance;
  final bool isInRange;
  final VoidCallback onTap;
  final bool isSmartRecommendation;

  const OfferCard({
    Key? key,
    required this.offer,
    this.distance,
    required this.isInRange,
    required this.onTap,
    this.isSmartRecommendation = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
        padding: const EdgeInsets.all(12),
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  if (isSmartRecommendation) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: Appcolors.teal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Smart pick',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Appcolors.darkText,
                          ),
                        ),
                      ],
                    ),
                  ] else
                    const SizedBox(height: 4),
                  Row(
                    children: [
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
                      const SizedBox(width: 8),

                      Text(
                        _formatPrice(offer.actualPrice),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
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
                        _getDistanceString(),
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.access_time,
                        size: 12,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 2),
                      Text(
                        _getTimingString(),
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isInRange ? Appcolors.teal : Colors.grey[400],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isInRange ? 'View Offer' : 'Out of Range',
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

  String _getDistanceString() {
    if (distance != null) {
      return BusinessAnalyticsService.getDistanceString(distance!);
    }
    return 'Distance unavailable';
  }

  String _getTimingString() {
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

  String _formatPrice(double value) {
    return '\$${value.toStringAsFixed(2)}';
  }
}

class Service {
  final String name;
  final String discount;
  final String distance;
  final String location;
  final String timing;
  final String image;
  final String category;

  Service({
    required this.name,
    required this.discount,
    required this.distance,
    required this.location,
    required this.timing,
    required this.image,
    required this.category,
  });
}
