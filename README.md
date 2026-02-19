# Locals Only

**Locals Only** is a location-based mobile application that connects local businesses with customers. Business owners can create and manage special offers and deals, while customers can search and discover the latest offers in their area on an interactive map.

## Features

### Business Users
- 📝 Create and manage offers
- 📊 Real-time analytics and statistics
- 📍 Location-based services
- 🔔 Send push notifications
- 👤 Profile management and editing
- 📄 Document upload and verification

### Customer Users
- 🔍 Search and filter offers
- 🗺️ View offers on map
- 📍 Distance-based sorting
- 👤 Profile management
- 🔔 Receive notifications

## Tech Stack

- **Framework**: Flutter 3.9.0+
- **State Management**: GetX
- **Backend**: Firebase (Authentication, Firestore, Storage, Cloud Messaging)
- **Maps**: Google Maps
- **Location Services**: Geolocator, Geocoding
- **Language**: Dart

## Prerequisites

Before you begin, ensure you have the following tools installed:

- **Flutter SDK** (3.9.0 or higher)
- **Dart SDK** (comes with Flutter)
- **Android Studio** or **VS Code** (optional)
- **Xcode** (for iOS development, macOS only)
- **Git**
- **Firebase Account**

## Flutter Environment Setup

### 1. Install Flutter

#### macOS
```bash
# Install using Homebrew
brew install --cask flutter

# Or install manually
cd ~/development
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"
```

#### Windows
1. Download Flutter SDK from [Flutter official website](https://flutter.dev/docs/get-started/install/windows)
2. Extract the zip file and place it in your desired location
3. Add Flutter bin directory to your PATH environment variable

#### Linux
```bash
cd ~/development
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"
```

### 2. Verify Flutter Installation

```bash
flutter doctor
```

Make sure all required checks pass:
- ✅ Flutter (Channel stable)
- ✅ Android toolchain
- ✅ Xcode (for iOS development)
- ✅ Chrome (for web development)
- ✅ Android Studio / VS Code
- ✅ Connected device

### 3. Android Setup

1. **Install Android Studio**
   - Download from [Android Studio](https://developer.android.com/studio)
   - Install Android SDK, Android SDK Platform-Tools, and Android Emulator

2. **Accept Android Licenses**
   ```bash
   flutter doctor --android-licenses
   ```

3. **Create Android Emulator** (Optional)
   - Android Studio > Tools > Device Manager > Create Device

### 4. iOS Setup (macOS only)

1. **Install Xcode**
   ```bash
   xcode-select --install
   ```

2. **Install CocoaPods**
   ```bash
   sudo gem install cocoapods
   ```

3. **Accept Xcode License**
   ```bash
   sudo xcodebuild -license accept
   ```

## Project Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd locals_only
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Firebase Configuration

#### Create Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project
3. Add Android and iOS apps

#### Android Configuration
1. Add Android app in Firebase Console
   - Package name: `com.example.locals_only`
2. Download `google-services.json` file
3. Place the file in `android/app/google-services.json`

#### iOS Configuration
1. Add iOS app in Firebase Console
   - Bundle ID: Use your project's bundle ID
2. Download `GoogleService-Info.plist` file
3. Place the file in `ios/Runner/GoogleService-Info.plist`

#### Firebase CLI Setup (Optional)
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize project (skip if already done)
firebase init
```

### 4. Google Maps API Key Setup

#### Android
1. Open `android/app/src/main/AndroidManifest.xml`
2. Add the following meta-data:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
```

#### iOS
1. Open `ios/Runner/AppDelegate.swift`
2. Add `GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")`

## Running the App

### Run in Development Mode

```bash
# Check connected devices
flutter devices

# Run the app
flutter run

# Run on specific device
flutter run -d <device-id>
```

### Run in Release Mode

```bash
# Android
flutter run --release

# iOS
flutter run --release
```

### Run in Profile Mode (for performance analysis)

```bash
flutter run --profile
```

## Building

### Build Android APK

```bash
# Build release APK
flutter build apk --release

# Build split APKs by architecture (optimized size)
flutter build apk --release --split-per-abi

# Built APK location
# build/app/outputs/flutter-apk/app-release.apk
```

### Build Android App Bundle (for Play Store)

```bash
flutter build appbundle --release

# Built AAB location
# build/app/outputs/bundle/release/app-release.aab
```

### Build iOS (macOS only)

```bash
# Build iOS
flutter build ios --release

# Build IPA
flutter build ipa --release
```

## Project Structure

```
lib/
├── consts/           # Constants (colors, assets, etc.)
├── controllers/      # GetX controllers
├── models/           # Data models
├── screens/          # Screen widgets
│   ├── auth/         # Authentication screens
│   ├── Business/     # Business user screens
│   └── customer/     # Customer user screens
├── services/         # Service classes
└── widgets/          # Reusable widgets
```

## Key Dependencies

- `get: ^4.7.2` - State management and routing
- `firebase_core: ^3.9.0` - Firebase core
- `firebase_auth: ^5.3.4` - Authentication
- `cloud_firestore: ^5.5.0` - Database
- `firebase_storage: ^12.3.6` - File storage
- `firebase_messaging: ^15.2.10` - Push notifications
- `geolocator: ^12.0.0` - Location services
- `google_maps_flutter: ^2.5.0` - Maps
- `fl_chart: ^1.1.1` - Charts
- `qr_flutter: ^4.1.0` - QR codes

## Troubleshooting

### Build Errors
```bash
# Clean Flutter
flutter clean
flutter pub get

# Reinstall pods (iOS)
cd ios
pod deintegrate
pod install
cd ..
```

### Firebase Connection Errors
- Verify `google-services.json` and `GoogleService-Info.plist` files are in correct locations
- Ensure package name/bundle ID matches Firebase project

### Location Permission Errors
- Android: Check that location permissions are in `AndroidManifest.xml`
- iOS: Check that location usage descriptions are in `Info.plist`

## Additional Resources

- [Flutter Official Documentation](https://flutter.dev/docs)
- [GetX Documentation](https://pub.dev/packages/get)
- [Firebase Flutter Documentation](https://firebase.flutter.dev/)
- [Google Maps Flutter Plugin](https://pub.dev/packages/google_maps_flutter)

## License

This project is private and not open for public use.

## Contributing

This project is currently private and not accepting external contributions.
