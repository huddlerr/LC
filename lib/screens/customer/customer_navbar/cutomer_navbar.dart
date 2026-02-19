import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:locals_only/screens/customer/home/home_screen.dart';
import 'package:locals_only/screens/maps/maps.dart';
import 'package:locals_only/screens/customer/profile/customer_profile_screen.dart';

class CustomCurvedNavBar extends StatelessWidget {
  CustomCurvedNavBar({super.key});

  final NavController controller = Get.put(NavController(), permanent: true);

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () => controller.handleBackPress(),
      child: Scaffold(
        body: GetBuilder<NavController>(
          id: 'screen_content',
          builder: (controller) => controller.getPage(controller.selectedIndex),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: GetBuilder<NavController>(
            id: 'nav_bar',
            builder: (controller) => BottomNavigationBar(
              currentIndex: controller.selectedIndex,
              onTap: (index) => controller.changeTab(index),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: const Color(0xFFB100B1),
              unselectedItemColor: Colors.grey,
              items: [
                BottomNavigationBarItem(
                  icon: Image.asset(
                    'assets/images/home.png',
                    width: 24,
                    height: 24,
                    color: controller.selectedIndex == 0
                        ? const Color(0xFFB100B1)
                        : Colors.grey,
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Image.asset(
                    'assets/images/Explore.png',
                    width: 24,
                    height: 24,
                    color: controller.selectedIndex == 1
                        ? const Color(0xFFB100B1)
                        : Colors.grey,
                  ),
                  label: 'Map',
                ),
                BottomNavigationBarItem(
                  icon: Image.asset(
                    'assets/images/person.png',
                    width: 24,
                    height: 24,
                    color: controller.selectedIndex == 2
                        ? const Color(0xFFB100B1)
                        : Colors.grey,
                  ),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NavController extends GetxController
    with GetSingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  DateTime? _lastBackPressTime;
  static const int _backPressInterval = 2000; // 2 seconds

  // Persistent instances to avoid rebuilding
  late final Widget _homeView;
  late final Widget _exploreView;
  late final Widget _profileView;

  @override
  void onInit() {
    super.onInit();

    // Pre-initialize persistent screen instances
    _initializeScreenInstances();

    // Initialize notification services
    _initializeNotificationService();

    // Show promo notification (one-time only)
    _showPromoNotificationIfNeeded();
  }

  void _initializeScreenInstances() {
    _homeView = HomeScreen();
    _exploreView = MapScreen();
    _profileView = const CustomerProfileScreen();
  }

  Widget getPage(int index) {
    switch (index) {
      case 0:
        return _homeView;
      case 1:
        return _exploreView;
      case 2:
        return _profileView;
      default:
        return _homeView;
    }
  }

  void changeTab(int index) {
    print(index);
    if (_selectedIndex == index) return; // Avoid unnecessary updates

    _selectedIndex = index;

    // Update both navigation bar and screen content
    update(['nav_bar', 'screen_content']);
  }

  Future<bool> handleBackPress() async {
    final now = DateTime.now();

    // If not on home tab, go to home
    if (_selectedIndex != 0) {
      changeTab(0);
      return false;
    }

    // Double tap to exit functionality
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) >
            const Duration(milliseconds: _backPressInterval)) {
      _lastBackPressTime = now;

      // Show snackbar or toast
      Get.snackbar(
        'Exit App',
        'Press back again to exit',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.black.withOpacity(0.8),
        colorText: Colors.white,
        margin: EdgeInsets.all(16),
      );

      return false;
    }

    // Exit app
    SystemNavigator.pop();
    return true;
  }

  Future<void> _initializeNotificationService() async {
    try {} catch (e) {
      debugPrint('Error initializing notification service: $e');
    }
  }

  /// Show promo notification (one-time only)
  Future<void> _showPromoNotificationIfNeeded() async {
    try {} catch (e) {
      debugPrint('Error showing promo notification: $e');
    }
  }

  /// Reset promo notification (for testing purposes)
  Future<void> resetPromoNotification() async {}
}
