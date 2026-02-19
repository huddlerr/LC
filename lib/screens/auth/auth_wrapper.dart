import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:locals_only/screens/welcome/welcome.dart';
import 'package:locals_only/screens/Business/home/home_screen.dart';
import 'package:locals_only/screens/message/message_screen.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/services/navigation_service.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    try {
      // Wait a moment for Firebase to initialize
      await Future.delayed(const Duration(milliseconds: 500));

      final User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        print('User is already logged in: ${currentUser.uid}');
        print('User email: ${currentUser.email}');

        // Get user data from Firestore to determine navigation
        try {
          final userData = await FirebaseService.getUserFromFirestore(
            currentUser.uid,
          );

          if (userData != null) {
            print(
              'User data found - Account Type: ${userData.accountType}, Status: ${userData.status}',
            );

            // Navigate based on account type
            if (userData.accountType == 'business') {
              // Check business status before navigating
              if (userData.status == 'pending' || userData.status == 'rejected') {
                // Business users with pending/rejected status go to MessageScreen
                print('Business user with status ${userData.status} - navigating to MessageScreen');
                Get.offAll(
                  () => MessageScreen(
                    isVerified: false,
                    status: userData.status,
                  ),
                );
              } else if (userData.status == 'approved' || userData.status == 'verified') {
                // Business users with approved/verified status go to home screen
                print('Business user ${userData.status} - navigating to home screen');
                Get.offAll(() => const BusinessHomeScreen());
              } else {
                // Unknown status, default to MessageScreen with pending
                print('Unknown business status: ${userData.status}, defaulting to pending');
                Get.offAll(
                  () => const MessageScreen(
                    isVerified: false,
                    status: 'pending',
                  ),
                );
              }
            } else {
              // Customer user - navigate based on status
              print(
                'Customer user - navigating based on status: ${userData.status}',
              );

              if (userData.status == 'approved' ||
                  userData.status == 'verified') {
                print(
                  'Customer ${userData.status} - checking location and navigating to home screen',
                );
                await NavigationService.navigateToHomeScreen();
              } else {
                // Customer with pending/rejected/verified status goes to message screen
                print(
                  'Customer ${userData.status} - navigating to message screen',
                );
                Get.offAll(
                  () => MessageScreen(
                    isVerified: userData.status == 'verified',
                    status: userData.status,
                  ),
                );
              }
            }
          } else {
            print(
              'User data not found in Firestore - navigating to welcome screen',
            );
            Get.offAll(() => const LocalsOnlyWelcomeScreen());
          }
        } catch (e) {
          print('Error getting user data: $e');
          // If we can't get user data, go to welcome screen
          Get.offAll(() => const LocalsOnlyWelcomeScreen());
        }
      } else {
        print('No user logged in - navigating to welcome screen');
        Get.offAll(() => const LocalsOnlyWelcomeScreen());
      }
    } catch (e) {
      print('Error checking auth state: $e');
      // On error, go to welcome screen
      Get.offAll(() => const LocalsOnlyWelcomeScreen());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BFA5)),
              ),
              const SizedBox(height: 20),
              Text(
                'Loading...',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    // This should not be reached as navigation happens in _checkAuthState
    return const Scaffold(body: Center(child: Text('Redirecting...')));
  }
}
