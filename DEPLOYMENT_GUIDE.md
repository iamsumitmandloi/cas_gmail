# CAS Gmail App - Complete Deployment Guide

**App Purpose**: Portfolio management application that allows users to view their investment portfolios by fetching CAS (Consolidated Account Statement) reports from Gmail.

**Tech Stack**: Flutter  | Android & iOS | Google Sign-In | Gmail API (Read-Only)

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Google Cloud Console Setup](#2-google-cloud-console-setup)
3. [Development Environment Setup](#3-development-environment-setup)
4. [Platform-Specific Configuration](#4-platform-specific-configuration)
5. [Local Development & Testing](#5-local-development--testing)
6. [Production Deployment](#6-production-deployment)
7. [Security & Best Practices](#7-security--best-practices)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. Prerequisites

### Required Tools

| Tool | Minimum Version | Installation |
|------|----------------|--------------|
| Flutter SDK  | [flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install) |
| Dart SDK | Included with Flutter | - |
| Android Studio | Latest | [developer.android.com/studio](https://developer.android.com/studio) |
| Xcode | Latest (macOS only) | Mac App Store |
| CocoaPods | Latest (macOS only) | `sudo gem install cocoapods` |
| Git | Latest | [git-scm.com](https://git-scm.com/) |

### Required Accounts

- **Google Cloud Console Account** (for OAuth & Gmail API)
- **Google Play Console Account** (for Android deployment, $25 one-time fee)
- **Apple Developer Account** (for iOS deployment, $99/year)

### Verify Installation

```bash
# Check Flutter installation
flutter doctor -v

# Expected output should show:
# ✓ Flutter (3.9.0+)
# ✓ Android toolchain
# ✓ Xcode (macOS only)
# ✓ VS Code or Android Studio
```

---

## 2. Google Cloud Console Setup

### 2.1. Create Google Cloud Project

1. **Go to** [Google Cloud Console](https://console.cloud.google.com/)
2. **Click** "Select a project" → "New Project"
3. **Enter** project details:
   - **Project Name**: `cas-gmail-app` (or your preferred name)
   - **Organization**: Select your organization (if applicable)
4. **Click** "Create"
5. **Wait** for project creation (takes ~30 seconds)
6. **Copy** the **Project ID** - you'll need this later

### 2.2. Enable Gmail API

1. **Navigate to** [API Library](https://console.cloud.google.com/apis/library)
2. **Search for** "Gmail API"
3. **Click** "Gmail API" from results
4. **Click** "Enable"
5. **Wait** for API to be enabled (~10 seconds)

> [!IMPORTANT]
> The Gmail API is free for up to 1 billion quota units per day. Read-only operations consume very few quota units.

### 2.3. Configure OAuth Consent Screen

> [!WARNING]
> This step is **CRITICAL**. Without proper OAuth configuration, users cannot sign in.

1. **Navigate to** [OAuth consent screen](https://console.cloud.google.com/apis/credentials/consent)
2. **Select** User Type:
   - **Internal** (if using Google Workspace - only organization users can access)
   - **External** (for public app - requires verification for publishing)
3. **Click** "Create"

#### App Information

Fill in the following:

| Field | Value | Notes |
|-------|-------|-------|
| **App name** | `CAS Gmail Portfolio` | User-facing name |
| **User support email** | Your email | Must be your email |
| **App logo** | Upload 120x120 PNG | Optional but recommended |
| **Application home page** | Your website URL | Optional |
| **Authorized domains** | Your domain (if any) | Optional for testing |
| **Developer contact email** | Your email | Required |

4. **Click** "Save and Continue"

#### Scopes Configuration

1. **Click** "Add or Remove Scopes"
2. **Search and select** the following scopes:
   - `openid` - Required for Google Sign-In
   - `email` - User email address
   - `profile` - User profile information
   - `https://www.googleapis.com/auth/gmail.readonly` - **Read-only Gmail access**
3. **Click** "Update"
4. **Click** "Save and Continue"

#### Test Users (for Development)

> [!NOTE]
> While in "Testing" mode, only added test users can access the app.

1. **Click** "Add Users"
2. **Enter** email addresses of test users (including your own)
3. **Click** "Save and Continue"
4. **Review** the summary
5. **Click** "Back to Dashboard"

### 2.4. Create OAuth 2.0 Credentials

You need **separate credentials** for Android, iOS, and Web (for development).

#### 2.4.1. Android OAuth Client

1. **Navigate to** [Credentials](https://console.cloud.google.com/apis/credentials)
2. **Click** "Create Credentials" → "OAuth client ID"
3. **Select** Application type: **Android**
4. **Enter** the following:

   - **Name**: `CAS Gmail Android`
   - **Package name**: `com.example.cas_gmail` (change this to your actual package name)
   - **SHA-1 certificate fingerprint**: See instructions below

**Getting SHA-1 Fingerprint:**

For **Debug** builds (development):
```bash
# macOS/Linux
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

# Windows
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

For **Release** builds (production):
```bash
keytool -list -v -keystore /path/to/your/release.keystore -alias your-key-alias
```

5. **Copy** the SHA1 value (format: `A1:B2:C3:D4:...`)
6. **Paste** into the SHA-1 field
7. **Click** "Create"
8. **Copy** the Client ID - you'll need this for Android configuration

> [!TIP]
> You'll need to create **two Android OAuth clients**: one for debug and one for release (different SHA-1 fingerprints).

#### 2.4.2. iOS OAuth Client

1. **Click** "Create Credentials" → "OAuth client ID"
2. **Select** Application type: **iOS**
3. **Enter** the following:

   - **Name**: `CAS Gmail iOS`
   - **Bundle ID**: `com.example.casGmail` (must match your Xcode bundle ID)

4. **Click** "Create"
5. **Copy** the Client ID - format: `XXXXXXX-XXXXXXX.apps.googleusercontent.com`
6. **Download** the configuration file (optional, not needed for this setup)

#### 2.4.3. Web OAuth Client (Optional - for Development)

> [!NOTE]
> This is automatically created when you configure OAuth consent screen. You can find it in the credentials list as "Web client (auto-created by Google Service)".

---

## 3. Development Environment Setup

### 3.1. Clone the Project

```bash
# Clone the repository
git clone <your-repository-url>
cd cas_gmail

# Verify you're in the right directory
ls -la
# Should see: pubspec.yaml, lib/, android/, ios/
```

### 3.2. Install Flutter Dependencies

```bash
# Get all Flutter packages
flutter pub get

# Expected output should show packages being downloaded
```

### Packages Used

The following packages are configured in `pubspec.yaml`:

| Package | Version | Purpose |
|---------|---------|---------|
| `google_sign_in` | ^6.2.1 | Google authentication |
| `googleapis` | ^13.2.0 | Google APIs client library |
| `extension_google_sign_in_as_googleapis_auth` | ^2.0.12 | Auth bridge for googleapis |
| `dio` | ^5.4.0 | HTTP client for API calls |
| `path_provider` | ^2.1.2 | File system access |
| `permission_handler` | ^11.3.0 | Runtime permissions |
| `intl` | ^0.19.0 | Date formatting |
| `flutter_cached_pdfview` | ^0.4.2 | PDF viewing with password support |

> [!IMPORTANT]
> These packages are already configured. **DO NOT** update them without testing thoroughly.

---

## 4. Platform-Specific Configuration

### 4.1. Android Configuration

> [!NOTE]
> **Good news!** Android doesn't require any special manifest changes for Gmail API. Google Sign-In is handled entirely by the `google_sign_in` package.

#### 4.1.1. Update Application ID (Critical for OAuth!)

**File**: `android/app/build.gradle.kts`

The **ONLY** thing you need to change for Gmail integration:

```kotlin
defaultConfig {
    applicationId = "com.yourcompany.cas_gmail"  // Change from com.example to your company
    // ... rest stays the same
}
```

> [!WARNING]
> This `applicationId` **MUST EXACTLY MATCH** the package name you entered when creating Android OAuth credentials in Google Cloud Console. If they don't match, Google Sign-In will fail with "sign_in_failed" error.

**That's it for Android!** Your current `AndroidManifest.xml` already has everything needed (INTERNET permission is already there).

#### 4.1.3. Create Release Signing Configuration

For **production builds**, you need a release keystore.

1. **Generate release keystore**:

```bash
cd android/app
keytool -genkey -v -keystore cas-release.keystore -alias cas-key -keyalg RSA -keysize 2048 -validity 10000
```

Follow prompts and **SAVE THE PASSWORD SECURELY**.

2. **Create** `android/key.properties`:

```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=cas-key
storeFile=cas-release.keystore
```

> [!CAUTION]
> **NEVER commit `key.properties` or `*.keystore` to Git!** Add them to `.gitignore`.

3. **Update** `android/app/build.gradle.kts`:

```kotlin
// Add at the top
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    // ... existing config
    
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
        }
    }
}
```

### 4.2. iOS Configuration

#### 4.2.1. Update Bundle Identifier

1. **Open** `ios/Runner.xcworkspace` in Xcode (NOT `Runner.xcodeproj`)
2. **Select** Runner in project navigator
3. **Select** Runner target
4. **General tab** → Update Bundle Identifier to `com.yourcompany.casGmail`

> [!WARNING]
> This **MUST MATCH** the Bundle ID used in Google Cloud Console iOS OAuth credentials.

#### 4.2.2. Add Google Sign-In URL Scheme (Gmail-Specific!)

**File**: `ios/Runner/Info.plist`

Add **ONLY** these Gmail-specific keys to your existing Info.plist:

```xml
<!-- Add this anywhere inside the main <dict> tag -->

<!-- URL Schemes for Google Sign-In callback -->
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- REPLACE with your iOS OAuth Client ID (reversed) -->
            <string>com.googleusercontent.apps.XXXXXXX-XXXXXXX</string>
        </array>
    </dict>
</array>

<!-- Allow app to check for Gmail app -->
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>googlegmail</string>
</array>
```

> [!IMPORTANT]
> **How to get the reversed Client ID:**
> 1. Copy your iOS OAuth Client ID from Google Cloud Console (format: `123456-abc.apps.googleusercontent.com`)
> 2. Reverse it to: `com.googleusercontent.apps.123456-abc`
> 3. Paste the reversed version in the URL scheme above

#### 4.2.3. Install iOS Dependencies

```bash
cd ios
pod install
cd ..
```

#### 4.2.4. Set Minimum iOS Version

**File**: `ios/Podfile`

```ruby
platform :ios, '12.0'  # Minimum iOS 12
```

### 4.3. Code Configuration

#### 4.3.1. Google Sign-In Initialization

Verify your Google Sign-In initialization in your Dart code:

**File**: `lib/core/auth/google_auth_service.dart` (or wherever you initialize)

```dart
import 'package:google_sign_in/google_sign_in.dart';

final GoogleSignIn _googleSignIn = GoogleSignIn(
  scopes: [
    'email',
    'profile',
    'https://www.googleapis.com/auth/gmail.readonly',
  ],
  // Add these for better error handling
  serverClientId: 'YOUR_WEB_CLIENT_ID', // Optional but recommended
);
```

> [!NOTE]
> The `serverClientId` is the **Web OAuth Client ID** from Google Cloud Console (not Android or iOS client ID).

---

## 5. Local Development & Testing

### 5.1. Development Build Commands

#### Android

```bash
# Run in debug mode on connected device/emulator
flutter run -d android

# Or specify device
flutter devices  # List all devices
flutter run -d <device-id>

# Build debug APK
flutter build apk --debug

# Install and run
adb install build/app/outputs/flutter-apk/app-debug.apk
```

#### iOS

```bash
# Run in debug mode on simulator
flutter run -d "iPhone 15 Pro"

# Run on physical device (requires Apple Developer account)
flutter run -d <device-id>

# Build for iOS
flutter build ios --debug

# Open in Xcode for device installation
open ios/Runner.xcworkspace
```

### 5.2. Development Testing Checklist

- [ ] **Google Sign-In works**
  - Tap "Sign in with Google"
  - Browser opens for authentication
  - Successfully redirected back to app
  - User profile displayed

- [ ] **Gmail API access works**
  - App requests Gmail read permission
  - User grants permission
  - App can fetch email list

- [ ] **PDF viewing works**
  - App can download PDF attachments
  - Can view PDFs in-app
  - Password-protected PDFs prompt for password

- [ ] **Permissions granted**
  - Storage permission (Android)
  - Network access

- [ ] **Error handling**
  - Test with no internet connection
  - Test with invalid credentials
  - Test with denied permissions

### 5.3. Common Development Issues

| Issue | Solution |
|-------|----------|
| **"PlatformException: sign_in_failed"** | Check SHA-1 fingerprint matches in Google Cloud Console |
| **"API not enabled"** | Enable Gmail API in Google Cloud Console |
| **"Invalid client"** | Verify package name/bundle ID matches OAuth credentials |
| **OAuth consent screen shows "This app isn't verified"** | Normal for testing - click "Advanced" → "Go to app (unsafe)" |
| **iOS build fails** | Run `cd ios && pod install` |
| **Android build fails** | Run `flutter clean && flutter pub get` |

---

## 6. Production Deployment

### 6.1. Pre-Deployment Checklist

- [ ] **Update app version** in `pubspec.yaml`:
  ```yaml
  version: 1.0.0+1  # Increment for each release
  ```

- [ ] **Update package/bundle identifiers** to production values (no `com.example`)

- [ ] **Generate production SHA-1** and add to Google Cloud Console

- [ ] **Create release signing keys** (done in section 4.1.3)

- [ ] **Test on physical devices** (both Android and iOS)

- [ ] **Verify Gmail API quota** (should be sufficient for production)

- [ ] **Add privacy policy URL** (required for OAuth)

- [ ] **Prepare app store assets**:
  - App icon (1024x1024 for iOS, various sizes for Android)
  - Screenshots (phones & tablets)
  - App description
  - Feature graphic (Android)

### 6.2. Android Production Deployment

#### 6.2.1. Build Release APK/AAB

```bash
# Build App Bundle (recommended for Google Play)
flutter build appbundle --release

# Or build APK
flutter build apk --release --split-per-abi
```

Output locations:
- **App Bundle**: `build/app/outputs/bundle/release/app-release.aab`
- **APK**: `build/app/outputs/flutter-apk/app-release.apk`

#### 6.2.2. Google Play Console Setup

1. **Create app** in [Google Play Console](https://play.google.com/console)
2. **Fill app details**:
   - App name: "CAS Portfolio Manager"
   - Default language
   - App or game: App
   - Free or paid: (Your choice)

3. **Set up store listing**:
   - Short description (80 chars)
   - Full description (4000 chars)
   - Screenshots (min 2, max 8)
   - App icon (512x512 PNG)
   - Feature graphic (1024x500 PNG)
   - App category: Finance
   - Privacy policy URL

4. **Content rating**:
   - Complete questionnaire
   - Submit for rating

5. **Pricing & distribution**:
   - Select countries
   - Set pricing

6. **Create release**:
   - Production → Create new release
   - Upload app-release.aab
   - Release name: "1.0.0"
   - Release notes
   - Review and rollout

> [!IMPORTANT]
> **Add production SHA-1 to Google Cloud Console** before releasing:
> 1. Get SHA-1 from Play Console → Setup → App signing
> 2. Add to Google Cloud Console → Credentials → Android OAuth client

#### 6.2.3. OAuth Verification (External Apps)

For public release with Gmail API access:

1. **Complete OAuth verification**: [OAuth App Verification](https://support.google.com/cloud/answer/9110914)
2. **Prepare documentation**:
   - Privacy policy
   - Terms of service
   - YouTube demo video showing Gmail API usage
   - Justification for Gmail API scopes

3. **Submit for review** (takes 3-7 days)

> [!WARNING]
> Without verification, users will see "This app isn't verified" warning. For internal/testing use, add users as test users in OAuth consent screen.

### 6.3. iOS Production Deployment

#### 6.3.1. Apple Developer Account Setup

1. **Enroll** in [Apple Developer Program](https://developer.apple.com/programs/) ($99/year)
2. **Wait** for enrollment approval (~24-48 hours)

#### 6.3.2. App Store Connect Setup

1. **Create app** in [App Store Connect](https://appstoreconnect.apple.com/)
2. **Fill app information**:
   - Bundle ID: `com.yourcompany.casGmail`
   - SKU: Unique identifier
   - Primary language

3. **Set up app details**:
   - Name: "CAS Portfolio Manager"
   - Subtitle (30 chars)
   - Description (4000 chars)
   - Keywords
   - Screenshots (required for all supported devices)
   - App icon (1024x1024 PNG)
   - Privacy policy URL

4. **App privacy details**:
   - Data collection practices
   - Gmail data usage justification

#### 6.3.3. Build and Upload

1. **Open Xcode**: `open ios/Runner.xcworkspace`

2. **Select target device**: "Any iOS Device (arm64)"

3. **Set signing**:
   - Select Runner target
   - Signing & Capabilities
   - Team: Select your Apple Developer account
   - Automatic signing

4. **Archive build**:
   - Product → Archive
   - Wait for build to complete

5. **Upload to App Store**:
   - Validate (checks for errors)
   - Upload
   - Wait for processing (~10-30 minutes)

Or use command line:

```bash
# Build for release
flutter build ios --release

# Open Xcode
open ios/Runner.xcworkspace

# Then archive and upload via Xcode
```

#### 6.3.4. Submit for Review

1. **Select build** in App Store Connect
2. **Add app review information**:
   - Contact info
   - Demo account (if required)
   - Notes about Gmail API usage

3. **Submit for review**

Review time: 24-48 hours typically

### 6.4. Post-Deployment

- [ ] **Monitor crash reports**:
  - Google Play Console → Quality → Android vitals
  - App Store Connect → TestFlight → Crashes

- [ ] **Check API usage**:
  - Google Cloud Console → APIs & Services → Dashboard
  - Monitor quota usage

- [ ] **Review user feedback**

- [ ] **Plan updates** based on user feedback

---

## 7. Security & Best Practices

### 7.1. Security Checklist

- [ ] **Never commit secrets to Git**:
  ```gitignore
  # Add to .gitignore
  android/key.properties
  android/app/*.keystore
  android/app/*.jks
  ios/Runner/GoogleService-Info.plist
  .env
  ```

- [ ] **Use environment variables** for sensitive config

- [ ] **Implement OAuth 2.0 properly**:
  - Use PKCE (Proof Key for Code Exchange)
  - Validate tokens on backend (when implemented)

- [ ] **Minimal API scopes**: Only request `gmail.readonly` (already configured)

- [ ] **Handle token refresh**: Implement automatic token refresh

- [ ] **Secure local storage**: For any cached data, use encrypted storage

### 7.2. Gmail API Best Practices

- [ ] **Request minimum data**: Only fetch necessary email metadata
- [ ] **Implement pagination**: Don't fetch all emails at once
- [ ] **Cache responses**: Reduce API calls
- [ ] **Handle rate limits**: Implement exponential backoff
- [ ] **Respect quota**: Monitor usage in Google Cloud Console

### 7.3. Privacy Compliance

- [ ] **Create privacy policy** covering:
  - What data is accessed (Gmail messages)
  - How data is used (portfolio viewing only)
  - How data is stored (if local caching)
  - Third-party services (Google APIs)

- [ ] **Display privacy policy** in app and stores

- [ ] **Implement data deletion**: Allow users to revoke access

---

## 8. Troubleshooting

### 8.1. Google Sign-In Issues

#### Error: "sign_in_failed"

**Cause**: SHA-1 fingerprint mismatch

**Solution**:
1. Get current SHA-1:
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android | grep SHA1
   ```
2. Update in Google Cloud Console → Credentials → Android OAuth client

#### Error: "Invalid client"

**Cause**: Package name/Bundle ID mismatch

**Solution**:
1. Verify `applicationId` in `android/app/build.gradle.kts`
2. Verify Bundle ID in Xcode
3. Ensure they match credentials in Google Cloud Console

#### iOS: "Error -8"

**Cause**: Missing URL scheme in Info.plist

**Solution**:
1. Add reversed client ID to `CFBundleURLSchemes` in Info.plist
2. Format: `com.googleusercontent.apps.XXXXXXX`

### 8.2. Gmail API Issues

#### Error: "Gmail API has not been used"

**Cause**: API not enabled

**Solution**:
1. Go to [API Library](https://console.cloud.google.com/apis/library)
2. Search "Gmail API"
3. Click "Enable"

#### Error: "Insufficient permissions"

**Cause**: Missing OAuth scope

**Solution**:
1. Verify scope in `GoogleSignIn` initialization:
   ```dart
   scopes: ['https://www.googleapis.com/auth/gmail.readonly']
   ```
2. Sign out and sign in again to re-request permissions

#### Error: "Quota exceeded"

**Cause**: Hit daily quota limit

**Solution**:
1. Check quota in [Google Cloud Console → IAM & Admin → Quotas](https://console.cloud.google.com/iam-admin/quotas)
2. Optimize API calls (use pagination, caching)
3. Request quota increase if needed

### 8.3. Build Issues

#### Android: "Execution failed for task ':app:processReleaseResources'"

**Solution**:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter build apk --release
```

#### iOS: "Podfile out of date"

**Solution**:
```bash
cd ios
pod install --repo-update
cd ..
flutter clean
flutter pub get
```

#### "Version solving failed"

**Solution**:
```bash
flutter clean
rm pubspec.lock
flutter pub get
```

### 8.4. Production Issues

#### Users see "This app isn't verified"

**Expected** during development. For production:
1. Complete OAuth verification process
2. Or add users as test users in OAuth consent screen

#### App rejected from stores

**Common reasons**:
- Missing privacy policy
- Insufficient screenshots
- Vague app description
- Gmail API usage not justified

**Solution**: Review rejection reason and update accordingly

---

## Quick Reference

### Essential URLs

| Purpose | URL |
|---------|-----|
| Google Cloud Console | https://console.cloud.google.com/ |
| OAuth Consent Screen | https://console.cloud.google.com/apis/credentials/consent |
| Credentials | https://console.cloud.google.com/apis/credentials |
| Google Play Console | https://play.google.com/console |
| App Store Connect | https://appstoreconnect.apple.com/ |
| Gmail API Docs | https://developers.google.com/gmail/api |

### Key Commands

```bash
# Development
flutter run                          # Run on connected device
flutter run -d android              # Run on Android
flutter run -d ios                   # Run on iOS simulator

# Production Builds
flutter build apk --release          # Android APK
flutter build appbundle --release    # Android App Bundle
flutter build ios --release          # iOS

# Maintenance
flutter clean                        # Clean build artifacts
flutter pub get                      # Get dependencies
flutter doctor -v                    # Check setup
```

### Support Contacts

- **Google Cloud Support**: https://cloud.google.com/support
- **Flutter Support**: https://flutter.dev/community
- **Google Play Support**: https://support.google.com/googleplay/android-developer
- **Apple Developer Support**: https://developer.apple.com/support/

---

## Appendix: Environment-Specific Notes

### Development Environment
- Uses **debug keystore** (auto-generated)
- **Test users only** in OAuth consent screen
- Local testing with emulators/simulators

### Staging Environment (Optional)
- Separate Google Cloud project recommended
- Different OAuth credentials
- Test with beta testers via TestFlight/Internal Testing

### Production Environment
- **Production keystore** (manually created)
- **Verified OAuth** (for public apps)
- Released to public via App Stores

---

**Document Version**: 1.0  
**Last Updated**: February 2026  
**Maintained By**: Development Team

For questions or issues, contact your technical lead.
