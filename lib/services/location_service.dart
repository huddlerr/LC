import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io' show Platform;

class LocationService {
  static bool _isLocationPermissionGranted = false;
  static Position? _currentPosition;
  static const Duration _locationCacheTimeout = Duration(minutes: 5);
  static const String _cachedLocationKey = 'cached_location';
  static const String _cachedLocationTimeKey = 'cached_location_time';

  // Getter for location permission status
  static bool get isLocationPermissionGranted => _isLocationPermissionGranted;

  // Getter for current position
  static Position? get currentPosition => _currentPosition;

  // Check if location services are enabled
  static Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      print('Error checking location service: $e');
      return false;
    }
  }

  // Check location permission status
  static Future<PermissionStatus> checkLocationPermission() async {
    try {
      final status = await Permission.location.status;
      _isLocationPermissionGranted = status == PermissionStatus.granted;
      return status;
    } catch (e) {
      print('Error checking location permission: $e');
      return PermissionStatus.denied;
    }
  }

  // Request location permission
  static Future<PermissionStatus> requestLocationPermission() async {
    try {
      print('Requesting location permission...');

      // Check if location services are enabled first
      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) {
        print('Location services are disabled');
        // On iOS, open location settings when location services are disabled
        if (Platform.isIOS) {
          showLocationServiceDisabledDialog();
        }
        return PermissionStatus.denied;
      }

      // Request permission
      final status = await Permission.location.request();
      _isLocationPermissionGranted = status == PermissionStatus.granted;

      print('Location permission status: $status');
      
      // If permanently denied on iOS, open app settings
      if (status == PermissionStatus.permanentlyDenied && Platform.isIOS) {
        showPermissionDeniedDialog();
      }
      
      return status;
    } catch (e) {
      print('Error requesting location permission: $e');
      return PermissionStatus.denied;
    }
  }

  // Get current position with fast retrieval
  static Future<Position?> getCurrentPosition() async {
    try {
      // Check if we have permission
      if (!_isLocationPermissionGranted) {
        print('Location permission not granted');
        return null;
      }

      // Check if location services are enabled
      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) {
        print('Location services are disabled');
        return null;
      }

      // Try to get cached location first
      final cachedLocation = await _getCachedLocation();
      if (cachedLocation != null) {
        print(
          'Using cached location: ${cachedLocation.latitude}, ${cachedLocation.longitude}',
        );
        _currentPosition = cachedLocation;
        return cachedLocation;
      }

      // Try to get last known location (faster than current position)
      try {
        final lastKnownPosition = await Geolocator.getLastKnownPosition();
        if (lastKnownPosition != null) {
          print(
            'Using last known position: ${lastKnownPosition.latitude}, ${lastKnownPosition.longitude}',
          );
          _currentPosition = lastKnownPosition;
          await _cacheLocation(lastKnownPosition);
          return lastKnownPosition;
        }
      } catch (e) {
        print('Error getting last known position: $e');
      }

      // Fallback to current position with optimized settings
      final position = await _getCurrentPositionOptimized();
      if (position != null) {
        await _cacheLocation(position);
      }

      return position;
    } catch (e) {
      print('Error getting current position: $e');
      return null;
    }
  }

  // Optimized current position retrieval
  static Future<Position?> _getCurrentPositionOptimized() async {
    try {
      // Try with low accuracy first (faster)
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 3),
        );
        print('Fast location: ${position.latitude}, ${position.longitude}');
        _currentPosition = position;
        return position;
      } catch (e) {
        print('Low accuracy failed, trying medium: $e');
      }

      // Fallback to medium accuracy
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 5),
        );
        print('Medium location: ${position.latitude}, ${position.longitude}');
        _currentPosition = position;
        return position;
      } catch (e) {
        print('Medium accuracy failed, trying high: $e');
      }

      // Last resort: high accuracy
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      print(
        'High accuracy location: ${position.latitude}, ${position.longitude}',
      );
      _currentPosition = position;
      return position;
    } catch (e) {
      print('Error getting optimized position: $e');
      return null;
    }
  }

  // Show permission denied dialog
  static void showPermissionDeniedDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'This app needs location access to provide location-based services. '
          'Please enable location permission in your device settings.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  // Show location service disabled dialog
  static void showLocationServiceDisabledDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Location Services Disabled'),
        content: const Text(
          'Location services are disabled on your device. '
          'Please enable location services in Settings to use this app.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Get.back();
              await openLocationSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  // Initialize location service
  static Future<bool> initializeLocationService() async {
    try {
      print('Initializing location service...');

      // Check if location services are enabled
      final isServiceEnabled = await isLocationServiceEnabled();
      if (!isServiceEnabled) {
        print('Location services are disabled');
        // On iOS, show dialog to enable location services
        if (Platform.isIOS) {
          showLocationServiceDisabledDialog();
        } else {
        showLocationServiceDisabledDialog();
        }
        return false;
      }

      // Check current permission status
      final permissionStatus = await checkLocationPermission();
      print('Current permission status: $permissionStatus');

      if (permissionStatus == PermissionStatus.granted) {
        print('Location permission already granted');
        return true;
      }

      if (permissionStatus == PermissionStatus.denied) {
        print('Requesting location permission...');
        final requestResult = await requestLocationPermission();

        if (requestResult == PermissionStatus.granted) {
          print('Location permission granted');
          return true;
        } else if (requestResult == PermissionStatus.permanentlyDenied) {
          print('Location permission permanently denied');
          showPermissionDeniedDialog();
          return false;
        } else {
          print('Location permission denied');
          // On iOS, if still denied after request, check if location services are disabled
          if (Platform.isIOS) {
            final isServiceStillEnabled = await isLocationServiceEnabled();
            if (!isServiceStillEnabled) {
              showLocationServiceDisabledDialog();
            }
          }
          return false;
        }
      }

      if (permissionStatus == PermissionStatus.permanentlyDenied) {
        print('Location permission permanently denied');
        showPermissionDeniedDialog();
        return false;
      }

      return false;
    } catch (e) {
      print('Error initializing location service: $e');
      return false;
    }
  }

  // Get distance between two points in meters
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  // Get formatted address from coordinates (optional - requires geocoding)
  static Future<String?> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      // This would require adding geocoding package
      // For now, return coordinates as string
      return 'Lat: $latitude, Lng: $longitude';
    } catch (e) {
      print('Error getting address: $e');
      return null;
    }
  }

  // Open device location settings
  static Future<void> openLocationSettings() async {
    try {
      // For iOS, open location settings specifically
      if (Platform.isIOS) {
        await Geolocator.openLocationSettings();
      } else {
        // For Android, open app settings if permission is denied
        final permissionStatus = await checkLocationPermission();
        if (permissionStatus == PermissionStatus.permanentlyDenied ||
            permissionStatus == PermissionStatus.denied) {
          await openAppSettings();
        } else {
      await Geolocator.openLocationSettings();
        }
      }
    } catch (e) {
      print('Error opening location settings: $e');
      // Fallback to app settings if location settings fail
      try {
        await openAppSettings();
      } catch (e2) {
        print('Error opening app settings: $e2');
      }
    }
  }

  // Cache location to SharedPreferences
  static Future<void> _cacheLocation(Position position) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final locationData = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'timestamp': position.timestamp.millisecondsSinceEpoch,
      };
      await prefs.setString(_cachedLocationKey, jsonEncode(locationData));
      await prefs.setInt(
        _cachedLocationTimeKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      print('Location cached successfully');
    } catch (e) {
      print('Error caching location: $e');
    }
  }

  // Get cached location from SharedPreferences
  static Future<Position?> _getCachedLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedTime = prefs.getInt(_cachedLocationTimeKey);

      if (cachedTime == null) return null;

      final cacheAge = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(cachedTime),
      );
      if (cacheAge > _locationCacheTimeout) {
        print('Cached location expired');
        return null;
      }

      final locationDataString = prefs.getString(_cachedLocationKey);
      if (locationDataString == null) return null;

      final locationData =
          jsonDecode(locationDataString) as Map<String, dynamic>;

      // Create a Position object from cached data
      return Position(
        latitude: locationData['latitude'] as double,
        longitude: locationData['longitude'] as double,
        timestamp: locationData['timestamp'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                locationData['timestamp'] as int,
              )
            : DateTime.now(),
        accuracy: locationData['accuracy'] as double? ?? 0.0,
        altitude: 0.0,
        heading: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        altitudeAccuracy: 0.0,
        headingAccuracy: 0.0,
      );
    } catch (e) {
      print('Error getting cached location: $e');
      return null;
    }
  }

  // Clear cached location
  static Future<void> clearCachedLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cachedLocationKey);
      await prefs.remove(_cachedLocationTimeKey);
      _currentPosition = null;
      print('Cached location cleared');
    } catch (e) {
      print('Error clearing cached location: $e');
    }
  }

  // Get fast location (cached or last known)
  static Future<Position?> getFastLocation() async {
    try {
      // Try cached location first
      final cachedLocation = await _getCachedLocation();
      if (cachedLocation != null) {
        return cachedLocation;
      }

      // Try last known position (very fast)
      final lastKnownPosition = await Geolocator.getLastKnownPosition();
      if (lastKnownPosition != null) {
        await _cacheLocation(lastKnownPosition);
        return lastKnownPosition;
      }

      return null;
    } catch (e) {
      print('Error getting fast location: $e');
      return null;
    }
  }
}
