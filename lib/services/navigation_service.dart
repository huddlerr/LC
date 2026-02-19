import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:locals_only/screens/customer/customer_navbar/cutomer_navbar.dart';
import 'package:locals_only/widgets/location_permission_dialog.dart';

class NavigationService {
  // Navigate to home screen with location permission check
  static Future<void> navigateToHomeScreen() async {
    // Check if location services are enabled
    final isServiceEnabled = await LocationService.isLocationServiceEnabled();

    if (!isServiceEnabled) {
      // Show location permission dialog
      Get.dialog(const LocationPermissionDialog(), barrierDismissible: false);
      return;
    }

    // Check location permission
    final permissionStatus = await LocationService.checkLocationPermission();

    if (permissionStatus == PermissionStatus.granted) {
      // Location is enabled and permission granted, navigate to customer dashboard
      Get.offAll(() => CustomCurvedNavBar());
    } else {
      // Show location permission dialog
      Get.dialog(const LocationPermissionDialog(), barrierDismissible: false);
    }
  }
}
