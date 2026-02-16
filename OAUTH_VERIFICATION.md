# OAuth Verification Guide - Gmail API

This guide covers the complete OAuth verification process required for public release of apps using Gmail API.

---

## When Do You Need Verification?

| App Type | Verification Required? | User Impact |
|----------|----------------------|-------------|
| **Internal** (Google Workspace only) | ❌ No | No warning, organization users only |
| **Testing** with < 100 test users | ❌ No | No warning for test users |
| **Published** but unverified | ⚠️ Recommended | "This app isn't verified" warning |
| **Public** on app stores | ✅ **Required** | No warning after verification |

---

## Verification Requirements

### 1. Privacy Policy (REQUIRED)

**What to Include**:
- What Gmail data you access (emails, attachments, metadata)
- Why you access it (e.g., "To fetch CAS investment statements")
- How data is used (display to user, local caching, etc.)
- How data is stored (if applicable)
- How users can revoke access (Google account settings)
- Data retention policy
- Contact information

**Hosting**:
- Must be publicly accessible URL
- Options: Your website, GitHub Pages, Google Sites
- Must remain accessible during and after verification

**Template Example**:

```
Privacy Policy for CAS Portfolio App

Data We Access:
We access your Gmail messages and attachments to retrieve Consolidated Account 
Statement (CAS) reports sent to your email by brokers and depositories.

How We Use It:
- Read email subject lines and sender addresses to identify CAS emails
- Download PDF attachments containing CAS statements
- Display portfolio information extracted from these statements
- Data is processed locally on your device

Data Storage:
- Emails are not stored on our servers
- PDF files may be cached temporarily on your device
- You can clear cached data from app settings

Revoking Access:
You can revoke Gmail access at any time:
1. Visit https://myaccount.google.com/permissions
2. Find "CAS Portfolio App"
3. Click "Remove Access"

Contact: privacy@yourcompany.com
```

---

### 2. YouTube Demo Video (REQUIRED)

**Requirements**:
- Duration: 1-3 minutes
- Visibility: Unlisted or Public (not Private)
- Screen recording showing Gmail API usage

**What to Show**:

1. **App Launch** (5 seconds)
   - Show app icon and name clearly

2. **Sign-In Flow** (15 seconds)
   - Tap "Sign in with Google"
   - Google Sign-In screen appears
   - Select account

3. **Permission Screen** (20 seconds)
   - **CRITICAL**: Show the Gmail permission request clearly
   - Must show "Read your email messages and settings" or similar
   - Show your app name requesting permission
   - Click "Allow"

4. **Gmail Data Usage** (30 seconds)
   - Show app accessing Gmail data
   - Display list of emails or fetched data
   - Demonstrate the actual functionality (e.g., showing CAS statements)

5. **Privacy/Revoke Access** (Optional, 10 seconds)
   - Show how users can revoke access

**Recording Tips**:
- Use high resolution (1080p minimum)
- Keep it simple - no fancy editing needed
- No audio required (but add text annotations if helpful)
- Show actual device or emulator screen
- Ensure all text is readable

**Tools**:
- macOS: QuickTime Screen Recording
- Windows: Xbox Game Bar, OBS
- Online: Loom, Screencastify

---

### 3. Scope Justification (REQUIRED)

**What Google Wants to Know**:
- Why does your app need `gmail.readonly` scope?
- What specific Gmail data do you access?
- How does this benefit users?

**Template**:

```
Scope: https://www.googleapis.com/auth/gmail.readonly

Justification:
Our app helps users manage their investment portfolios by automatically 
retrieving Consolidated Account Statement (CAS) reports that are sent 
to their Gmail inbox by brokers and depositories (e.g., CAMS, Karvy).

Specific Usage:
1. Search for emails with specific subject lines (e.g., "CAS Statement")
2. Identify emails from verified senders (e.g., camsonline@camsonline.com)
3. Download PDF attachments containing CAS statements
4. Parse portfolio data from these PDFs for user display

This eliminates manual downloading of CAS reports and provides users 
with an automated, convenient way to track their investments.

Alternative Approach Considered:
We considered asking users to manually upload PDFs, but this creates 
poor user experience and reduces the app's value proposition. Gmail 
integration is essential for our core functionality.
```

