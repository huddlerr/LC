import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:locals_only/models/offer_model.dart';
import 'package:geocoding/geocoding.dart';
import 'package:locals_only/services/location_service.dart';

class BusinessAnalyticsService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get business account types with offer counts
  static Future<Map<String, int>> getBusinessTypeOfferCounts() async {
    try {
      // First, get all active offers
      final offersSnapshot = await _firestore
          .collection('offers')
          .where('status', isEqualTo: 'active')
          .get();

      Map<String, int> typeCounts = {};

      // For each offer, use the stored business type
      for (var offerDoc in offersSnapshot.docs) {
        try {
          final offer = OfferModel.fromMap(offerDoc.data());
          final businessType =
              offer.type; // This now contains the business type

          // Count the exact business type (no mapping)
          typeCounts[businessType] = (typeCounts[businessType] ?? 0) + 1;
        } catch (e) {
          print('Error parsing offer: $e');
        }
      }

      return typeCounts;
    } catch (e) {
      print('Error getting business type counts: $e');
      return {};
    }
  }

  // Get offers sorted by distance from user location
  static Future<List<OfferModel>> getOffersByDistance({
    String? businessType,
    int limit = 50,
    Position? userLocation,
  }) async {
    try {
      // Use provided location or get current location
      Position location;
      if (userLocation != null) {
        location = userLocation;
      } else {
        final currentLocation = await getCurrentLocation();
        if (currentLocation == null) {
          print('Could not get user location');
          return [];
        }
        location = currentLocation;
      }

      // Get all active offers first
      final offersSnapshot = await _firestore
          .collection('offers')
          .where('status', isEqualTo: 'active')
          .get();

      List<OfferModel> offers = [];

      // Filter offers by business account type if specified
      for (var doc in offersSnapshot.docs) {
        try {
          final offer = OfferModel.fromMap(doc.data());

          // Offer loaded: ${offer.title} - ${offer.discountPercentage}% discount

          // If no business type filter, add all offers
          if (businessType == null || businessType == 'All') {
            offers.add(offer);
          } else {
            // Use the stored business type from the offer directly
            final offerBusinessType = offer.type;

            // Only add offers from businesses of the specified business type
            if (offerBusinessType == businessType) {
              offers.add(offer);
            }
          }
        } catch (e) {
          print('Error parsing offer: $e');
        }
      }

      // Sort by distance first (nearest first), then by creation date
      offers.sort((a, b) {
        // First sort by distance (nearest first)
        final distanceA = _calculateDistance(
          location.latitude,
          location.longitude,
          a.latitude,
          a.longitude,
        );
        final distanceB = _calculateDistance(
          location.latitude,
          location.longitude,
          b.latitude,
          b.longitude,
        );

        final distanceComparison = distanceA.compareTo(distanceB);
        if (distanceComparison != 0) {
          return distanceComparison;
        }

        // If distances are equal, sort by creation date (newest first)
        return b.createdAt.compareTo(a.createdAt);
      });

      // Apply limit
      return offers.take(limit).toList();
    } catch (e) {
      print('Error getting offers by distance: $e');
      return [];
    }
  }

  // Get current user location (optimized)
  static Future<Position?> getCurrentLocation() async {
    try {
      // Try fast location first (cached or last known)
      final fastLocation = await LocationService.getFastLocation();
      if (fastLocation != null) {
        print(
          'Using fast location: ${fastLocation.latitude}, ${fastLocation.longitude}',
        );
        return fastLocation;
      }

      // Fallback to full location service
      return await LocationService.getCurrentPosition();
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  // Calculate distance between two points
  static double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  // Get top business account types by offer count
  static Future<List<String>> getTopBusinessTypes({int limit = 6}) async {
    try {
      final typeCounts = await getBusinessTypeOfferCounts();

      // Sort by count (descending)
      final sortedTypes = typeCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // Return top business account types
      return sortedTypes.take(limit).map((entry) => entry.key).toList();
    } catch (e) {
      print('Error getting top business types: $e');
      return [
        'All',
        'Restaurant',
        'Café',
        'Coffee Shop',
        'Bakery',
        'Fast Food',
      ];
    }
  }

  // Get formatted distance string (expects miles)
  static String getDistanceString(double distanceInMiles) {
    if (distanceInMiles < 1) {
      // Convert to meters for display
      final meters = distanceInMiles * 1609.34;
      return '${meters.toStringAsFixed(0)}m away';
    } else {
      return '${distanceInMiles.toStringAsFixed(1)} miles away';
    }
  }

  // Get user's current location name
  static Future<String> getCurrentLocationName() async {
    try {
      final position = await getCurrentLocation();
      if (position == null) {
        return 'Location unavailable';
      }

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final city =
            placemark.locality ?? placemark.administrativeArea ?? 'Unknown';
        final state = placemark.administrativeArea ?? '';
        return state.isNotEmpty ? '$city, $state' : city;
      }

      return 'Unknown Location';
    } catch (e) {
      print('Error getting location name: $e');
      return 'Location unavailable';
    }
  }

  // Calculate distance between user and offer
  static double calculateDistanceToOffer(
    OfferModel offer,
    Position userLocation,
  ) {
    return _calculateDistance(
      userLocation.latitude,
      userLocation.longitude,
      offer.latitude,
      offer.longitude,
    );
  }

  // Get offers with pre-calculated distances for better performance
  static Future<Map<String, dynamic>> getOffersWithDistances({
    String? businessType,
    int limit = 50,
    int offset = 0,
    Position? userLocation,
    double? radiusFilter,
    double? discountFilter,
    String? popularityFilter,
    String? sortBy,
  }) async {
    try {
      // Debug logging removed - filter is working correctly
      // Use provided location or get current location
      Position location;
      if (userLocation != null) {
        location = userLocation;
      } else {
        final currentLocation = await getCurrentLocation();
        if (currentLocation == null) {
          print('Could not get user location');
          return {'offers': <OfferModel>[], 'distances': <String, double>{}};
        }
        location = currentLocation;
      }

      // Get all active offers first
      final offersSnapshot = await _firestore
          .collection('offers')
          .where('status', isEqualTo: 'active')
          .get();

      // Loaded ${offersSnapshot.docs.length} offers from Firestore

      List<OfferModel> offers = [];
      Map<String, double> distances = {};

      // Filter offers by business account type if specified
      for (var doc in offersSnapshot.docs) {
        try {
          final offer = OfferModel.fromMap(doc.data());

          // Offer loaded: ${offer.title} - ${offer.discountPercentage}% discount

          // If no business type filter, add all offers
          if (businessType == null || businessType == 'All') {
            offers.add(offer);
          } else {
            // Use the stored business type from the offer directly
            final offerBusinessType = offer.type;

            // Only add offers from businesses of the specified business type
            if (offerBusinessType == businessType) {
              offers.add(offer);
            }
          }
        } catch (e) {
          print('Error parsing offer: $e');
        }
      }

      // Calculate distances and apply filters
      final offersWithDistances = offers
          .map((offer) {
            final distanceInMeters = _calculateDistance(
              location.latitude,
              location.longitude,
              offer.latitude,
              offer.longitude,
            );
            // Convert meters to miles and store
            final distanceInMiles = distanceInMeters * 0.000621371;
            distances[offer.id] = distanceInMiles;
            return {'offer': offer, 'distance': distanceInMeters};
          })
          .where((item) {
            final offer = item['offer'] as OfferModel;
            final distance = item['distance'] as double;

            // Apply radius filter only if user has set one (not infinity)
            if (radiusFilter != null && radiusFilter != double.infinity) {
              final radiusInMeters =
                  radiusFilter * 1609.34; // Convert miles to meters
              if (distance > radiusInMeters) return false;
            }

            // Apply discount filter - check discountPercentage field
            if (discountFilter != null && discountFilter > 0) {
              if (offer.discountPercentage < discountFilter) {
                return false;
              }
            }

            return true;
          })
          .toList();

      // Apply popularity filter and sorting
      List<Map<String, dynamic>> filteredOffers = offersWithDistances;

      // Apply popularity filter
      if (popularityFilter != null && popularityFilter != 'all') {
        filteredOffers = offersWithDistances.where((item) {
          final offer = item['offer'] as OfferModel;
          switch (popularityFilter) {
            case 'most_redeemed':
              return offer.totalRedemptions >
                  10; // Threshold for "most redeemed"
            case 'top_rated':
              return offer.rating >= 4.0; // Threshold for "top rated"
            case 'trending':
              return offer.monthlyRedemptions > 5; // Threshold for "trending"
            default:
              return true;
          }
        }).toList();
      }

      // Sort based on sortBy parameter
      filteredOffers.sort((a, b) {
        final offerA = a['offer'] as OfferModel;
        final offerB = b['offer'] as OfferModel;

        if (sortBy == 'newest') {
          // Sort by creation date (newest first)
          return offerB.createdAt.compareTo(offerA.createdAt);
        } else {
          // Default: Sort by distance first (nearest first), then by creation date
          final distanceComparison = (a['distance'] as double).compareTo(
            b['distance'] as double,
          );
          if (distanceComparison != 0) {
            return distanceComparison;
          }
          // If distances are equal, sort by creation date (newest first)
          return offerB.createdAt.compareTo(offerA.createdAt);
        }
      });

      // Extract sorted offers and apply pagination (offset + limit)
      final sortedOffers = filteredOffers
          .skip(offset)
          .take(limit)
          .map((item) => item['offer'] as OfferModel)
          .toList();

      // Filter results: ${offers.length} → ${offersWithDistances.length} → ${filteredOffers.length} → ${sortedOffers.length}

      return {'offers': sortedOffers, 'distances': distances};
    } catch (e) {
      print('Error getting offers with distances: $e');
      return {'offers': <OfferModel>[], 'distances': <String, double>{}};
    }
  }
}
