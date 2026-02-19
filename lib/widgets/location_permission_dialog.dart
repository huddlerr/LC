import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:locals_only/screens/customer/customer_navbar/cutomer_navbar.dart';

class LocationPermissionDialog extends StatelessWidget {
  const LocationPermissionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Location Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Appcolors.softGreen.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_on,
                size: 40,
                color: Appcolors.softGreen,
              ),
            ),

            const SizedBox(height: 20),

            // Title
            const Text(
              'Location Access Required',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            // Description
            const Text(
              'To show you nearby offers and services, we need access to your location. Please enable location services in your device settings.',
              style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.4),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Get.back();
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey[300]!),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      // Check if location services are enabled
                      final isServiceEnabled =
                          await LocationService.isLocationServiceEnabled();

                      if (!isServiceEnabled) {
                        // Show dialog to enable location services
                        Get.dialog(
                          AlertDialog(
                            title: const Text('Location Services Disabled'),
                            content: const Text(
                              'Please enable location services in your device settings to continue.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Get.back(),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Get.back();
                                  // Open device settings
                                  LocationService.openLocationSettings();
                                },
                                child: const Text('Open Settings'),
                              ),
                            ],
                          ),
                        );
                        return;
                      }

                      // Request location permission
                      final permissionStatus =
                          await LocationService.requestLocationPermission();

                      if (permissionStatus == PermissionStatus.granted) {
                        Get.back(); // Close dialog
                        Get.back(); // Close location permission dialog
                        // Navigate to customer dashboard
                        Get.offAll(() => CustomCurvedNavBar());
                      } else {
                        Get.snackbar(
                          'Permission Denied',
                          'Location permission is required to use this app',
                          backgroundColor: Colors.red,
                          colorText: Colors.white,
                          snackPosition: SnackPosition.TOP,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Appcolors.softGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Enable Location',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
