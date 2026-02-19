import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/state_manager.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/services/business_analytics_service.dart';
import 'package:locals_only/screens/customer/offer_detail/offer_detail_screen.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  // Dynamic user location
  LatLng _userCenter = const LatLng(
    37.7749,
    -122.4194,
  ); // Default San Francisco

  // Real offers from Firestore
  List<OfferModel> _offers = [];
  Map<String, double> _offerDistances = {}; // Distances from device location
  Map<String, double> _verifiedLocationDistances =
      {}; // Distances from verified location for availability
  bool _isLoading = true;
  Position? _userLocation; // Device location
  Position? _verifiedLocation; // Verified location from Firestore

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animationController.forward();
    _loadOffersAndLocation();
  }

  // Load user location and offers from Firestore
  Future<void> _loadOffersAndLocation() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Get current device location for fetching offers
      final deviceLocation =
          await BusinessAnalyticsService.getCurrentLocation();

      // Get verified location from Firestore for availability check
      final verifiedLocation = await _getStoredCustomerLocation();
      _verifiedLocation = verifiedLocation;

      if (deviceLocation != null) {
        _userLocation = deviceLocation;
        _userCenter = LatLng(deviceLocation.latitude, deviceLocation.longitude);

        print('✅ Using device location for fetching: $_userCenter');
        if (verifiedLocation != null) {
          print(
            '✅ Verified location available: ${verifiedLocation.latitude}, ${verifiedLocation.longitude}',
          );
        }

        // Fetch offers within 20 miles of CURRENT DEVICE LOCATION
        final result = await BusinessAnalyticsService.getOffersWithDistances(
          businessType: null, // Get all offers
          limit: 100,
          offset: 0,
          userLocation:
              deviceLocation, // Use current device location for fetching
          radiusFilter: 20.0, // 20-mile radius from device location
          discountFilter: 0.0,
          popularityFilter: 'all',
          sortBy: 'all',
        );

        final offers = result['offers'] as List<OfferModel>;
        final distances = result['distances'] as Map<String, double>;

        // Calculate distances from verified location for each offer (for availability check)
        final verifiedDistances = <String, double>{};
        if (verifiedLocation != null) {
          for (final offer in offers) {
            final distanceInMeters =
                BusinessAnalyticsService.calculateDistanceToOffer(
                  offer,
                  verifiedLocation,
                );
            // Convert meters to miles
            final distanceInMiles = distanceInMeters * 0.000621371;
            verifiedDistances[offer.id] = distanceInMiles;
          }
          print(
            '✅ Calculated distances from verified location for ${verifiedDistances.length} offers',
          );
        } else {
          print(
            '⚠️ No verified location found - all offers will show as out of range',
          );
        }

        setState(() {
          _offers = offers;
          _offerDistances = distances; // Distances from device location
          _verifiedLocationDistances =
              verifiedDistances; // Distances from verified location
          _isLoading = false;
        });

        print(
          '✅ Loaded ${offers.length} offers within 20 miles of device location',
        );

        // Create markers for offers
        _createMarkers();

        // Update map camera to device location
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_userCenter, 12),
        );
      } else {
        print('⚠️ No device location available');
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error loading offers: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Get stored customer location from Firestore
  Future<Position?> _getStoredCustomerLocation() async {
    try {
      final currentUser = FirebaseService.currentUser;

      if (currentUser == null) {
        print('⚠️ No authenticated user');
        return null;
      }

      final UserModel? userModel = await FirebaseService.getUserFromFirestore(
        currentUser.uid,
      );

      if (userModel != null &&
          userModel.accountType == 'customer' &&
          userModel.customerLatitude != null &&
          userModel.customerLongitude != null) {
        return Position(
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
      }

      return null;
    } catch (e) {
      print('❌ Error getting stored location: $e');
      return null;
    }
  }

  void _createMarkers() {
    setState(() {
      _markers.clear();

      // Add user location marker
      if (_userLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('user_location'),
            position: _userCenter,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: const InfoWindow(title: 'Your Location'),
          ),
        );
      }

      // Add offer markers
      for (int i = 0; i < _offers.length; i++) {
        final offer = _offers[i];
        _markers.add(
          Marker(
            markerId: MarkerId('offer_${offer.id}'),
            position: LatLng(offer.latitude, offer.longitude),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueViolet,
            ),
            infoWindow: InfoWindow(
              title: offer.title,
              snippet: _getDiscountText(offer),
            ),
            onTap: () {
              _showOfferBottomSheet(offer);
            },
          ),
        );
      }
    });
  }

  // Check if offer is within 20 miles radius of VERIFIED LOCATION (for availability)
  bool _isOfferInRange(String offerId) {
    final distance = _verifiedLocationDistances[offerId];
    // If no verified location distance, offer cannot be availed
    if (_verifiedLocation == null || distance == null) {
      return false;
    }
    // Offer can be availed if within 20 miles of verified location
    return distance <= 20.0;
  }

  void _showOfferBottomSheet(OfferModel offer) {
    // Use verified location distance if available, otherwise device location distance
    final distance =
        _verifiedLocationDistances[offer.id] ?? _offerDistances[offer.id];
    final isInRange = _isOfferInRange(offer.id);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                      child:
                          offer.imageUrl != null && offer.imageUrl!.isNotEmpty
                          ? Image.network(
                              offer.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Text(
                                    _getBusinessTypeIcon(offer.type),
                                    style: const TextStyle(fontSize: 32),
                                  ),
                                );
                              },
                            )
                          : Center(
                              child: Text(
                                _getBusinessTypeIcon(offer.type),
                                style: const TextStyle(fontSize: 32),
                              ),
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
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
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
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    distance != null
                        ? BusinessAnalyticsService.getDistanceString(distance)
                        : 'Distance unavailable',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    _getTimingString(offer),
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: isInRange
                      ? () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OfferDetailScreen(
                                offer: offer,
                                distance: distance,
                              ),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isInRange
                        ? Appcolors.teal
                        : Colors.grey[400],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    isInRange ? 'View Offer' : 'Out of Range',
                    style: const TextStyle(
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
    );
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

  @override
  void dispose() {
    _animationController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.primary,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              height: 60,
              child: Center(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(width: 20),
                    Text(
                      'Maps',
                      style: TextStyle(
                        fontSize: 20,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Map Container
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(20),
                    topLeft: Radius.circular(20),
                  ),
                ),
                child: _isLoading
                    ? Center(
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
                              'Loading offers...',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          SizedBox(height: 0),
                          Expanded(
                            flex: 2,
                            child: Stack(
                              children: [
                                // Google Map
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: GoogleMap(
                                    initialCameraPosition: CameraPosition(
                                      target: _userCenter,
                                      zoom: 12,
                                    ),
                                    markers: _markers,
                                    onMapCreated:
                                        (GoogleMapController controller) {
                                          _mapController = controller;
                                        },
                                    myLocationEnabled: false,
                                    myLocationButtonEnabled: false,
                                    zoomControlsEnabled: false,
                                    mapType: MapType.normal,
                                    padding: const EdgeInsets.only(bottom: 50),
                                  ),
                                ),

                                // Map Controls
                                Positioned(
                                  bottom: 16,
                                  right: 16,
                                  child: Column(
                                    children: [
                                      TweenAnimationBuilder<double>(
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        duration: const Duration(
                                          milliseconds: 600,
                                        ),
                                        curve: Curves.easeOut,
                                        builder: (context, value, child) {
                                          return Transform.scale(
                                            scale: value,
                                            child: child,
                                          );
                                        },
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.15,
                                                ),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              onTap: () {
                                                _mapController?.animateCamera(
                                                  CameraUpdate.newLatLng(
                                                    _userCenter,
                                                  ),
                                                );
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Icon(
                                                Icons.my_location,
                                                size: 20,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      TweenAnimationBuilder<double>(
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        duration: const Duration(
                                          milliseconds: 700,
                                        ),
                                        curve: Curves.easeOut,
                                        builder: (context, value, child) {
                                          return Transform.scale(
                                            scale: value,
                                            child: child,
                                          );
                                        },
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.15,
                                                ),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              onTap: () {
                                                // Toggle map type
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Icon(
                                                Icons.layers,
                                                size: 20,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Nearby Offers Section
                          Expanded(
                            flex: 2,
                            child: Container(
                              color: Appcolors.lightGray,
                              child: _offers.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.local_offer_outlined,
                                            size: 48,
                                            color: Colors.grey[400],
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'No offers nearby',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Check back later for new offers!',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey[500],
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            16,
                                            16,
                                            12,
                                          ),
                                          child: TweenAnimationBuilder<double>(
                                            tween: Tween(begin: 0.0, end: 1.0),
                                            duration: const Duration(
                                              milliseconds: 600,
                                            ),
                                            curve: Curves.easeOut,
                                            builder: (context, value, child) {
                                              return Opacity(
                                                opacity: value,
                                                child: Transform.translate(
                                                  offset: Offset(
                                                    0,
                                                    20 * (1 - value),
                                                  ),
                                                  child: child,
                                                ),
                                              );
                                            },
                                            child: Text(
                                              'Nearby Offers (${_offers.length})',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ListView.builder(
                                            scrollDirection: Axis.horizontal,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                            ),
                                            itemCount: _offers.length,
                                            itemBuilder: (context, index) {
                                              final offer = _offers[index];
                                              // Use verified location distance if available, otherwise device location distance
                                              final distance =
                                                  _verifiedLocationDistances[offer
                                                      .id] ??
                                                  _offerDistances[offer.id];
                                              final isInRange = _isOfferInRange(
                                                offer.id,
                                              );

                                              return TweenAnimationBuilder<
                                                double
                                              >(
                                                tween: Tween(
                                                  begin: 0.0,
                                                  end: 1.0,
                                                ),
                                                duration: Duration(
                                                  milliseconds:
                                                      700 + (index * 100),
                                                ),
                                                curve: Curves.easeOut,
                                                builder:
                                                    (context, value, child) {
                                                      return Transform.translate(
                                                        offset: Offset(
                                                          50 * (1 - value),
                                                          0,
                                                        ),
                                                        child: Opacity(
                                                          opacity: value,
                                                          child: child,
                                                        ),
                                                      );
                                                    },
                                                child: OfferMapCard(
                                                  offer: offer,
                                                  distance: distance,
                                                  isInRange: isInRange,
                                                  onTap: () {
                                                    // Move camera to marker
                                                    _mapController?.animateCamera(
                                                      CameraUpdate.newLatLngZoom(
                                                        LatLng(
                                                          offer.latitude,
                                                          offer.longitude,
                                                        ),
                                                        15,
                                                      ),
                                                    );
                                                    _showOfferBottomSheet(
                                                      offer,
                                                    );
                                                  },
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          SizedBox(height: 70),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OfferMapCard extends StatelessWidget {
  final OfferModel offer;
  final double? distance;
  final bool isInRange;
  final VoidCallback onTap;

  const OfferMapCard({
    Key? key,
    required this.offer,
    this.distance,
    required this.isInRange,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12, bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Image Container
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: offer.imageUrl != null && offer.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: Image.network(
                        offer.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Transform.rotate(
                              angle: -0.3,
                              child: Text(
                                _getBusinessTypeIcon(offer.type),
                                style: const TextStyle(fontSize: 60),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : Center(
                      child: Transform.rotate(
                        angle: -0.3,
                        child: Text(
                          _getBusinessTypeIcon(offer.type),
                          style: const TextStyle(fontSize: 60),
                        ),
                      ),
                    ),
            ),
          ),

          // Content
          Flexible(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          offer.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB100B1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getDiscountText(offer),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 10,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                distance != null
                                    ? BusinessAnalyticsService.getDistanceString(
                                        distance!,
                                      )
                                    : 'Distance unavailable',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 10,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                _getTimingString(offer),
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: isInRange
                        ? () {
                            Get.to(
                              () => OfferDetailScreen(
                                offer: offer,
                                distance: distance,
                              ),
                            );
                          }
                        : null,
                    child: Container(
                      width: double.infinity,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isInRange ? Appcolors.teal : Colors.grey[400],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          isInRange ? 'View Offer' : 'Out of Range',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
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
}
