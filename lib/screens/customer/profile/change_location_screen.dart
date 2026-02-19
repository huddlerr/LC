import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:locals_only/screens/location/location_picker_screen.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:locals_only/consts/colors.dart';

class ChangeLocationScreen extends StatefulWidget {
  const ChangeLocationScreen({Key? key}) : super(key: key);

  @override
  State<ChangeLocationScreen> createState() => _ChangeLocationScreenState();
}

class _ChangeLocationScreenState extends State<ChangeLocationScreen> {
  final RxBool _isLoading = true.obs;
  final RxBool _isSaving = false.obs;
  final RxString _currentLocation = ''.obs;
  final RxString _daysUntilNextChange = ''.obs;
  final RxBool _canChangeLocation = true.obs;

  LatLng? _selectedLocation;
  String? _selectedAddress;

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  Future<void> _loadUserLocation() async {
    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser != null) {
        final UserModel? userModel = await FirebaseService.getUserFromFirestore(
          currentUser.uid,
        );

        if (userModel != null) {
          _currentLocation.value = userModel.customerLocation ?? 'Not set';

          // Check if user can change location (90-day restriction)
          if (userModel.lastLocationChangeAt != null) {
            final lastChange = userModel.lastLocationChangeAt!;
            final now = DateTime.now();
            final daysSinceLastChange = now.difference(lastChange).inDays;
            final daysRemaining = 90 - daysSinceLastChange;

            if (daysRemaining > 0) {
              _canChangeLocation.value = false;
              _daysUntilNextChange.value =
                  'You can change your location in $daysRemaining days';
            }
          }
        }
      }
    } catch (e) {
      print('Error loading user location: $e');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> _selectLocation() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LocationPickerScreen()),
    );

    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        _selectedLocation = result['location'] as LatLng?;
        _selectedAddress = result['address'] as String?;
      });

      print('📍 Selected Location: $_selectedAddress');
      print(
        '📍 Coordinates: ${_selectedLocation?.latitude}, ${_selectedLocation?.longitude}',
      );
    }
  }

  Future<void> _verifyAndSaveLocation() async {
    if (_selectedLocation == null || _selectedAddress == null) {
      Get.snackbar(
        'No Location Selected',
        'Please select a location first',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      _isSaving.value = true;

      // Get current device location to verify proximity
      final currentPosition = await LocationService.getCurrentPosition();
      if (currentPosition == null) {
        Get.snackbar(
          'Location Error',
          'Could not get your current location. Please enable location services.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        _isSaving.value = false;
        return;
      }

      // Calculate distance between selected location and current location
      final distanceInMeters = Geolocator.distanceBetween(
        currentPosition.latitude,
        currentPosition.longitude,
        _selectedLocation!.latitude,
        _selectedLocation!.longitude,
      );

      final distanceInMiles = distanceInMeters * 0.000621371;

      // Verify location is within 20 miles of current location
      if (distanceInMiles > 20.0) {
        Get.snackbar(
          'Location Out of Range',
          'Your selected location must be within 20 miles of your current location. Selected location is ${distanceInMiles.toStringAsFixed(1)} miles away.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 5),
        );
        _isSaving.value = false;
        return;
      }

      // Update location in Firestore
      final currentUser = FirebaseService.currentUser;
      if (currentUser != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({
              'customerLocation': _selectedAddress,
              'customerLatitude': _selectedLocation!.latitude,
              'customerLongitude': _selectedLocation!.longitude,
              'lastLocationChangeAt': DateTime.now().toIso8601String(),
            });

        Get.snackbar(
          'Success',
          'Your location has been updated successfully',
          backgroundColor: Appcolors.teal,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );

        // Navigate back
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      print('Error saving location: $e');
      Get.snackbar(
        'Error',
        'Failed to update location. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      _isSaving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.primary,
      appBar: AppBar(
        backgroundColor: Appcolors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Change Location',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Obx(
        () => _isLoading.value
            ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            : Column(
                children: [
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(30),
                          topRight: Radius.circular(30),
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Info Card
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Appcolors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Appcolors.primary.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: Appcolors.primary,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'You can change your location once every 90 days',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[800],
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Current Location
                            const Text(
                              'Current Location',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: Appcolors.primary,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Obx(
                                      () => Text(
                                        _currentLocation.value,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Days until next change (if restricted)
                            Obx(() {
                              if (!_canChangeLocation.value &&
                                  _daysUntilNextChange.value.isNotEmpty) {
                                return Column(
                                  children: [
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.orange.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.schedule,
                                            color: Colors.orange,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              _daysUntilNextChange.value,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey[800],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }
                              return const SizedBox.shrink();
                            }),

                            const SizedBox(height: 32),

                            // New Location Selection (only if allowed)
                            Obx(() {
                              if (_canChangeLocation.value) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'New Location',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // Selected location display or select button
                                    if (_selectedAddress != null)
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF14B8A6,
                                          ).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Appcolors.teal,
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: Appcolors.teal,
                                              size: 24,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                _selectedAddress!,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                Icons.edit,
                                                color: Appcolors.teal,
                                                size: 20,
                                              ),
                                              onPressed: _selectLocation,
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      GestureDetector(
                                        onTap: _selectLocation,
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: Appcolors.primary,
                                              width: 2,
                                              style: BorderStyle.solid,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.add_location_alt,
                                                color: Color(0xFFB100B1),
                                                size: 24,
                                              ),
                                              const SizedBox(width: 12),
                                              const Text(
                                                'Select New Location',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFFB100B1),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                    const SizedBox(height: 24),

                                    // Note about verification
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.verified_user,
                                            color: Colors.blue[700],
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Your new location must be within 20 miles of your current GPS location for security.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[700],
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 32),

                                    // Save Button
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: Obx(
                                        () => ElevatedButton(
                                          onPressed: _isSaving.value
                                              ? null
                                              : _verifyAndSaveLocation,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Appcolors.teal,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: _isSaving.value
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(Colors.white),
                                                  ),
                                                )
                                              : const Text(
                                                  'Save Location',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }
                              return const SizedBox.shrink();
                            }),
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
