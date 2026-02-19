import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:locals_only/models/user_model.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  static User? get currentUser => _auth.currentUser;

  // Test Firestore connectivity
  // static Future<bool> testFirestoreConnection() async {
  //   try {
  //     print('Testing Firestore connection...');
  //     await _firestore.collection('users').doc('test_user').set({
  //       'test': true,
  //       'timestamp': DateTime.now().toIso8601String(),
  //       'email': 'test@example.com',
  //     });
  //     print('Firestore users collection write test successful');
  //     return true;
  //   } catch (e) {
  //     print('Firestore users collection write test failed: $e');
  //     return false;
  //   }
  // }

  // Create user with email and password
  static Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  // Sign in with email and password
  static Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  // Sign in with Google
  static Future<UserCredential> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignIn googleSignIn = GoogleSignIn();

      // Sign out from any previous Google sign-in session
      await googleSignIn.signOut();

      // Request Google sign-in
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in
        throw 'Google sign-in was canceled';
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      if (e.toString().contains('canceled')) {
        throw 'Google sign-in was canceled';
      }
      throw 'An error occurred during Google sign-in: $e';
    }
  }

  // Sign out
  static Future<void> signOut() async {
    try {
      await _auth.signOut();
      // Don't navigate here - let the calling screen handle navigation
    } catch (e) {
      throw 'Error signing out: $e';
    }
  }

  // Upload image to Firebase Storage
  static Future<String?> uploadImage({
    required File imageFile,
    required String userId,
    required String imageType, // 'id' or 'document'
  }) async {
    try {
      print('Starting image upload for $imageType...');
      final String fileName =
          '${imageType}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage.ref().child('users/$userId/$fileName');
      print('Storage reference created: users/$userId/$fileName');

      final UploadTask uploadTask = ref.putFile(imageFile);
      print('Upload task started...');
      final TaskSnapshot snapshot = await uploadTask;
      print('Upload completed, getting download URL...');
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      print('Download URL obtained: $downloadUrl');

      return downloadUrl;
    } catch (e) {
      print('Image upload error: $e');
      throw 'Error uploading image: $e';
    }
  }

  // Add user data to Firestore
  static Future<void> addUserToFirestore({
    required UserModel userModel,
    String? idImageUrl,
    String? documentImageUrl,
  }) async {
    try {
      print('Preparing user data for Firestore...');
      final userData = userModel.toMap();

      // Add image URLs if provided
      if (idImageUrl != null) {
        userData['idImagePath'] = idImageUrl;
        print('Added ID image URL to user data');
      }
      if (documentImageUrl != null) {
        userData['documentImagePath'] = documentImageUrl;
        print('Added document image URL to user data');
      }

      print('Saving user data to Firestore collection: users/${userModel.uid}');
      await _firestore.collection('users').doc(userModel.uid).set(userData);
      print('User data saved to Firestore successfully');
    } catch (e) {
      print('Firestore error: $e');
      throw 'Error adding user to Firestore: $e';
    }
  }

  // Get user data from Firestore
  static Future<UserModel?> getUserFromFirestore(String uid) async {
    try {
      print('Fetching user data from Firestore for UID: $uid');
      final DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      print('Document exists: ${doc.exists}');

      if (doc.exists) {
        print('Document data: ${doc.data()}');
        final userModel = UserModel.fromMap(doc.data() as Map<String, dynamic>);
        print('UserModel created successfully');
        return userModel;
      } else {
        print('Document does not exist');
        return null;
      }
    } catch (e) {
      print('Error getting user from Firestore: $e');
      throw 'Error getting user from Firestore: $e';
    }
  }

  // Update user status in Firestore
  static Future<void> updateUserStatus({
    required String uid,
    required String status,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'status': status,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw 'Error updating user status: $e';
    }
  }

  // Update user status and documents in Firestore
  static Future<void> updateUserStatusAndDocuments({
    required String uid,
    required String status,
    String? idImageUrl,
    String? documentImageUrl,
  }) async {
    try {
      print('Updating user status and documents for UID: $uid');

      final updateData = <String, dynamic>{
        'status': status,
        'updatedAt': DateTime.now().toIso8601String(),
      };

      if (idImageUrl != null) {
        updateData['idImagePath'] = idImageUrl;
        print('Updated ID image URL: $idImageUrl');
      }

      if (documentImageUrl != null) {
        updateData['documentImagePath'] = documentImageUrl;
        print('Updated document image URL: $documentImageUrl');
      }

      print('Update data: $updateData');

      await _firestore.collection('users').doc(uid).update(updateData);

      print('User status and documents updated successfully');
    } catch (e) {
      print('Error updating user status and documents: $e');
      throw 'Error updating user status and documents: $e';
    }
  }

  // Complete registration for Google-authenticated users (user already exists in Firebase Auth)
  static Future<void> completeGoogleRegistration({
    required String name,
    required String phone,
    required String accountType,
    File? profileImage,
    File? idImage,
    File? documentImage,
    String status = 'pending',
    String? businessLocation,
    double? businessLatitude,
    double? businessLongitude,
    String? businessType,
    String? customerLocation,
    double? customerLatitude,
    double? customerLongitude,
  }) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'No user is currently signed in. Please sign in with Google first.';
      }

      final String userId = currentUser.uid;
      final String email = currentUser.email ?? '';
      print('Completing Google registration for: $email (UID: $userId)');

      // 1. Upload images if provided
      String? profileImageUrl;
      String? idImageUrl;
      String? documentImageUrl;

      try {
        if (profileImage != null) {
          print('Uploading profile image...');
          profileImageUrl = await uploadImage(
            imageFile: profileImage,
            userId: userId,
            imageType: 'profile',
          );
          print('Profile image uploaded: $profileImageUrl');
        } else {
          print('No profile image to upload');
        }
      } catch (e) {
        print('Profile image upload failed: $e');
        throw 'Failed to upload profile image: $e';
      }

      try {
        if (idImage != null) {
          print('Uploading ID image...');
          idImageUrl = await uploadImage(
            imageFile: idImage,
            userId: userId,
            imageType: 'id',
          );
          print('ID image uploaded: $idImageUrl');
        } else {
          print('No ID image to upload');
        }
      } catch (e) {
        print('ID image upload failed: $e');
        throw 'Failed to upload ID image: $e';
      }

      try {
        if (documentImage != null) {
          print('Uploading document image...');
          documentImageUrl = await uploadImage(
            imageFile: documentImage,
            userId: userId,
            imageType: 'document',
          );
          print('Document image uploaded: $documentImageUrl');
        } else {
          print('No document image to upload');
        }
      } catch (e) {
        print('Document image upload failed: $e');
        throw 'Failed to upload document image: $e';
      }

      // 2. Create user model and save to Firestore
      try {
        print('Creating UserModel...');
        final UserModel userModel = UserModel(
          uid: userId,
          name: name,
          email: email,
          phone: phone,
          accountType: accountType,
          status: status,
          createdAt: DateTime.now(),
          profileImagePath: profileImageUrl,
          idImagePath: idImageUrl,
          businessType: businessType,
          documentImagePath: documentImageUrl,
          businessLocation: businessLocation,
          businessLatitude: businessLatitude,
          businessLongitude: businessLongitude,
          customerLocation: customerLocation,
          customerLatitude: customerLatitude,
          customerLongitude: customerLongitude,
          lastLocationChangeAt: accountType == 'customer'
              ? DateTime.now()
              : null,
        );
        print('UserModel created successfully');

        // 3. Add user to Firestore
        print('Adding user to Firestore...');
        await addUserToFirestore(
          userModel: userModel,
          idImageUrl: idImageUrl,
          documentImageUrl: documentImageUrl,
        );
        print('User added to Firestore successfully');
      } catch (e) {
        print('UserModel creation or Firestore save failed: $e');
        throw 'Failed to save user data: $e';
      }
    } catch (e) {
      print('Google registration failed: $e');
      rethrow;
    }
  }

  // Complete registration process
  static Future<void> completeRegistration({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String accountType,
    File? profileImage,
    File? idImage,
    File? documentImage,
    String status = 'pending', // Default to pending, can be overridden
    String? businessLocation,
    double? businessLatitude,
    double? businessLongitude,
    String? businessType,
    String? customerLocation,
    double? customerLatitude,
    double? customerLongitude,
  }) async {
    User? createdUser;
    try {
      print('Starting registration for: $email');

      // Test Firestore connection first
      // // final firestoreConnected = await testFirestoreConnection();
      // if (!firestoreConnected) {
      //   throw 'Unable to connect to Firestore. Please check your internet connection and try again.';
      // }

      // 1. Create user with email and password
      final UserCredential userCredential =
          await createUserWithEmailAndPassword(
            email: email,
            password: password,
          );

      if (userCredential.user == null) {
        throw 'Failed to create user account';
      }

      createdUser = userCredential.user;
      final String userId = createdUser!.uid;
      print('User created successfully with UID: $userId');

      // Wait a moment to ensure user is fully created
      await Future.delayed(const Duration(milliseconds: 500));

      // 2. Upload images if provided
      String? profileImageUrl;
      String? idImageUrl;
      String? documentImageUrl;

      try {
        if (profileImage != null) {
          print('Uploading profile image...');
          profileImageUrl = await uploadImage(
            imageFile: profileImage,
            userId: userId,
            imageType: 'profile',
          );
          print('Profile image uploaded: $profileImageUrl');
        } else {
          print('No profile image to upload');
        }
      } catch (e) {
        print('Profile image upload failed: $e');
        throw 'Failed to upload profile image: $e';
      }

      try {
        if (idImage != null) {
          print('Uploading ID image...');
          idImageUrl = await uploadImage(
            imageFile: idImage,
            userId: userId,
            imageType: 'id',
          );
          print('ID image uploaded: $idImageUrl');
        } else {
          print('No ID image to upload');
        }
      } catch (e) {
        print('ID image upload failed: $e');
        throw 'Failed to upload ID image: $e';
      }

      try {
        if (documentImage != null) {
          print('Uploading document image...');
          documentImageUrl = await uploadImage(
            imageFile: documentImage,
            userId: userId,
            imageType: 'document',
          );
          print('Document image uploaded: $documentImageUrl');
        } else {
          print('No document image to upload');
        }
      } catch (e) {
        print('Document image upload failed: $e');
        throw 'Failed to upload document image: $e';
      }

      // 3. Create user model
      try {
        print('Creating UserModel...');
        final UserModel userModel = UserModel(
          uid: userId,
          name: name,
          email: email,
          phone: phone,
          accountType: accountType,
          status: status, // Use the passed status parameter
          createdAt: DateTime.now(),
          profileImagePath: profileImageUrl,
          idImagePath: idImageUrl,
          businessType: businessType,
          documentImagePath: documentImageUrl,
          businessLocation: businessLocation,
          businessLatitude: businessLatitude,
          businessLongitude: businessLongitude,
          customerLocation: customerLocation,
          customerLatitude: customerLatitude,
          customerLongitude: customerLongitude,
          // Set initial location change timestamp for customers
          lastLocationChangeAt: accountType == 'customer'
              ? DateTime.now()
              : null,
        );
        print('UserModel created successfully');

        // Test UserModel.toMap()
        final userData = userModel.toMap();
        print('UserModel.toMap() result: $userData');

        // 4. Add user to Firestore
        print('Adding user to Firestore...');
        await addUserToFirestore(
          userModel: userModel,
          idImageUrl: idImageUrl,
          documentImageUrl: documentImageUrl,
        );
        print('User added to Firestore successfully');
      } catch (e) {
        print('UserModel creation or Firestore save failed: $e');
        throw 'Failed to save user data: $e';
      }
    } catch (e) {
      print('Registration failed: $e');

      // Handle specific PigeonUserDetails error
      if (e.toString().contains('PigeonUserDetails')) {
        print(
          'PigeonUserDetails error detected - attempting to complete registration manually',
        );

        // If user was created but process failed, try to complete registration manually
        if (createdUser != null) {
          try {
            print(
              'Attempting to complete registration manually for user: ${createdUser.uid}',
            );

            // Create UserModel and save to Firestore
            final UserModel userModel = UserModel(
              uid: createdUser.uid,
              name: name,
              email: email,
              phone: phone,
              accountType: accountType,
              status: status, // Use the passed status parameter
              createdAt: DateTime.now(),
              idImagePath:
                  null, // Images might not have been uploaded due to error
              documentImagePath: null,
            );

            // Save to Firestore
            await addUserToFirestore(
              userModel: userModel,
              idImageUrl: null,
              documentImageUrl: null,
            );

            print('Manual registration completion successful');
            return; // Exit successfully
          } catch (manualError) {
            print('Manual registration completion failed: $manualError');
            // Don't delete user, let them try logging in
          }
        }

        // If manual completion failed or no user created, throw the original error message
        throw 'User registration completed but encountered a technical issue. Please try logging in.';
      }

      // If anything else fails, delete the created user
      if (createdUser != null) {
        try {
          await createdUser.delete();
          print('User deleted after registration failure');
        } catch (deleteError) {
          print('Failed to delete user: $deleteError');
        }
      }
      rethrow;
    }
  }

  // Handle Firebase Auth exceptions
  static String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-not-found':
        return 'No user found for this email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many requests. Try again later.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      default:
        return 'An error occurred: ${e.message}';
    }
  }
}
