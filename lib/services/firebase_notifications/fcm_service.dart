import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/auth_io.dart';

/// FCM Service for sending push notifications using Firebase Admin SDK
/// 
/// ⚠️ SECURITY WARNING: Service account keys should NEVER be stored in client-side code.
/// This implementation is for development/testing purposes only.
/// 
/// ⚠️ IMPORTANT: This implementation uses googleapis_auth which may not work properly
/// in Flutter due to service account authentication requirements. For production,
/// use Cloud Functions (see cloud_functions_example/ directory) or a backend server.
/// 
/// The recommended approach is to use Firebase Cloud Functions to send notifications
/// server-side, which automatically handles service account authentication securely.
class FCMService {
  static FCMService? _instance;
  static FCMService get instance {
    _instance ??= FCMService._internal();
    return _instance!;
  }

  FCMService._internal();

  // Service account credentials
  // ⚠️ WARNING: In production, these should be stored securely on the server
  static const String _projectId = 'locals-club';
  static const String _privateKey = '''-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQDTisplB9/9mk7W
zwWv5OhPbm+e4Vyz/lTszPvf3ID8gMmSyR+ruC2ZFuAsMJlpBFS3gIPNx+O52Jp+
RcyVYknW711OdNAwlib9suZtOrgLwADWM1Pv13a4TDxdcE1wHa+wikTXVVm0jsex
B/rJrjf4xY3GuVk5G85HE64vk7W9QE7dvElWZV/sHW6UFNfrZcGpxZduVayo7nYC
evtvB/Zw8MjL4PGFANaW6wsCtVJVBbm0HCrtX0od3MyPeMetODomJEnAxi5z5Hyc
EvCwUrewunWVfvc2bhu1VFcbok6GVcQL5UchImgMqINinP+aeYibWtO+G6iDilR5
QpZ3X56XAgMBAAECggEAFXHSF1ssrh/GHZPlBrIU3ssvjj1YUXgskcjXQRgFt2iI
MVTUMhXnVsfxN77sKQTjCwCAhrbcc2BC4R7K9jB9kx1hfxeWbKZ8E2c0YXRSE1bb
1DBl3OrMbTMal3pP+gKjEdQigGsgPzk42HhvnaGx/jUWAe7o3ZeKWhLjqze1H8HF
dvdz8x+d8v8tUMSlfQdT2VLBzStzQCV2yUoyjXSHQF9OJy1W3xJ6ZTfqkqoYusDg
WZdL2iNggDGtx5nUg2E0dyU7mM/PzzcqVHxp6QgGcuPcfiLQHm3MHP14fKK0EDr+
p+lj2VZysSkTI/3vB7vXw0Joml9NF2hryuGcfyzRqQKBgQD9njsyeZcuYKHF0dg/
QURGSEEGQTjbIoffrcXv4XlQdKjoC0V6fFFc0VVmrlQpsCTZ0ILKU1nJGW9lExLa
WoY+vch/IFoHoJmnl3X2K5VXGRUrHZ0FhxIGrInlbaPPdPYqfmfjosXN9sDxD61U
ntzqvtYV8HgyPrEy1CRc8EO/gpQKBgQDVh2Wk7JG7iIlt21lLIs9pWR64QF6NY3zw
XbzFSEJQJpgb5QpcZE2l8TeuU2c7VpuGLeDqe0AjqyO+PQ1ccaXmyrgWe8MLkZTv
hDSkTZ1Mpf5gjDqjGBu5X2c3WXvrefZiMoMCxgjN8LdoGiYMq+DpFyyzpnwdUmKU
vXNrvEABiwKBgQDr78/SXRsvoeXdSiKKdgU1/PHBB9wEwFL224pQZsmc92pKtHGm
SRDH8FYqd/MD9UHTAA8see4FDwx6Uwwu5hgNNjDXUxluDxHivxyWLmV36XWv7pSt
F8LFQq3mKeFCleSME5xCQKMTwIItwA/Xx71oyM2tcabt4bRalmJvFrKRoQKBgQCr
+KYmU9lzPh3g+l5KIzkE0Z/qKP19xfij5frYsL+nqc2r+aWEj8vxr/p2TfnAUppj
UKPqdWVM1NKurqEKKQXCgNYOVZLayF85IDL9eP0M9EuRGp9HJ218uJd6fnlNRybm
I2RcYX5JzmsITrcCUZOMZvu7nIQtYWLABGznAfBSzQKBgBYU/U/oMIv1Gvi5dxNk
LYevuvZoxF2+5UkbrAPE+m8/JXliNWAAy9ILPp++WsviU5eA/hBcB6lyloFLxJos
k3V2MOd5g/zTDOngD+LMpVre/13Znmw/zT6OA5fhvc5k5a/E1wYpYRes/lG9+WXN
GCQNTJCA0mrFw3gGfRny5cJ+
-----END PRIVATE KEY-----''';
  static const String _clientEmail =
      'firebase-adminsdk-fbsvc@locals-club.iam.gserviceaccount.com';

