import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:locals_only/firebase_options.dart';

// Controllers
import 'package:locals_only/controllers/business_home_controller.dart';
import 'package:locals_only/controllers/create_offer_controller.dart';
import 'package:locals_only/controllers/analytics_controller.dart';
import 'package:locals_only/controllers/customer_home_controller.dart';
import 'package:locals_only/controllers/edit_profile_controller.dart';

// Auth
import 'package:locals_only/screens/welcome/welcome.dart';
import 'package:locals_only/screens/auth/login/login_screen.dart';
import 'package:locals_only/screens/auth/Registration/Registration_screen.dart';
import 'package:locals_only/screens/auth/business_type.dart';

// Business
import 'package:locals_only/screens/Business/home/home_screen.dart';
import 'package:locals_only/screens/Business/create_offer/create_offer_screen.dart';
import 'package:locals_only/screens/Business/analytics/analytics_screen.dart';
import 'package:locals_only/screens/Business/scanner/scanner.dart';
import 'package:locals_only/screens/Business/profile/profile_screen.dart';
import 'package:locals_only/screens/Business/profile/edit_profile_screen.dart';
import 'package:locals_only/screens/Business/profile/business_info_screen.dart';
import 'package:locals_only/screens/Business/profile/report_issue_screen.dart';
import 'package:locals_only/screens/Business/notifications/send_notification_screen.dart';

// Customer
import 'package:locals_only/screens/customer/home/home_screen.dart' as cust_home;
import 'package:locals_only/screens/customer/search/search_screen.dart';
import 'package:locals_only/screens/customer/profile/customer_profile_screen.dart';
import 'package:locals_only/screens/customer/profile/edit_customer_profile_screen.dart';
import 'package:locals_only/screens/customer/profile/change_location_screen.dart';
import 'package:locals_only/screens/customer/notifications/customer_notifications_screen.dart';
import 'package:locals_only/screens/customer/wallets/wallets.dart';
import 'package:locals_only/screens/customer/settings/customer_settings_screen.dart';
import 'package:locals_only/screens/customer/settings/about_screen.dart';
import 'package:locals_only/screens/customer/settings/change_password_screen.dart';
import 'package:locals_only/screens/customer/settings/privacy_security_screen.dart';
import 'package:locals_only/screens/customer/settings/terms_policies_screen.dart';

// Misc
import 'package:locals_only/screens/contact/contact_us_screen.dart';
import 'package:locals_only/screens/legal/terms_and_policies_screen.dart';
import 'package:locals_only/screens/location/location_permission_screen.dart';
import 'package:locals_only/screens/message/message_screen.dart';
import 'package:locals_only/screens/notifications/notifications_screen.dart';
import 'package:locals_only/screens/notifications/notification_settings_screen.dart';
import 'package:locals_only/screens/settings/settings_screen.dart';

class _Entry {
  final String label;
  final String group;
  final WidgetBuilder builder;
  const _Entry(this.group, this.label, this.builder);
}

