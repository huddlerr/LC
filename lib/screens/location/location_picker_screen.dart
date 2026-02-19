import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

class LocationPickerScreen extends StatefulWidget {
  final String? initialLocation;
  final bool showDirections;

  const LocationPickerScreen({
    super.key,
    this.initialLocation,
    this.showDirections = false,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  String? _selectedAddress;
  LatLng _currentLocation = const LatLng(
    37.7749,
    -122.4194,
  ); // Default to San Francisco
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  final TextEditingController _searchController = TextEditingController();
  bool _isLoadingAddress = false;
  bool _hasValidAddress = false;
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _parseInitialLocation();
    } else {
      _getCurrentLocation();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _parseInitialLocation() async {
    print('_parseInitialLocation called with: ${widget.initialLocation}');
    try {
      // Parse the location string (assuming format: "lat,lng")
      final parts = widget.initialLocation!.split(',');
      print('Split location into parts: $parts');

      if (parts.length == 2) {
        final lat = double.tryParse(parts[0].trim());
        final lng = double.tryParse(parts[1].trim());
        print('Parsed coordinates - lat: $lat, lng: $lng');

        if (lat != null && lng != null) {
          final location = LatLng(lat, lng);
          print('Created LatLng: $location');

          setState(() {
            _selectedLocation = location;
            _currentLocation = location;
          });

          print('Set _selectedLocation and _currentLocation');
          _getAddressFromCoordinates(location);
          _updateMapCamera();

          // If showing directions, also get current location for route
          if (widget.showDirections) {
            print('Showing directions, getting current location...');
            await _getCurrentLocationForDirections();
          }
        } else {
          print('Failed to parse coordinates');
        }
      } else {
        print(
          'Invalid location format - expected 2 parts, got ${parts.length}',
        );
      }
    } catch (e) {
      print('Error parsing initial location: $e');
      _getCurrentLocation();
    }
  }

  Future<void> _getCurrentLocationForDirections() async {
    print('_getCurrentLocationForDirections called');
    try {
      // Get stored customer location from Firestore
      final storedLocation = await _getStoredCustomerLocation();

      if (storedLocation != null) {
        final currentLatLng = LatLng(
          storedLocation.latitude,
          storedLocation.longitude,
        );
        print('✅ Using stored customer location: $currentLatLng');

        setState(() {
          _currentLocation = currentLatLng;
        });

        print('Updated _currentLocation, calling _addDirectionsMarkers');
        _addDirectionsMarkers();
      } else {
        print('⚠️ No stored location, falling back to device location');
        // Fallback to device location if no stored location
        final position = await LocationService.getCurrentPosition();
        print('Got current position from device: $position');

        if (position != null) {
          final currentLatLng = LatLng(position.latitude, position.longitude);
          print('Created current LatLng: $currentLatLng');

          setState(() {
            _currentLocation = currentLatLng;
          });

          print('Updated _currentLocation, calling _addDirectionsMarkers');
          _addDirectionsMarkers();
        } else {
          print('No position received from LocationService');
        }
      }
    } catch (e) {
      print('Error getting current location for directions: $e');
    }
  }

  // Get stored customer location from Firestore
  Future<Position?> _getStoredCustomerLocation() async {
    try {
      // Get current authenticated user
      final currentUser = FirebaseService.currentUser;

      if (currentUser == null) {
        print('⚠️ No authenticated user found');
        return null;
      }

      // Get user data from Firestore
      final UserModel? userModel = await FirebaseService.getUserFromFirestore(
        currentUser.uid,
      );

      if (userModel == null) {
        print('⚠️ User data not found in Firestore');
        return null;
      }

      // Check if user is a customer and has location data
      if (userModel.accountType == 'customer' &&
          userModel.customerLatitude != null &&
          userModel.customerLongitude != null) {
        // Create Position from stored coordinates
        final position = Position(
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

        print('✅ Found stored customer location in Firestore');
        print(
          '📍 Coordinates: ${userModel.customerLatitude}, ${userModel.customerLongitude}',
        );
        return position;
      }

      print('⚠️ Customer location not stored in user profile');
      return null;
    } catch (e) {
      print('❌ Error getting stored customer location: $e');
      return null;
    }
  }

  void _addDirectionsMarkers() {
    final selectedLocation = _selectedLocation;
    print(
      '_addDirectionsMarkers called - selectedLocation: $selectedLocation, _currentLocation: $_currentLocation',
    );

    if (selectedLocation != null) {
      print('Adding markers to map...');
      setState(() {
        _markers.clear();

        // Add current location marker (blue)
        _markers.add(
          Marker(
            markerId: const MarkerId('current_location'),
            position: _currentLocation,
            infoWindow: const InfoWindow(title: 'Your Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueBlue,
            ),
          ),
        );

        // Add destination marker (red)
        _markers.add(
          Marker(
            markerId: const MarkerId('destination'),
            position: selectedLocation,
            infoWindow: const InfoWindow(title: 'Offer Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        );
      });

      print('Markers added (${_markers.length} total), now drawing route...');
      // Draw route between locations
      _drawRoute(_currentLocation, selectedLocation);
    } else {
      print('No selected location, cannot add markers');
    }
  }

  Future<void> _drawRoute(LatLng origin, LatLng destination) async {
    setState(() {
      _isLoadingRoute = true;
    });

    try {
      final String apiKey = "AIzaSyDuAloVADiL2L-pa1Dg7OIkjPLl-lAE6eA";
      final String url =
          "https://maps.googleapis.com/maps/api/directions/json?"
          "origin=${origin.latitude},${origin.longitude}"
          "&destination=${destination.latitude},${destination.longitude}"
          "&key=$apiKey";

      print(
        'Requesting route from: ${origin.latitude},${origin.longitude} to: ${destination.latitude},${destination.longitude}',
      );

      final response = await http.get(Uri.parse(url));
      print('Directions API response status: ${response.statusCode}');

      final data = json.decode(response.body);
      print('Directions API response: $data');

      if (data['status'] == 'OK') {
        final List<dynamic> routes = data['routes'];
        if (routes.isNotEmpty) {
          final route = routes[0];
          final List<dynamic> legs = route['legs'];
          if (legs.isNotEmpty) {
            final leg = legs[0];
            final List<dynamic> steps = leg['steps'];

            List<LatLng> points = [];
            for (var step in steps) {
              final String polyline = step['polyline']['points'];
              points.addAll(_decodePolyline(polyline));
            }

            print('Decoded ${points.length} points for route');

            setState(() {
              _polylines.clear();
              _polylines.add(
                Polyline(
                  polylineId: const PolylineId('route'),
                  points: points,
                  color: Colors.blue,
                  width: 4,
                ),
              );
            });
          }
        }
      } else {
        print(
          'Directions API error: ${data['status']} - ${data['error_message']}',
        );
        // Fallback: draw a simple straight line
        _drawFallbackRoute(origin, destination);
      }
    } catch (e) {
      print('Error drawing route: $e');
      // Fallback: draw a simple straight line
      _drawFallbackRoute(origin, destination);
    } finally {
      setState(() {
        _isLoadingRoute = false;
      });
    }
  }

  void _drawFallbackRoute(LatLng origin, LatLng destination) {
    print('Drawing fallback route from $origin to $destination');

    // Calculate distance to determine if it's an international route
    final distance = _calculateDistance(origin, destination);
    print('Distance between locations: ${distance.toStringAsFixed(2)} km');

    setState(() {
      _polylines.clear();

      if (distance > 1000) {
        // For very long distances (international), show a curved line
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: _createCurvedRoute(origin, destination),
            color: Colors.orange,
            width: 4,
            patterns: [PatternItem.dash(30), PatternItem.gap(15)],
          ),
        );
      } else {
        // For shorter distances, show a straight line
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: [origin, destination],
            color: Colors.orange,
            width: 3,
            patterns: [PatternItem.dash(20), PatternItem.gap(10)],
          ),
        );
      }
    });
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371; // Earth's radius in kilometers

    final lat1Rad = point1.latitude * (math.pi / 180);
    final lat2Rad = point2.latitude * (math.pi / 180);
    final deltaLatRad = (point2.latitude - point1.latitude) * (math.pi / 180);
    final deltaLngRad = (point2.longitude - point1.longitude) * (math.pi / 180);

    final a =
        math.sin(deltaLatRad / 2) * math.sin(deltaLatRad / 2) +
        math.cos(lat1Rad) *
            math.cos(lat2Rad) *
            math.sin(deltaLngRad / 2) *
            math.sin(deltaLngRad / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  List<LatLng> _createCurvedRoute(LatLng origin, LatLng destination) {
    // Create a curved route for international distances
    final points = <LatLng>[];
    final steps = 20; // Number of intermediate points

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final lat =
          origin.latitude + (destination.latitude - origin.latitude) * t;
      final lng =
          origin.longitude + (destination.longitude - origin.longitude) * t;

      // Add a slight curve for international routes
      final curve = math.sin(t * math.pi) * 0.1;
      points.add(LatLng(lat + curve, lng));
    }

    return points;
  }

  List<LatLng> _decodePolyline(String polyline) {
    List<LatLng> points = [];
    int index = 0;
    int len = polyline.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = polyline.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = polyline.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await LocationService.getCurrentPosition();
      if (position != null) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _selectedLocation = _currentLocation;
        });
        _updateMapCamera();
      }
    } catch (e) {
      print('Error getting current location: $e');
    }
  }

  void _updateMapCamera() {
    if (_mapController != null && _selectedLocation != null) {
      if (widget.showDirections) {
        // Fit both locations in view for directions
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(
                math.min(
                      _currentLocation.latitude,
                      _selectedLocation!.latitude,
                    ) -
                    0.01,
                math.min(
                      _currentLocation.longitude,
                      _selectedLocation!.longitude,
                    ) -
                    0.01,
              ),
              northeast: LatLng(
                math.max(
                      _currentLocation.latitude,
                      _selectedLocation!.latitude,
                    ) +
                    0.01,
                math.max(
                      _currentLocation.longitude,
                      _selectedLocation!.longitude,
                    ) +
                    0.01,
              ),
            ),
            100.0, // padding
          ),
        );
      } else {
        _mapController!.animateCamera(
          CameraUpdate.newLatLng(_selectedLocation!),
        );
      }
    }
  }

  void _onMapTap(LatLng location) {
    if (mounted) {
      setState(() {
        _selectedLocation = location;
        _isLoadingAddress = true;
        _hasValidAddress = false;
        _markers.clear();
        _markers.add(
          Marker(
            markerId: const MarkerId('selected_location'),
            position: location,
            infoWindow: const InfoWindow(title: 'Selected Location'),
          ),
        );
      });
      _getAddressFromCoordinates(location);
    }
  }

  Future<void> _getAddressFromCoordinates(LatLng location) async {
    try {
      // Use geocoding to get proper address from coordinates
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final address = _formatAddress(placemark);
        _selectedAddress = address;
        _hasValidAddress =
            address.isNotEmpty &&
            !address.contains(location.latitude.toStringAsFixed(6));
      } else {
        _selectedAddress =
            '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
        _hasValidAddress = false;
      }
      if (mounted) {
        setState(() {
          _isLoadingAddress = false;
        });
      }
    } catch (e) {
      print('Error getting address: $e');
      _selectedAddress =
          '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
      _hasValidAddress = false;
      if (mounted) {
        setState(() {
          _isLoadingAddress = false;
        });
      }
    }
  }

  String _formatAddress(Placemark placemark) {
    final parts = <String>[];

    if (placemark.street != null && placemark.street!.isNotEmpty) {
      parts.add(placemark.street!);
    }
    if (placemark.locality != null && placemark.locality!.isNotEmpty) {
      parts.add(placemark.locality!);
    }
    if (placemark.administrativeArea != null &&
        placemark.administrativeArea!.isNotEmpty) {
      parts.add(placemark.administrativeArea!);
    }
    if (placemark.country != null && placemark.country!.isNotEmpty) {
      parts.add(placemark.country!);
    }

    return parts.join(', ');
  }

  void _onPlaceSelected(Prediction prediction) {
    // Handle place selection
    print('Selected place: ${prediction.description}');

    // Set the selected address when a place is selected from dropdown
    if (mounted) {
      setState(() {
        _selectedAddress = prediction.description;
        _hasValidAddress =
            prediction.description != null &&
            prediction.description!.isNotEmpty;
        _isLoadingAddress = false;
      });

      // Clear the search text when a place is selected
      _searchController.clear();
    }
  }

  void _confirmLocation() {
    if (_selectedLocation != null && _hasValidAddress && !_isLoadingAddress) {
      Navigator.of(context).pop({
        'location': _selectedLocation,
        'address': _selectedAddress ?? 'Selected Location',
      });
    } else if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a location on the map'),
          backgroundColor: Colors.orange,
        ),
      );
    } else if (_isLoadingAddress) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait while we get the address...'),
          backgroundColor: Colors.blue,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a location with a valid address'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Prevent back navigation until we have a valid address
        if (_hasValidAddress && !_isLoadingAddress) {
          return true;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isLoadingAddress
                    ? 'Please wait while we get the address...'
                    : 'Please select a location with a valid address',
              ),
              backgroundColor: _isLoadingAddress ? Colors.blue : Colors.orange,
            ),
          );
          return false;
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Google Map
            GoogleMap(
              onMapCreated: (GoogleMapController controller) {
                _mapController = controller;
                _updateMapCamera();
              },
              initialCameraPosition: CameraPosition(
                target: _currentLocation,
                zoom: 15.0,
              ),
              onTap: widget.showDirections ? null : _onMapTap,
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              mapType: MapType.normal,
              zoomControlsEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              tiltGesturesEnabled: true,
              rotateGesturesEnabled: true,
            ),

            // Back Button
            Positioned(
              top: 50,
              left: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: _hasValidAddress && !_isLoadingAddress
                      ? () {
                          Navigator.of(context).pop();
                        }
                      : null,
                  icon: Icon(
                    Icons.arrow_back,
                    color: _hasValidAddress && !_isLoadingAddress
                        ? Colors.black87
                        : Colors.grey,
                  ),
                  tooltip: _hasValidAddress && !_isLoadingAddress
                      ? 'Back'
                      : 'Please select a valid location first',
                ),
              ),
            ),

            // Search Bar (hidden in directions mode)
            if (!widget.showDirections)
              Positioned(
                top: 50,
                left: 80,
                right: 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: GooglePlaceAutoCompleteTextField(
                    textEditingController: _searchController,
                    googleAPIKey: "AIzaSyDuAloVADiL2L-pa1Dg7OIkjPLl-lAE6eA",
                    inputDecoration: const InputDecoration(
                      hintText: 'Search for a location...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    debounceTime: 600,
                    isLatLngRequired: true,
                    getPlaceDetailWithLatLng: (Prediction prediction) {
                      print(
                        "placeDetails: ${prediction.lat} ${prediction.lng}",
                      );
                      if (prediction.lat != null && prediction.lng != null) {
                        final location = LatLng(
                          double.parse(prediction.lat!),
                          double.parse(prediction.lng!),
                        );
                        if (mounted) {
                          setState(() {
                            _selectedLocation = location;
                            _selectedAddress = prediction.description;
                            _hasValidAddress =
                                prediction.description != null &&
                                prediction.description!.isNotEmpty;
                            _isLoadingAddress = false;
                            _markers.clear();
                            _markers.add(
                              Marker(
                                markerId: const MarkerId('selected_location'),
                                position: location,
                                infoWindow: InfoWindow(
                                  title:
                                      prediction.description ??
                                      'Selected Location',
                                ),
                              ),
                            );
                          });
                          _updateMapCamera();
                        }
                      }
                    },
                    itemClick: (Prediction prediction) {
                      if (mounted) {
                        _onPlaceSelected(prediction);
                      }
                    },
                    itemBuilder: (context, index, Prediction prediction) {
                      return Container(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Icon(Icons.location_on, color: Appcolors.softGreen),
                            const SizedBox(width: 8),
                            Expanded(child: Text(prediction.description ?? '')),
                          ],
                        ),
                      );
                    },
                    seperatedBuilder: const Divider(),
                    containerHorizontalPadding: 10,
                  ),
                ),
              ),

            // Selected Location Info (hidden in directions mode)
            if (_selectedLocation != null && !widget.showDirections)
              Positioned(
                bottom: 100,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Selected Location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedAddress ?? 'Tap on map to select location',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Lat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, Lng: ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Route Loading Indicator
            if (_isLoadingRoute)
              Positioned(
                top: 100,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.blue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Calculating route...',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // International Route Notice
            if (widget.showDirections &&
                _polylines.isNotEmpty &&
                _polylines.first.color == Colors.orange)
              Positioned(
                top: 100,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange[200]!),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.orange[700],
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'International route shown (approximate path)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.orange[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Action Buttons
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1))],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      // Cancel Button
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Appcolors.softGreen),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            widget.showDirections ? 'Close' : 'Cancel',
                            style: TextStyle(
                              color: Appcolors.softGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Confirm Button (hidden in directions mode)
                      if (!widget.showDirections)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _hasValidAddress && !_isLoadingAddress
                                ? _confirmLocation
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  _hasValidAddress && !_isLoadingAddress
                                  ? Appcolors.softGreen
                                  : Colors.grey,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoadingAddress
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    _hasValidAddress
                                        ? 'Confirm Location'
                                        : 'Select Location',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
