# Gmail API Setup Guide - CAS Portfolio App

**Purpose**: This guide contains ONLY the Gmail/Google Sign-In specific setup. All standard Flutter development steps are omitted.

---

## 1. Google Cloud Console Setup

### 1.1. Create Project & Enable Gmail API

1. **Go to** [Google Cloud Console](https://console.cloud.google.com/)
2. **Create new project** → Name it (e.g., `cas-gmail-app`)
3. **Copy Project ID** - you'll need this
4. **Enable Gmail API**:
   - Go to [API Library](https://console.cloud.google.com/apis/library)
   - Search "Gmail API" → Click "Enable"

### 1.2. Configure OAuth Consent Screen

1. **Go to** [OAuth consent screen](https://console.cloud.google.com/apis/credentials/consent)
2. **Select User Type**:
   - **Internal** (Google Workspace only) OR
   - **External** (public app - requires verification for production)

3. **Fill required fields**:
   - App name: `CAS Portfolio`
   - User support email: Your email
   - Developer contact email: Your email

4. **Add Scopes** (click "Add or Remove Scopes"):
   - `openid`
   - `email`
   - `profile`
   - `https://www.googleapis.com/auth/gmail.readonly` ← **This is the Gmail scope**

5. **Publishing** (choose one):

   **Option A: Testing Mode** (restricted to test users)
   - Click "Save and Continue"
   - Add test users' emails
   - Only these users can sign in
   
   **Option B: Published** (anyone can sign in)
   - Click "Save and Continue"
   - Click "Publish App"
   - Anyone can sign in, but they'll see "This app isn't verified" warning
   - Use this for broader testing without adding each user manually

### 1.3. Create OAuth Credentials

You need credentials for **Android**, **iOS**, and **Web**.

---

#### **Android OAuth Client**

1. **Create Credentials** → OAuth client ID → **Android**
2. **Fill**:
   - Name: `CAS Gmail Android`
   - Package name: `com.example.cas_gmail` (change to your actual package)
   - SHA-1 fingerprint: See below ↓

**Get SHA-1 Fingerprint:**

**For Development (Debug):**
```bash
# macOS/Linux
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android | grep SHA1

# Windows
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

**For Production (Release):**
```bash
keytool -list -v -keystore /path/to/your/release.keystore -alias your-key-alias
# Enter keystore password when prompted
```

> [!IMPORTANT]
> You need **TWO Android OAuth clients**:
> - One with **debug SHA-1** (for development)
> - One with **release SHA-1** (for production)
> 
> For Play Store release, get the SHA-1 from **Play Console → Setup → App Signing** and create another OAuth client with it.

3. **Copy the Client ID** (you don't need it in code, but keep it for reference)

---

#### **iOS OAuth Client**

1. **Create Credentials** → OAuth client ID → **iOS**
2. **Fill**:
   - Name: `CAS Gmail iOS`
   - Bundle ID: `com.example.casGmail` (change to your actual bundle ID)

3. **Copy the iOS Client ID** - format: `123456-abc.apps.googleusercontent.com`
4. **Reverse it** → `com.googleusercontent.apps.123456-abc` (you'll need this reversed version)

---

#### **Web OAuth Client**

> [!NOTE]
> This is auto-created when you set up OAuth consent screen. Find it in Credentials list as "Web client (auto-created by Google Service)".

---

## 2. Required Packages (pubspec.yaml)

Add these Gmail-specific packages:

```yaml
dependencies:
  # Google Auth & Gmail API
  google_sign_in: ^6.2.1
  googleapis: ^13.2.0
  extension_google_sign_in_as_googleapis_auth: ^2.0.12
  
  # Network & Storage (for downloading attachments)
  dio: ^5.4.0
  path_provider: ^2.1.2
  
  # PDF viewing (if you need to view CAS PDFs)
  flutter_cached_pdfview: ^0.4.2
```

---

## 3. Android Configuration

### 3.1. Update Package Name (build.gradle.kts)

**File**: `android/app/build.gradle.kts`

```kotlin
defaultConfig {
    applicationId = "com.yourcompany.cas_gmail"  // ← Change this
    // ... rest stays the same
}
```

> [!CAUTION]
> This `applicationId` **MUST EXACTLY MATCH** the package name you used in Google Cloud Console Android OAuth credentials. Mismatch = sign-in fails!

**That's it for Android!** No manifest changes needed - `google_sign_in` package handles everything.

---

## 4. iOS Configuration

### 4.1. Update Bundle Identifier (Xcode)

1. Open `ios/Runner.xcworkspace` in Xcode
2. Select Runner → Runner target → General
3. Change Bundle Identifier to `com.yourcompany.casGmail`

> [!CAUTION]
> Must match the Bundle ID in Google Cloud Console iOS OAuth credentials!

### 4.2. Add URL Scheme (Info.plist)

**File**: `ios/Runner/Info.plist`

Add this inside the main `<dict>` tag:

```xml
<!-- URL Scheme for Google Sign-In callback -->
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- REPLACE with YOUR reversed iOS Client ID -->
            <string>com.googleusercontent.apps.123456-abc</string>
        </array>
    </dict>
</array>

<!-- Allow querying for Gmail app -->
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>googlegmail</string>
</array>
```

> [!IMPORTANT]
> Replace `com.googleusercontent.apps.123456-abc` with YOUR reversed iOS OAuth Client ID from step 1.3.

### 4.3. Install CocoaPods

```bash
cd ios
pod install
cd ..
```

---

## 5. Code Setup

### 5.1. Initialize Google Sign-In

```dart
import 'package:google_sign_in/google_sign_in.dart';

final GoogleSignIn googleSignIn = GoogleSignIn(
  scopes: [
    'email',
    'https://www.googleapis.com/auth/gmail.readonly',  // ← Gmail scope
  ],
);
```

### 5.2. Sign In Flow

```dart
Future<void> signInWithGoogle() async {
  try {
    final GoogleSignInAccount? account = await googleSignIn.signIn();
    if (account != null) {
      // User signed in successfully
      print('Signed in: ${account.email}');
    }
  } catch (error) {
    print('Sign-in error: $error');
  }
}
```

### 5.3. Access Gmail API

```dart
import 'package:googleapis/gmail/v1.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';

Future<void> fetchEmails() async {
  final httpClient = await googleSignIn.authenticatedClient();
  final gmailApi = GmailApi(httpClient!);
  
  // Fetch messages
  final response = await gmailApi.users.messages.list('me', maxResults: 10);
  print('Found ${response.messages?.length ?? 0} messages');
}
```

---

## 6. Testing

### Development Testing

1. **Run the app**: `flutter run`
2. **Tap "Sign in with Google"**
3. **Expected flow**:
   - Browser/Google Sign-In screen opens
   - Select your test account
   - Grant Gmail permissions
   - Redirected back to app
   - If you see "This app isn't verified" → Click "Advanced" → "Go to app (unsafe)" (normal for testing)

### Common Issues

| Error | Cause | Fix |
|-------|-------|-----|
| `sign_in_failed` | SHA-1 mismatch | Verify SHA-1 in Google Cloud Console matches your keystore |
| `Invalid client` | Package/Bundle ID mismatch | Check `applicationId` (Android) or Bundle ID (iOS) matches OAuth credentials |
| `API not enabled` | Gmail API not enabled | Enable Gmail API in Google Cloud Console |
| `Insufficient permissions` | Missing scope | Add `gmail.readonly` scope to GoogleSignIn initialization |

---

## 7. Production Deployment (Gmail-Specific Only)

This section covers **ONLY** the Gmail/OAuth specific requirements for production. Standard app store submission steps are omitted.

---

### 7.1. Android Production - OAuth Setup

#### Step 1: Create Release Keystore (First Time Only)

```bash
cd android/app
keytool -genkey -v -keystore cas-release.keystore -alias cas-key -keyalg RSA -keysize 2048 -validity 10000
```

> [!IMPORTANT]
> **SAVE THE PASSWORDS!** You'll need them for every release build. Store securely (password manager).

#### Step 2: Get Release SHA-1

```bash
keytool -list -v -keystore android/app/cas-release.keystore -alias cas-key | grep SHA1
# Enter your keystore password when prompted
```

Copy the SHA1 value (format: `A1:B2:C3:...`)

#### Step 3: Create Release OAuth Client

1. **Go to** [Google Cloud Console Credentials](https://console.cloud.google.com/apis/credentials)
2. **Create Credentials** → OAuth client ID → **Android**
3. **Fill**:
   - Name: `CAS Gmail Android - Release`
   - Package name: `com.yourcompany.cas_gmail` (production package name)
   - SHA-1: Paste the SHA-1 from Step 2
4. **Click Create**

#### Step 4: Play Store App Signing SHA-1 (CRITICAL!)

> [!CAUTION]
> **This is the most commonly missed step!** Play Store re-signs your app with their own signing key.

**After first upload to Play Console**:

1. **Go to** Play Console → Your App → **Setup** → **App Signing**
2. **Copy** the **App signing key certificate SHA-1 fingerprint**
3. **Go back to** Google Cloud Console → Credentials
4. **Create ANOTHER Android OAuth client**:
   - Name: `CAS Gmail Android - Play Store`
   - Package name: `com.yourcompany.cas_gmail` (same as before)
   - SHA-1: The **Play App Signing SHA-1** you just copied
5. **Click Create**

**Android OAuth Summary** - You should have **3 Android OAuth clients**:
- ✅ Debug SHA-1 (development)
- ✅ Release SHA-1 (your local release builds)
- ✅ Play App Signing SHA-1 (production builds from Play Store)

---

### 7.2. iOS Production - OAuth Setup

> [!NOTE]
> **Good news!** iOS uses the same OAuth credentials for development and production. No additional setup needed.

The iOS OAuth client you created in section 1.3 works for both debug and release builds.

---

### 7.3. OAuth Verification (Required for Public Apps)

If you selected **External** user type in OAuth consent screen, Google requires verification before removing the "unverified app" warning.

#### When Do You Need Verification?

| Scenario | Verification Required? |
|----------|----------------------|
| **Internal app** (Google Workspace only) | ❌ No |
| **Testing** (< 100 test users) | ❌ No |
| **Public app** on stores | ✅ **YES** |

#### Verification Process

1. **Prepare Required Materials**:

   **a) Privacy Policy**
   - Host it publicly (website, GitHub Pages, etc.)
   - Must explain:
     - What Gmail data you access (emails, attachments)
     - Why you access it (to fetch CAS statements)
     - How it's stored (if cached locally)
     - How users can revoke access
   - Template: [Google's Privacy Policy Requirements](https://support.google.com/cloud/answer/9110914#privacy-policy)

   **b) YouTube Demo Video** (Unlisted or Public)
   - Screen recording showing:
     - User signing in with Google
     - Permission prompt showing Gmail access
     - App fetching emails from Gmail
     - Showing the CAS statement data
   - Duration: 1-3 minutes
   - No audio needed

   **c) Justification Document**
   - Explain why you need `gmail.readonly` scope
   - Example: "Our app helps users view their investment portfolio by automatically fetching CAS (Consolidated Account Statement) PDF reports sent to their Gmail inbox."

2. **Submit for Verification**:

   **a) Update OAuth Consent Screen**:
   - Go to [OAuth Consent Screen](https://console.cloud.google.com/apis/credentials/consent)
   - Click **Edit App**
   - Add **Privacy Policy URL**
   - Add **Terms of Service URL** (if you have one)
   - Save

   **b) Submit Verification Request**:
   - In OAuth Consent Screen → Click **Prepare for Verification**
   - Upload YouTube video link
   - Provide justification for `gmail.readonly` scope
   - Submit

3. **Review Timeline**:
   - **Initial review**: 3-7 business days
   - **If clarifications needed**: 1-2 additional rounds possible
   - **Total time**: 1-3 weeks typically

4. **Common Rejection Reasons**:
   - ❌ Video doesn't clearly show Gmail data being accessed
   - ❌ Privacy policy missing or incomplete
   - ❌ Insufficient justification for Gmail scope
   - ❌ App description doesn't match actual usage

#### Workaround for Testing (Unverified App)

While verification is pending, users will see "This app isn't verified" warning.

**Users can still proceed**:
1. Click "Advanced"
2. Click "Go to [App Name] (unsafe)"
3. Grant permissions

This is acceptable for:
- Internal testing
- Beta testing (TestFlight, Play Internal Testing)
- Small private releases

---

### 7.4. Production Checklist (Gmail-Specific)

Before releasing to production, verify:

#### Google Cloud Console
- [ ] Gmail API is enabled
- [ ] OAuth consent screen is configured
- [ ] Privacy policy URL is added
- [ ] All required OAuth clients are created:
  - [ ] Android Debug (development)
  - [ ] Android Release (local builds)
  - [ ] Android Play Signing (Play Store)
  - [ ] iOS Client
  - [ ] Web Client
- [ ] For public apps: OAuth verification is approved

#### App Configuration
- [ ] Package name (Android) matches OAuth credentials
- [ ] Bundle ID (iOS) matches OAuth credentials
- [ ] iOS Info.plist has correct reversed client ID
- [ ] Gmail scope is in code: `https://www.googleapis.com/auth/gmail.readonly`

#### Testing on Production Build
- [ ] Build release APK/AAB and test locally
- [ ] Google Sign-In works on release build
- [ ] Gmail API access works on release build
- [ ] Test on fresh device (not logged into Google previously)
- [ ] Verify error handling when user denies permissions

#### Post-Release Monitoring
- [ ] Monitor API quota usage: [Google Cloud Console → Quotas](https://console.cloud.google.com/iam-admin/quotas)
- [ ] Check for OAuth errors in app crash reports
- [ ] Monitor user feedback about sign-in issues

---

### 7.5. Production Issues & Solutions

#### Issue: "sign_in_failed" on Play Store Release

**Cause**: Missing Play App Signing SHA-1 OAuth client

**Solution**:
1. Get Play App Signing SHA-1 from Play Console → Setup → App Signing
2. Create new Android OAuth client with this SHA-1
3. Wait 5-10 minutes for changes to propagate
4. Test again

#### Issue: Users See "This app isn't verified"

**Expected** if verification not completed.

**Solutions**:
- **Temporary**: Users can click "Advanced" → "Go to app"
- **Permanent**: Complete OAuth verification process (section 7.3)

#### Issue: "Access blocked: This app's request is invalid"

**Cause**: OAuth consent screen not properly published

**Solution**:
1. Go to OAuth Consent Screen
2. Check "Publishing status"
3. If "Testing", click "Publish App"
4. Confirm publication

#### Issue: Gmail API quota exceeded

**Default quota**: 1 billion units/day (very generous for read-only)

**If exceeded**:
1. Check usage in [Quotas page](https://console.cloud.google.com/iam-admin/quotas)
2. Optimize your code (reduce API calls, implement caching)
3. Request quota increase if legitimately needed

---

### 7.6. OAuth Credentials Quick Reference

After setup, your Google Cloud Console should have:

| Credential Type | Name | Used For | SHA-1/Bundle ID |
|----------------|------|----------|-----------------|
| Android OAuth | Debug | Development | Debug keystore SHA-1 |
| Android OAuth | Release | Local production builds | Release keystore SHA-1 |
| Android OAuth | Play Store | Play Store production | Play App Signing SHA-1 |
| iOS OAuth | iOS Client | All iOS builds | Bundle ID |
| Web OAuth | (Auto-created) | Development | N/A |

**Keep this information documented** for your team and future reference.

---

## Quick Reference

### Essential URLs
- **Google Cloud Console**: https://console.cloud.google.com/
- **OAuth Consent Screen**: https://console.cloud.google.com/apis/credentials/consent
- **Credentials**: https://console.cloud.google.com/apis/credentials
- **Gmail API Docs**: https://developers.google.com/gmail/api

### Key Files Changed
- ✅ `pubspec.yaml` - Added Gmail packages
- ✅ `android/app/build.gradle.kts` - Changed `applicationId`
- ✅ `ios/Runner/Info.plist` - Added URL schemes

### What You DON'T Need to Change
- ❌ `AndroidManifest.xml` - No changes needed
- ❌ Firebase setup - Not required for Gmail API
- ❌ Google Services JSON/Plist - Not required for OAuth

---

**That's it!** Everything else is standard Flutter development.
