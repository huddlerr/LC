import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/firebase_options.dart';
import 'package:locals_only/screens/auth/auth_wrapper.dart';
import 'package:locals_only/services/auth_service.dart';
import 'package:locals_only/services/firebase_notifications/firebase_notification_service.dart';
import 'package:locals_only/services/location_service.dart';
import 'package:locals_only/services/controller_service.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Firebase App Check (disabled for now due to network issues)
  // await FirebaseAppCheck.instance.activate(
  //   androidProvider: AndroidProvider.debug,
  //   appleProvider: AppleProvider.debug,
  // );

  // Initialize location service
  await LocationService.initializeLocationService();

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize all controllers for better performance
  await ControllerService.initializeControllers();

  _initializeServices();

  runApp(const MyApp());
}

Future<void> _initializeServices() async {
  try {
    await Get.putAsync(() => AuthService().init());
  } catch (e, stack) {
    Get.log('❌ AuthService initialization failed: $e\n$stack', isError: true);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Locals Only',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AppInitializer(),
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitializing = true;
  bool _hasLocationPermission = false;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    try {
      final permissionStatus = await LocationService.checkLocationPermission();
      setState(() {
        _hasLocationPermission = permissionStatus == PermissionStatus.granted;
        _isInitializing = false;
      });
    } catch (e) {
      print('Error checking location permission: $e');
      setState(() {
        _hasLocationPermission = false;
        _isInitializing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_hasLocationPermission) {
      return const AuthWrapper();
    } else {
      return const AuthWrapper();
    }
  }
}