---

## Verification Process

### Step 1: Prepare Materials

- [ ] Privacy policy hosted and accessible
- [ ] YouTube demo video uploaded (get URL)
- [ ] Scope justification written
- [ ] App fully functional (no placeholder features)

### Step 2: Update OAuth Consent Screen

1. **Go to** [OAuth Consent Screen](https://console.cloud.google.com/apis/credentials/consent)
2. **Click** "Edit App"
3. **Add URLs**:
   - Privacy Policy URL: `https://yourwebsite.com/privacy`
   - Terms of Service URL (optional): `https://yourwebsite.com/terms`
   - Homepage URL: `https://yourwebsite.com`
4. **Save**

### Step 3: Submit Verification Request

> [!IMPORTANT]
> **Direct Link**: Go to https://console.cloud.google.com/apis/credentials/consent and look for the "PREPARE FOR VERIFICATION" button.

1. **Navigate to OAuth Consent Screen**:
   - URL: https://console.cloud.google.com/apis/credentials/consent
   - Or: Google Cloud Console → APIs & Services → OAuth consent screen

2. **Click "PREPARE FOR VERIFICATION"** button (top right corner)

3. **Fill the Verification Form**:
   - **YouTube video URL**: Paste your demo video URL (must be public or unlisted)
   - **Scope justification for gmail.readonly**: Paste your justification text
   - **Additional information**: Any extra context about your app
   
4. **Click "Submit for Verification"**

5. **Confirmation**: You'll see a message "Verification request submitted" and receive an email confirmation at your developer contact email

### Step 4: Wait for Review

**Timeline**:
- Initial review: 3-7 business days
- If clarifications needed: 1-2 additional rounds
- Total time: 1-3 weeks typically

**You'll receive email updates** at the developer contact email you provided.

---

## Common Rejection Reasons & Fixes

### ❌ "Video doesn't show Gmail data access"

**Fix**: Re-record video ensuring:
- Permission screen clearly shows Gmail scope
- App actually displays Gmail data (emails, attachments)
- Full flow from sign-in to data display is shown

### ❌ "Privacy policy incomplete"

**Fix**: Add missing sections:
- Specific data accessed (emails, attachments)
- How users can revoke access
- Contact information

### ❌ "Insufficient justification for scope"

**Fix**: Be more specific:
- Explain exact use case
- Show why `gmail.readonly` is necessary
- Explain why alternatives won't work

### ❌ "App functionality doesn't match description"

**Fix**: Ensure:
- OAuth consent screen description matches actual app behavior
- App actually uses Gmail API (not just requesting permissions)
- Demo video shows real functionality, not mockups

---

## After Approval

✅ **Verification Complete**:
- "This app isn't verified" warning disappears
- All users can sign in without warning
- Valid for lifetime (unless you change scopes)

**Maintaining Verification**:
- Don't add new sensitive/restricted scopes without re-verification
- Keep privacy policy updated and accessible
- Monitor for any Google policy changes

---

## Alternative: Stay Unverified

**When It's Acceptable**:
- Internal company apps
- Beta testing with known users
- Apps with < 100 users

**User Experience**:
Users see "This app isn't verified" warning → Click "Advanced" → Click "Go to [App Name] (unsafe)"

**Limitations**:
- Creates friction in user onboarding
- Looks unprofessional for public apps
- Some users may not proceed past the warning

---

## Quick Checklist

Before submitting:
- [ ] Privacy policy is live and accessible
- [ ] YouTube video clearly shows Gmail permission and usage
- [ ] Scope justification is detailed and specific
- [ ] OAuth consent screen has all URLs filled
- [ ] App is fully functional (not in development)
- [ ] Test users confirmed app works correctly

---

## Support & Resources

- **OAuth Verification Support**: https://support.google.com/cloud/answer/9110914
- **Privacy Policy Requirements**: https://support.google.com/cloud/answer/9110914#privacy-policy
- **Contact Google Support**: https://cloud.google.com/support

---

**Good luck with your verification!** Most apps get approved within 1-2 weeks if all materials are complete.
