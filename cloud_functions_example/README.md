# Firebase Cloud Functions for FCM Notifications

This directory contains Firebase Cloud Functions for sending FCM notifications server-side.

## ⚠️ SECURITY WARNING

**Service account keys should NEVER be stored in client-side code.**

This Cloud Functions implementation is the **recommended** way to send notifications in production. The service account credentials are automatically managed by Firebase Admin SDK when deployed to Cloud Functions.

## Setup

1. **Install Firebase CLI** (if not already installed):
   ```bash
   npm install -g firebase-tools
   ```

2. **Login to Firebase**:
   ```bash
   firebase login
   ```

3. **Initialize Firebase Functions** (in your project root):
   ```bash
   firebase init functions
   ```
   - Select your Firebase project
   - Choose JavaScript or TypeScript
   - Install dependencies: Yes

4. **Copy the functions code**:
   - Copy `index.js` to `functions/index.js`
   - Update `package.json` if needed

5. **Install dependencies**:
   ```bash
   cd functions
   npm install
   ```

6. **Deploy functions**:
   ```bash
   firebase deploy --only functions
   ```

## Usage from Flutter App

### Send notification to a single user:

```dart
import 'package:cloud_functions/cloud_functions.dart';

final callable = FirebaseFunctions.instance.httpsCallable('sendNotification');
final result = await callable.call({
  'userId': 'user123',
  'userType': 'customer',
  'title': 'Hello',
  'body': 'World',
  'type': 'offer',
  'data': {'offerId': 'offer123'},
  'imageUrl': 'https://example.com/image.jpg',
  'route': '/customer/offer-details',
});
```

### Send notification to multiple users:

```dart
final callable = FirebaseFunctions.instance.httpsCallable('sendNotificationToMultipleUsers');
final result = await callable.call({
  'userIds': ['user1', 'user2', 'user3'],
  'userType': 'customer',
  'title': 'Hello',
  'body': 'World',
  'type': 'offer',
});
```

### Send notification to a topic:

```dart
final callable = FirebaseFunctions.instance.httpsCallable('sendNotificationToTopic');
final result = await callable.call({
  'topic': 'all_customers',
  'title': 'Hello',
  'body': 'World',
  'type': 'announcement',
});
```

## Updating Flutter App to Use Cloud Functions

To use Cloud Functions instead of client-side FCM service:

1. **Add cloud_functions package** to `pubspec.yaml`:
   ```yaml
   dependencies:
     cloud_functions: ^4.6.6
   ```

2. **Update FCMService** to call Cloud Functions instead of direct FCM API.

3. **Remove service account credentials** from client-side code.

## Automatic Notifications

The `onOfferCreated` function automatically sends notifications when a new offer is created. You can create similar triggers for other events.

## Testing

1. **Test locally**:
   ```bash
   firebase emulators:start --only functions
   ```

2. **Test in production**:
   - Deploy functions
   - Call from your Flutter app
   - Check Firebase Console > Functions for logs

## Cost Considerations

- Cloud Functions have a free tier (2 million invocations/month)
- FCM is free for unlimited messages
- Consider batching notifications to reduce function invocations