final List<_Entry> kScreens = [
  // Auth & onboarding
  _Entry('Auth', 'Welcome', (_) => const LocalsOnlyWelcomeScreen()),
  _Entry('Auth', 'Login', (_) => const LoginScreen()),
  _Entry('Auth', 'Register', (_) => const RegisterScreen()),
  _Entry('Auth', 'Business Type Selector', (_) => const BusinessTypeSelectorScreen()),
  _Entry('Auth', 'Location Permission', (_) => const LocationPermissionScreen()),

  // Business app
  _Entry('Business', 'Business Home', (_) => const BusinessHomeScreen()),
  _Entry('Business', 'Create Offer', (_) => const CreateOfferScreen()),
  _Entry('Business', 'Analytics', (_) => const AnalyticsScreen()),
  _Entry('Business', 'QR Scanner', (_) => const ScannerScreen()),
  _Entry('Business', 'Business Profile', (_) => const ProfileScreen()),
  _Entry('Business', 'Edit Business Profile', (_) => const EditProfileScreen()),
  _Entry('Business', 'Business Info', (_) => const BusinessInfoScreen()),
  _Entry('Business', 'Report Issue', (_) => const ReportIssueScreen()),
  _Entry('Business', 'Send Notification', (_) => const SendNotificationScreen()),

  // Customer app
  _Entry('Customer', 'Customer Home', (_) => const cust_home.HomeScreen()),
  _Entry('Customer', 'Search', (_) => const SearchScreen()),
  _Entry('Customer', 'Customer Profile', (_) => const CustomerProfileScreen()),
  _Entry('Customer', 'Edit Customer Profile', (_) => const EditCustomerProfileScreen()),
  _Entry('Customer', 'Change Location', (_) => const ChangeLocationScreen()),
  _Entry('Customer', 'Customer Notifications', (_) => const CustomerNotificationsScreen()),
  _Entry('Customer', 'Wallet', (_) => const WalletScreen()),
  _Entry('Customer', 'Customer Settings', (_) => const CustomerSettingsScreen()),
  _Entry('Customer', 'About', (_) => const AboutScreen()),
  _Entry('Customer', 'Change Password', (_) => const ChangePasswordScreen()),
  _Entry('Customer', 'Privacy & Security', (_) => const PrivacySecurityScreen()),
  _Entry('Customer', 'Terms & Policies (Customer)', (_) => const TermsPoliciesScreen()),

  // Shared
  _Entry('Shared', 'Message', (_) => const MessageScreen()),
  _Entry('Shared', 'Message (Unverified)', (_) => const MessageScreen(isVerified: false, status: 'pending')),
  _Entry('Shared', 'Notifications', (_) => const NotificationsScreen()),
  _Entry('Shared', 'Notification Settings', (_) => const NotificationSettingsScreen()),
  _Entry('Shared', 'Settings', (_) => const SettingsScreen()),
  _Entry('Shared', 'Contact Us', (_) => const ContactUsScreen()),
  _Entry('Shared', 'Terms & Policies', (_) => const TermsAndPoliciesScreen()),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 4));
  } catch (_) {}
  // Pre-register controllers so screens that Get.find<> them don't crash.
  void safePut<T>(T Function() factory, {String? tag}) {
    try { Get.put<T>(factory(), tag: tag); } catch (_) {}
  }
  safePut(() => BusinessHomeController());
  safePut(() => CreateOfferController(), tag: 'create_offer');
  safePut(() => AnalyticsController(), tag: 'analytics');
  safePut(() => CustomerHomeController(), tag: 'customer_home');
  safePut(() => EditProfileController(), tag: 'edit_profile');
  runApp(const _CatalogApp());
}

int? _screenIndexFromUrl() {
  try {
    final uri = Uri.base;
    final raw = uri.queryParameters['screen'] ??
        (uri.fragment.contains('=')
            ? Uri.splitQueryString(uri.fragment).entries
                .firstWhere((e) => e.key == 'screen',
                    orElse: () => const MapEntry('', ''))
                .value
            : null);
    if (raw == null || raw.isEmpty) return null;
    final i = int.tryParse(raw);
    if (i == null) return null;
    if (i < 0 || i >= kScreens.length) return null;
    return i;
  } catch (_) {
    return null;
  }
}

class _CatalogApp extends StatelessWidget {
  const _CatalogApp();
  @override
  Widget build(BuildContext context) {
    final idx = _screenIndexFromUrl();
    final home = idx == null
        ? const _CatalogHome()
        : _SafeScreen(
            label: kScreens[idx].label,
            child: Builder(builder: (ctx) => kScreens[idx].builder(ctx)),
          );
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Locals Only — Screen Catalog',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: home,
    );
  }
}

class _CatalogHome extends StatelessWidget {
  const _CatalogHome();
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<_Entry>>{};
    for (final e in kScreens) {
      groups.putIfAbsent(e.group, () => []).add(e);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Locals Only — Screen Catalog'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          for (final g in groups.entries) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              color: Colors.deepPurple.shade50,
              child: Text(g.key,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            for (final e in g.value)
              ListTile(
                key: ValueKey('screen-${e.group}-${e.label}'),
                title: Text(e.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (ctx) => _SafeScreen(label: e.label, child: e.builder(ctx)),
                  ));
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _SafeScreen extends StatelessWidget {
  final String label;
  final Widget child;
  const _SafeScreen({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return _ErrorBoundary(label: label, child: child);
  }
}

class _ErrorBoundary extends StatefulWidget {
  final String label;
  final Widget child;
  const _ErrorBoundary({required this.label, required this.child});
  @override
  State<_ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<_ErrorBoundary> {
  Object? _error;
  StackTrace? _stack;

  @override
  Widget build(BuildContext context) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _error = details.exception;
            _stack = details.stack;
          });
        }
      });
      return const SizedBox.shrink();
    };
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.label} (error)')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This screen failed to render.\nMost likely cause: it requires Firebase data that is not available in this sandboxed preview.',
                style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              SelectableText(_error.toString()),
              if (_stack != null) ...[
                const SizedBox(height: 12),
                SelectableText(_stack.toString(),
                    style: const TextStyle(fontSize: 10, color: Colors.black54)),
              ],
            ],
          ),
        ),
      );
    }
    return widget.child;
  }
}
