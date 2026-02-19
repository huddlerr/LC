import 'package:get/get.dart';
import 'package:locals_only/controllers/create_offer_controller.dart';
import 'package:locals_only/controllers/analytics_controller.dart';
import 'package:locals_only/controllers/edit_profile_controller.dart';

class ControllerService {
  static bool _initialized = false;
  static final List<String> _controllerTags = [];

  /// Initialize all controllers at app startup
  static Future<void> initializeControllers() async {
    if (_initialized) return;

    try {
      print('🚀 Initializing controllers...');

      // Initialize CreateOfferController with tag
      Get.put(CreateOfferController(), tag: 'create_offer', permanent: true);
      _controllerTags.add('create_offer');

      // Initialize AnalyticsController
      Get.put(AnalyticsController(), tag: 'analytics', permanent: true);
      _controllerTags.add('analytics');

      // Initialize EditProfileController
      Get.put(EditProfileController(), tag: 'edit_profile', permanent: true);
      _controllerTags.add('edit_profile');

      _initialized = true;
      print('✅ All controllers initialized successfully');
      print('📊 Controllers loaded: ${_controllerTags.length}');
    } catch (e) {
      print('❌ Error initializing controllers: $e');
      _initialized = false;
    }
  }

  /// Check if controllers are initialized
  static bool get isInitialized => _initialized;

  /// Get list of initialized controller tags
  static List<String> get initializedControllers => List.from(_controllerTags);

  /// Check if a specific controller is initialized
  static bool isControllerInitialized(String tag) {
    return _controllerTags.contains(tag);
  }

  /// Dispose all controllers (useful for testing or app restart)
  static void disposeAll() {
    try {
      print('🧹 Disposing all controllers...');

      for (String tag in _controllerTags) {
        try {
          Get.delete(tag: tag);
        } catch (e) {
          print('⚠️ Error disposing controller with tag $tag: $e');
        }
      }

      _controllerTags.clear();
      _initialized = false;
      print('✅ All controllers disposed successfully');
    } catch (e) {
      print('❌ Error disposing controllers: $e');
    }
  }

  /// Dispose a specific controller
  static void disposeController(String tag) {
    try {
      if (_controllerTags.contains(tag)) {
        Get.delete(tag: tag);
        _controllerTags.remove(tag);
        print('✅ Controller with tag $tag disposed successfully');
      }
    } catch (e) {
      print('❌ Error disposing controller with tag $tag: $e');
    }
  }

  /// Reinitialize controllers (useful for app restart scenarios)
  static Future<void> reinitialize() async {
    disposeAll();
    await initializeControllers();
  }
}