  static const String _fcmSendUri =
      'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';

  AutoRefreshingAuthClient? _authClient;
  final List<String> _scopes = [
    'https://www.googleapis.com/auth/firebase.messaging',
  ];

  /// Initialize the auth client
  Future<void> _initializeAuthClient() async {
    if (_authClient != null) return;

    try {
      final credentials = ServiceAccountCredentials(
        _clientEmail,
        ClientId(_clientEmail, ''),
        _privateKey,
      );

      _authClient = await clientViaServiceAccount(
        credentials,
        _scopes,
      );

      debugPrint('✅ FCM Auth client initialized');
    } catch (e) {
      debugPrint('❌ Error initializing auth client: $e');
      rethrow;
    }
  }

  /// Send notification to a single device token
  Future<bool> sendToToken({
    required String token,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
    String? channelId,
    String? sound,
  }) async {
    try {
      await _initializeAuthClient();
      if (_authClient == null) {
        debugPrint('❌ Auth client not initialized');
        return false;
      }

      // Build notification payload
      final message = {
        'message': {
          'token': token,
          'notification': {
            'title': title,
            'body': body,
            if (imageUrl != null) 'image': imageUrl,
          },
          if (data != null)
            'data': data.map((key, value) => MapEntry(key, value.toString())),
          'android': {
            'priority': 'high',
            'notification': {
              if (channelId != null) 'channel_id': channelId,
              'sound': sound ?? 'default',
              'color': '#B100B1',
              if (imageUrl != null) 'image': imageUrl,
            },
          },
          'apns': {
            'payload': {
              'aps': {
                'sound': sound ?? 'default',
                'badge': 1,
                if (imageUrl != null) 'mutable-content': true,
              },
            },
            if (imageUrl != null)
              'fcm_options': {
                'image': imageUrl,
              },
          },
        },
      };

      // Send notification
      final response = await _authClient!.post(
        Uri.parse(_fcmSendUri),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(message),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Notification sent successfully');
        return true;
      } else {
        debugPrint(
          '❌ Failed to send notification: ${response.statusCode} - ${response.body}',
        );
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error sending notification: $e');
      return false;
    }
  }

  /// Send notification to multiple device tokens
  Future<Map<String, bool>> sendToMultipleTokens({
    required List<String> tokens,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
    String? channelId,
    String? sound,
  }) async {
    final results = <String, bool>{};

    // FCM allows up to 500 tokens per batch, but we'll send individually
    // for simplicity. For better performance, implement batch sending.
    for (final token in tokens) {
      final success = await sendToToken(
        token: token,
        title: title,
        body: body,
        data: data,
        imageUrl: imageUrl,
        channelId: channelId,
        sound: sound,
      );
      results[token] = success;
    }

    return results;
  }

  /// Send notification to a topic
  Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
    String? channelId,
    String? sound,
  }) async {
    try {
      await _initializeAuthClient();
      if (_authClient == null) {
        debugPrint('❌ Auth client not initialized');
        return false;
      }

      // Build notification payload
      final message = {
        'message': {
          'topic': topic,
          'notification': {
            'title': title,
            'body': body,
            if (imageUrl != null) 'image': imageUrl,
          },
          if (data != null)
            'data': data.map((key, value) => MapEntry(key, value.toString())),
          'android': {
            'priority': 'high',
            'notification': {
              if (channelId != null) 'channel_id': channelId,
              'sound': sound ?? 'default',
              'color': '#B100B1',
              if (imageUrl != null) 'image': imageUrl,
            },
          },
          'apns': {
            'payload': {
              'aps': {
                'sound': sound ?? 'default',
                'badge': 1,
                if (imageUrl != null) 'mutable-content': true,
              },
            },
            if (imageUrl != null)
              'fcm_options': {
                'image': imageUrl,
              },
          },
        },
      };

      // Send notification
      final response = await _authClient!.post(
        Uri.parse(_fcmSendUri),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(message),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Topic notification sent successfully');
        return true;
      } else {
        debugPrint(
          '❌ Failed to send topic notification: ${response.statusCode} - ${response.body}',
        );
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error sending topic notification: $e');
      return false;
    }
  }

  /// Dispose the auth client
  void dispose() {
    _authClient?.close();
    _authClient = null;
  }
}
