// app/services/auth_service.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:locals_only/models/user_model.dart';

class AuthService extends GetxService {
  UserModel? _currentUser;
  String? _currentToken;

  // Singleton instance
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Initialize service
  Future<AuthService> init() async {
    await initialize();
    return this;
  }

  // Stream controller for auth state changes
  final StreamController<UserModel?> _authStateController =
      StreamController<UserModel?>.broadcast();

  //ApiUserModel Getters
  UserModel? get currentUser => _currentUser;
  String? get currentToken => _currentToken;
  bool get isSignedIn => _currentUser != null && _currentToken != null;
  Stream<UserModel?> get authStateChanges => _authStateController.stream;

  // Initialize service
  Future<void> initialize() async {
    try {
      await _loadStoredAuth();

      // Validate stored token if exists
      if (_currentToken != null) {
        await _validateAndRefreshUser();
      }
    } catch (e) {
      debugPrint('Auth initialization error: $e');
      await _clearAuthData();
    }
  }

  Future<void> signOut() async {
    try {
      await _clearAuthData();
      _currentUser = null;
      _currentToken = null;

      // Notify listeners
      _authStateController.add(null);
    } catch (e) {
      debugPrint('Sign out error: $e');
      rethrow;
    }
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    _validateEmail(email);

    try {} catch (e) {
      rethrow;
    }
  }

  // Change Password with Code
  Future<void> changePasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _validateEmail(email);
    _validatePassword(newPassword);

    try {} catch (e) {
      rethrow;
    }
  }

  // Update Profile
  Future<UserModel> updateProfile({
    String? name,
    String? firstName,
    String? lastName,
    String? email,
    String? description,
    String? url,
  }) async {
    if (_currentToken == null) {}

    try {
      final updateData = <String, dynamic>{};

      if (name != null) updateData['name'] = name.trim();
      if (firstName != null) updateData['first_name'] = firstName.trim();
      if (lastName != null) updateData['last_name'] = lastName.trim();
      // if (email != null) {
      //   _validateEmail(email);
      //   updateData['email'] = email.trim();

      return _currentUser!;
    } catch (e) {
      rethrow;
    }
  }

  Future updateUserProfileDetails({
    final Map<String, dynamic>? updateData,
  }) async {
    try {
      return _currentUser!;
    } catch (e) {
      print(e);
      rethrow;
    }
  }

  // Refresh user data
  Future<UserModel?> refreshUser() async {
    if (_currentToken == null) return null;

    return null;
  }

  // Validate stored token and refresh user
  Future<void> _validateAndRefreshUser() async {
    if (_currentToken == null) return;

    try {
      await refreshUser();
    } catch (e) {
      debugPrint('Token validation failed: $e');
      await _clearAuthData();
      _currentUser = null;
      _currentToken = null;
      _authStateController.add(null);
    }
  }

  // Load stored authentication data
  Future<void> _loadStoredAuth() async {
    try {} catch (e) {
      debugPrint('Error loading stored auth: $e');
    }
  }

  // Clear authentication data
  Future<void> _clearAuthData() async {
    try {} catch (e) {
      debugPrint('Error clearing auth data: $e');
    }
  }

  // Validation methods
  void _validateEmail(String email) {}

  void _validatePassword(String password) {}

  // Dispose
  void dispose() {
    _authStateController.close();
  }
}

// Enhanced AuthValidator for REST API
class AuthValidator {
  static String? validateUsernameOrEmail(String? val, bool isEmail) {
    if (val == null || val.trim().isEmpty) {
      return '${isEmail ? 'Email' : 'Username'} is required';
    }

    final value = val.trim();

    // Email regex
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

    // Username regex (letters, numbers, underscores, 3-20 chars for example)
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');

    if (!emailRegex.hasMatch(value) && !usernameRegex.hasMatch(value)) {
      return 'Enter a valid email or username';
    }

    return null;
  }

  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Password is required';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters long';
    }

    return null;
  }

  static String? validateConfirmPassword(
    String? password,
    String? confirmPassword,
  ) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Please confirm your password';
    }

    if (password != confirmPassword) {
      return 'Passwords do not match';
    }

    return null;
  }

  static String? validateName(String? name, String fieldName) {
    if (name == null || name.trim().isEmpty) {
      return '$fieldName is required';
    }

    if (name.trim().length < 2) {
      return '$fieldName must be at least 2 characters long';
    }

    if (name.trim().length > 30) {
      return '$fieldName must be less than 30 characters';
    }

    if (!RegExp(r"^[a-zA-Z\s\-']+$").hasMatch(name.trim())) {
      return '$fieldName can only contain letters, spaces, hyphens, and apostrophes';
    }

    return null;
  }

  static String? validatePhone(String? phone) {
    if (phone == null || phone.trim().isEmpty) {
      return 'Phone number is required';
    }

    final digitsOnly = phone.replaceAll(RegExp(r'[^\d]'), '');

    if (digitsOnly.length < 10) {
      return 'Please enter a valid phone number with at least 10 digits';
    }

    if (digitsOnly.length > 15) {
      return 'Phone number is too long (maximum 15 digits)';
    }

    return null;
  }
}
