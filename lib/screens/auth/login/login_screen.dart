import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/consts/colors.dart';
import 'package:locals_only/screens/auth/Registration/Registration_screen.dart';
import 'package:locals_only/screens/message/message_screen.dart';
import 'package:locals_only/screens/Business/home/home_screen.dart';
import 'package:locals_only/services/firebase_service.dart';
import 'package:locals_only/services/navigation_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberPassword = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Validation methods
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  // Login functionality
  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      // Show loading
      Get.dialog(
        Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
          ),
        ),
        barrierDismissible: false,
      );

      try {
        // Sign in with Firebase
        await FirebaseService.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        Get.back(); // Close loading dialog

        print('Login successful, getting user data...');

        // Get user data from Firestore to check status
        final user = FirebaseService.currentUser;
        if (user != null) {
          print('Current user UID: ${user.uid}');

          try {
            final userData = await FirebaseService.getUserFromFirestore(
              user.uid,
            );
            print(
              'User data retrieved: ${userData != null ? 'Found' : 'Not found'}',
            );

            if (userData != null) {
              print('User status: ${userData.status}');
              print('User account type: ${userData.accountType}');

            // Check account type first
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
                // Customer users follow status-based flow
                if (userData.status == 'approved' ||
                    userData.status == 'verified') {
                  // Customer approved/verified - check location and navigate to home screen
                  print(
                    'Customer ${userData.status} - checking location and navigating to home screen',
                  );
                  await NavigationService.navigateToHomeScreen();
                } else if (userData.status == 'pending') {
                  // Navigate to pending screen
                  print('Navigating to pending screen');
                  Get.offAll(
                    () => const MessageScreen(
                      isVerified: false,
                      status: 'pending',
                    ),
                  );
                } else if (userData.status == 'rejected') {
                  // Navigate to rejection screen
                  print('Navigating to rejected screen');
                  Get.offAll(
                    () => const MessageScreen(
                      isVerified: false,
                      status: 'rejected',
                    ),
                  );
                } else {
                  // Unknown status, default to pending
                  print('Unknown status, defaulting to pending');
                  Get.offAll(
                    () => const MessageScreen(
                      isVerified: false,
                      status: 'pending',
                    ),
                  );
                }
              }
            } else {
              // User data not found, assume pending status for new users
              print('User data not found, assuming pending status');
              Get.snackbar('Error', 'Something Wrong, Plz Try again Later');
            }
          } catch (firestoreError) {
            print('Firestore error: $firestoreError');
            // If Firestore fails, assume pending status
            Get.snackbar(
              'Error',
              'Something Wrong, Plz Try again Later',
              backgroundColor: Colors.red,
              colorText: Colors.white,
              snackPosition: SnackPosition.TOP,
            );
          }
        } else {
          print('No current user found');
        }
      } catch (e) {
        Get.back(); // Close loading dialog

        // Show user-friendly error message
        String errorMessage = e.toString();
        String title = 'Login Failed';

        if (errorMessage.contains('No internet connection')) {
          title = 'No Internet Connection';
          errorMessage = 'Please check your internet connection and try again.';
        } else if (errorMessage.contains('Network error')) {
          title = 'Network Error';
          errorMessage = 'Please check your internet connection and try again.';
        } else if (errorMessage.contains('timeout')) {
          title = 'Connection Timeout';
          errorMessage = 'The request timed out. Please try again.';
        } else if (errorMessage.contains('user-not-found')) {
          errorMessage = 'No account found with this email address.';
        } else if (errorMessage.contains('wrong-password')) {
          errorMessage = 'Incorrect password. Please try again.';
        } else if (errorMessage.contains('invalid-email')) {
          errorMessage = 'Please enter a valid email address.';
        } else if (errorMessage.contains('user-disabled')) {
          errorMessage = 'This account has been disabled.';
        } else if (errorMessage.contains('too-many-requests')) {
          errorMessage = 'Too many failed attempts. Please try again later.';
        }

        Get.snackbar(
          title,
          errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
        );
      }
    }
  }

  // Google login functionality
  void _handleGoogleLogin() async {
    // Show loading
    Get.dialog(
      Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Appcolors.softGreen),
        ),
      ),
      barrierDismissible: false,
    );

    try {
      // Sign in with Google
      final userCredential = await FirebaseService.signInWithGoogle();

      Get.back(); // Close loading dialog

      print('Google login successful, getting user data...');

      // Get user data from Firestore to check if user exists
      final user = userCredential.user;
      if (user != null) {
        print('Current user UID: ${user.uid}');
        print('Current user email: ${user.email}');

        try {
          final userData = await FirebaseService.getUserFromFirestore(user.uid);
          print(
            'User data retrieved: ${userData != null ? 'Found' : 'Not found'}',
          );

          if (userData != null) {
            // User data exists - log them in
            print('User status: ${userData.status}');
            print('User account type: ${userData.accountType}');

            // Check account type first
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
              } else if (userData.status == 'approved') {
                // Business users with approved status go to home screen
                print('Business user approved - navigating to home screen');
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
              // Customer users follow status-based flow
              if (userData.status == 'approved' ||
                  userData.status == 'verified') {
                // Customer approved/verified - check location and navigate to home screen
                print(
                  'Customer ${userData.status} - checking location and navigating to home screen',
                );
                await NavigationService.navigateToHomeScreen();
              } else if (userData.status == 'pending') {
                // Navigate to pending screen
                print('Navigating to pending screen');
                Get.offAll(
                  () =>
                      const MessageScreen(isVerified: false, status: 'pending'),
                );
              } else if (userData.status == 'rejected') {
                // Navigate to rejection screen
                print('Navigating to rejected screen');
                Get.offAll(
                  () => const MessageScreen(
                    isVerified: false,
                    status: 'rejected',
                  ),
                );
              } else {
                // Unknown status, default to pending
                print('Unknown status, defaulting to pending');
                Get.offAll(
                  () =>
                      const MessageScreen(isVerified: false, status: 'pending'),
                );
              }
            }
          } else {
            // User data not found - navigate to registration screen with email pre-filled
            print('User data not found, navigating to registration screen');
            Get.offAll(() => RegisterScreen(preFilledEmail: user.email));
          }
        } catch (firestoreError) {
          print('Firestore error: $firestoreError');
          // If Firestore fails, navigate to registration screen
          Get.offAll(() => RegisterScreen(preFilledEmail: user.email));
        }
      } else {
        print('No current user found');
        Get.snackbar(
          'Error',
          'Something went wrong. Please try again.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.back(); // Close loading dialog

      // Show user-friendly error message
      String errorMessage = e.toString();
      String title = 'Google Sign-In Failed';

      if (errorMessage.contains('canceled')) {
        // User canceled - don't show error
        return;
      } else if (errorMessage.contains('network')) {
        title = 'Network Error';
        errorMessage = 'Please check your internet connection and try again.';
      } else if (errorMessage.contains('No internet connection')) {
        title = 'No Internet Connection';
        errorMessage = 'Please check your internet connection and try again.';
      }

      Get.snackbar(
        title,
        errorMessage,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Appcolors.primary,
        child: Column(
          children: [
            // Top Bar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () {
                        Get.back();
                      },
                    ),
                    OutlinedButton(
                      onPressed: () {
                        Get.off(() => const RegisterScreen());
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'Register',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Welcome Text
            // const SizedBox(height: 20),
            const Text(
              'Welcome Back !',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Login to your account and enjoy the deals\nand discounts.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),

            const SizedBox(height: 30),

            // Form Container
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),

                        // Email Field
                        const Text(
                          'Email Address',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          validator: _validateEmail,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'Enter Email Address',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Appcolors.accentTeal,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Password Field
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          validator: _validatePassword,
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Appcolors.accentTeal,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey[400],
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Remember Password & Forget Password
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: Checkbox(
                                    value: _rememberPassword,
                                    onChanged: (value) {
                                      setState(() {
                                        _rememberPassword = value ?? false;
                                      });
                                    },
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'remember password',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () {},
                              child: Text(
                                'Forget password',
                                style: TextStyle(
                                  color: Appcolors.accentPurple,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Appcolors.accentTeal,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'LOGIN',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Divider with text
                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.grey[300])),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                'or login with',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: Colors.grey[300])),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Google Login Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _handleGoogleLogin,
                            icon: Image.asset(
                              'assets/images/Google__G__logo.svg 1.png',
                              height: 24,
                              width: 24,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.g_mobiledata,
                                  color: Colors.white,
                                  size: 24,
                                );
                              },
                            ),
                            label: const Text(
                              'Continue with Google',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Appcolors.darkGray,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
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
