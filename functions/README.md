# Firebase Cloud Functions

This directory contains Firebase Cloud Functions for sending FCM notifications server-side.

## Setup

1. **Install dependencies**:
   ```bash
   cd functions
   npm install
   ```

2. **Deploy functions**:
   ```bash
   firebase deploy --only functions
   ```

## Available Functions

- `sendNotification` - Send notification to a single user
- `sendNotificationToMultipleUsers` - Send notification to multiple users
- `sendNotificationToTopic` - Send notification to a topic
- `sendNotificationToAllUsers` - Send notification to all users of a type
- `onOfferCreated` - Automatic notification when a new offer is created

## Usage from Flutter App

See `cloud_functions_example/README.md` for detailed usage instructions.













