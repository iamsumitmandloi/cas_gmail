# Gmail API Integration for CAS File Extraction — R&D Research Report

> **Prepared for:** National Stock Exchange of India (NSE)  
> **Prepared by:** Flutter Engineering Team — R&D Division  
> **Date:** 11 February 2026  
> **Classification:** Internal — Confidential  
> **Document Version:** v2.0 (Updated — Simplified Scope)

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Objective & Scope](#2-objective--scope)
3. [Technical Feasibility](#3-technical-feasibility)
4. [Google OAuth & Gmail API — Deep Dive](#4-google-oauth--gmail-api--deep-dive)
5. [Licensing, Costs & Commercial Requirements](#5-licensing-costs--commercial-requirements)
6. [Regulatory & Compliance Landscape (India)](#6-regulatory--compliance-landscape-india)
7. [Security Requirements for Financial Institutions](#7-security-requirements-for-financial-institutions)
8. [Technical Architecture (Flutter)](#8-technical-architecture-flutter)
9. [Development Timeline & Effort Estimation](#9-development-timeline--effort-estimation)
10. [Risk Assessment & Mitigation](#10-risk-assessment--mitigation)
11. [Alternative Approaches](#11-alternative-approaches)
12. [Recommendation & Go/No-Go Decision Matrix](#12-recommendation--gono-go-decision-matrix)
13. [Appendices](#13-appendices)

---

## 1. Executive Summary

This document presents a comprehensive research analysis on integrating the **Google Gmail API** within a Flutter-based mobile application to **automatically detect and download Consolidated Account Statements (CAS)** received via email from CAMS/KFintech, and send them to the backend for processing.

> [!NOTE]
> **Simplified Scope:** The app will NOT parse the CAS PDF on-device. It will only download the PDF attachment, prompt the user to enter the password, and upload the file + password to the NSE backend API for processing. The purpose is **solely to display the user's MF portfolio details** — nothing else.
>
> **Current Scale:** The NSE App has **fewer than 1,000 users**. This feature will initially be available to a very small user base, which significantly impacts CASA tiering and costs.

### Key Findings

| Area | Finding | Risk Level |
|------|---------|------------|
| Technical Feasibility | ✅ Fully feasible via Gmail API | Low |
| Gmail API Cost | ✅ **Free** (no per-call charges) | Low |
| OAuth Verification | ⚠️ Mandatory — `gmail.readonly` is a **Restricted Scope** | **Critical** |
| CASA Security Audit (Now, <1K users) | ✅ Likely **Tier 1 or Tier 2** — Free or low cost | **Low** |
| CASA Security Audit (Later, at scale) | ⚠️ Could escalate to Tier 3 — $15K–$75K/year | **High** |
| Google Approval Timeline | ⚠️ 4–12 weeks (can extend to months) | **High** |
| Data Handling Restrictions | 🚫 Cannot use data for credit-worthiness or lending | **Critical** |
| Annual Re-certification | ⚠️ Mandatory every year | **Medium** |
| Development Effort | ~8–10 weeks (simplified — no on-device parsing) | Low |

> [!CAUTION]
> **Google explicitly prohibits** using Gmail API data for "determining credit-worthiness or for lending purposes." If MF portfolio data from CAS is used for any credit-scoring, loan eligibility, or similar purpose, **Google will reject the verification or revoke access**. The use case must be strictly limited to portfolio visibility and tracking for the end user.

---

## 2. Objective & Scope

### 2.1 Objective
Evaluate the feasibility of building a mobile feature (Flutter) that:
1. Authenticates users via Google Sign-In
2. Accesses their Gmail inbox (read-only) via Gmail API
3. Searches for CAS-related emails from CAMS/KFintech
4. Downloads CAS PDF attachments
5. Prompts the user to enter the CAS PDF password
6. Sends the PDF + password to the NSE backend API for processing
7. Displays the parsed portfolio data returned by the backend

> **Note:** All PDF parsing and data extraction happens on the **backend**, not on the mobile device. The app is purely a download + upload bridge.

### 2.2 Scope of This Document
- Technical feasibility and architecture
- Google's licensing, verification requirements, and costs
- Indian regulatory compliance (DPDP Act 2023, SEBI, RBI)
- Security requirements for a financial institution
- Development effort, timeline, and resource estimation
- Risk identification and mitigation strategies
- Alternative approaches comparison

### 2.3 Out of Scope
- CAS PDF parsing logic (handled entirely by backend)
- Backend infrastructure and parsing API design
- UI/UX design specifications

---

## 3. Technical Feasibility

### 3.1 How Apps Like CRED/Kuvera Do It

Apps like **CRED**, **Kuvera**, **INDmoney**, and **Groww** use the following flow:

```
┌─────────────────────────┐
│   User taps "Import     │
│   from Gmail"           │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Google OAuth Consent  │
│   Screen displayed      │
│   (gmail.readonly)      │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   App receives OAuth    │
│   Access Token          │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Gmail API: Search     │
│   for CAS emails        │
│   q: "from:cams OR      │
│   kfintech subject:CAS" │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Download PDF          │
│   attachment via        │
│   messages.attachments   │
│   .get()                │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Ask user to enter     │
│   CAS PDF password      │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Upload PDF + password │
│   to NSE Backend API    │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Backend parses PDF,   │
│   returns portfolio     │
│   data as JSON          │
└──────────┬──────────────┘
           │
           ▼
┌─────────────────────────┐
│   Display portfolio     │
│   data in app           │
└─────────────────────────┘
```

### 3.2 Gmail API Methods We Need

| API Method | Purpose | Quota Units |
|:-----------|:--------|:------------|
| `messages.list` | Search for CAS emails using query filters | 5 units |
| `messages.get` | Retrieve message metadata + body | 5 units |
| `messages.attachments.get` | Download PDF attachment | 5 units |

### 3.3 Required OAuth Scope

```
https://www.googleapis.com/auth/gmail.readonly
```

> [!IMPORTANT]
> `gmail.readonly` is classified as a **Restricted Scope** by Google. This is the most heavily regulated category and triggers the **full verification pipeline** including third-party security assessment.

---

## 4. Google OAuth & Gmail API — Deep Dive

### 4.1 OAuth Scope Classification

Google classifies OAuth scopes into three tiers:

| Tier | Verification Required | Security Assessment | Examples |
|:-----|:---------------------|:-------------------|:---------|
| **Non-Sensitive** | Optional (brand only) | No | `openid`, `email`, `profile` |
| **Sensitive** | Yes | No | Calendar, Contacts |
| **Restricted** | Yes + Enhanced Review | **Yes (CASA Audit)** | **Gmail**, Drive, Chat |

**ALL Gmail API scopes are Restricted:**
- `gmail.readonly` — Read all messages and attachments
- `gmail.metadata` — Read message metadata/headers
- `gmail.modify` — Read, send, and modify messages
- `gmail.compose` — Create drafts and send
- `gmail.insert` — Insert messages
- `gmail.settings.basic` — Manage settings
- `gmail.settings.sharing` — Manage sharing settings
- `https://mail.google.com/` — Full access (includes IMAP/SMTP/POP3)

### 4.2 Google's Approved Use Cases for Gmail API

Google explicitly lists the **only** approved use cases:

| # | Approved Use Case | Our Fit |
|:--|:------------------|:--------|
| 1 | Built-in/web email clients (compose, send, read) | ❌ No |
| 2 | Applications that automatically backup email | ❌ No |
| 3 | Apps that enhance email for **productivity** (CRM, mail merge, AI summaries) | ⚠️ Partial |
| 4 | Apps using email info for **reporting/monitoring** for user benefit (travel itineraries, flight/package tracking) | ✅ **Best Fit** |

> [!NOTE]
> **Our use case aligns with Category 4** — "Applications that use information from emails to provide reporting or monitoring services for the benefit of users." We extract CAS data to show the user their own mutual fund portfolio, which is analogous to tracking financial statements. However, Google's interpretation is subjective and we must frame the justification carefully.

### 4.3 Google's Explicitly Prohibited Uses

| # | Prohibited Use | Impact on NSE |
|:--|:---------------|:--------------|
| 1 | Transferring/selling user data to third parties | Must not share email data with partners |
| 2 | Using data for serving ads (retargeting, personalized) | N/A for NSE |
| 3 | **Using data to determine credit-worthiness or for lending** | ⚠️ **Critical — cannot use CAS data for loan/credit decisions** |
| 4 | Using data to train/improve ML/AI models (beyond personalized) | Cannot feed into generalized models |

> [!CAUTION]
> **Prohibition #3 is the most critical for NSE.** If the CAS portfolio data is used anywhere in the pipeline for credit scoring, loan eligibility, margin calculations, or shared with lending partners — Google will **reject verification or revoke access**. The data must be used ONLY for the user's own portfolio visibility.

### 4.4 Limited Use Policy Requirements

All data obtained through Gmail API must comply with:

1. **Use Limitation** — Data must only be used for user-facing features prominent in the app's UI
2. **Transfer Prohibition** — No transfers to third parties (with limited exceptions for security/legal)
3. **Human Read Prohibition** — No humans may read the email data unless:
   - User gives explicit affirmative agreement to view specific messages
   - Necessary for security investigation
   - Required by law
   - Data is aggregated and anonymized for internal operations
4. **Employee Compliance** — All employees, agents, contractors, and successors must comply

### 4.5 OAuth Verification Process — Complete Pipeline

```mermaid
graph TD
    A[Configure Google Cloud Project] --> B[Set up OAuth Consent Screen]
    B --> C[Submit for Brand Verification]
    C --> D{Scope Type?}
    D -->|Non-Sensitive| E[Brand Verification Only<br/>1-2 weeks]
    D -->|Sensitive| F[Full Verification<br/>+ Demo Video<br/>3-6 weeks]
    D -->|Restricted| G[Full Verification<br/>+ Demo Video<br/>+ Scope Justification<br/>4-8 weeks]
    G --> H[Google Trust & Safety Review]
    H --> I{Approved?}
    I -->|No| J[Rejection / Request Changes]
    J --> G
    I -->|Yes| K[CASA Security Assessment<br/>Initiated by Google]
    K --> L[Select Authorized<br/>Security Assessor]
    L --> M[Assessor Conducts<br/>Security Audit<br/>3-6 weeks]
    M --> N{Pass?}
    N -->|No| O[Remediate Vulnerabilities]
    O --> M
    N -->|Yes| P[Letter of Validation<br/>LOV Issued]
    P --> Q[✅ Production Access Granted]
    Q --> R[Annual Re-certification<br/>Required Every Year]
    R --> K
```

#### Verification Requirements Checklist:

| # | Requirement | Description |
|:--|:-----------|:------------|
| 1 | **Brand Verification** | Verified domain ownership, privacy policy URL, ToS URL, app homepage |
| 2 | **Scope Justification** | Detailed written justification for why `gmail.readonly` is needed and narrower scopes won't work |
| 3 | **Demo Video** | End-to-end video showing OAuth flow, consent screen, and how the app uses the data |
| 4 | **Privacy Policy** | Must explicitly cover Gmail data handling, storage, deletion |
| 5 | **CASA Security Assessment** | Third-party security audit (see Section 5) |
| 6 | **Annual Re-certification** | Must pass assessment every year |

---

## 5. Licensing, Costs & Commercial Requirements

### 5.1 Gmail API Pricing

| Item | Cost |
|:-----|:-----|
| Gmail API calls | **Free** — No per-call charges |
| Google Cloud Project | **Free** — No cost for project creation |
| OAuth Client ID | **Free** |
| Google Sign-In | **Free** |

> [!NOTE]
> The Gmail API itself is **completely free** to use. Google does not charge per API call. The costs come from the verification/compliance process and infrastructure.

### 5.2 Rate Limits & Quotas

| Limit Type | Value |
|:-----------|:------|
| Per-user rate limit | 250 quota units / user / second |
| Per-project rate limit | Varies by method (generally generous) |
| Daily per-project limit | Not explicitly capped, but burst limits apply |
| `messages.list` | 5 quota units per call |
| `messages.get` | 5 quota units per call |
| `messages.attachments.get` | 5 quota units per call |

**For our use case:** A typical CAS import would consume ~15-25 quota units per user (1 search + 1 message get + 1 attachment download). With fewer than 1,000 users, quota will **never** be an issue.

### 5.3 CASA Security Assessment Costs

CASA tier is calculated based on: data sensitivity, user count, and internal risk indicators.

#### NOW — With <1,000 Users

| Cost Item | Estimated Range | Frequency | Notes |
|:----------|:----------------|:----------|:------|
| CASA Tier 1 (Self-assessment) | **Free** | Annual | Most likely tier for <1K users |
| CASA Tier 2 (Automated scan — if assigned) | Free (self-scan) or $2,000–$5,000 | Annual | Possible for restricted scopes |

> [!TIP]
> **With fewer than 1,000 users, Google is likely to assign Tier 1 (self-assessment) or Tier 2 (automated scan).** Tier 1 is free. Tier 2 is free if you self-scan, or $2K–$5K if you use an authorized assessor. This is a **very manageable cost** for an initial rollout.

#### LATER — At Scale (10K+ Users)

| Cost Item | Estimated Range | Frequency | Notes |
|:----------|:----------------|:----------|:------|
| CASA Tier 2 (Automated scan) | $2,000–$5,000 | Annual | If user count grows moderately |
| CASA Tier 3 (Full third-party audit) | **$15,000 – $75,000** | Annual | If user count scales significantly |
| Remediation work (if vulnerabilities found) | $5,000 – $30,000 | As needed | Internal development effort |

> [!WARNING]
> **As user count grows beyond 10K+ and Gmail data sensitivity stays high, Google may escalate to Tier 3.** At that point, budget $15K–$75K/year for full third-party security assessment.

The assessment is conducted by [CASA-authorized independent assessors](https://appdefensealliance.dev/casa/casa-assessors). Google does **not** charge fees — the cost is between the developer and the assessor.

### 5.4 Total Cost Summary

#### 📍 NOW — Initial Launch (<1,000 Users, No On-Device Parsing)

| Cost Category | One-Time | Recurring (Annual) |
|:--------------|:---------|:-------------------|
| Google API Usage | $0 | $0 |
| Google Cloud Project | $0 | $0 |
| CASA Security Assessment (Tier 1-2) | **$0 – $5K** | **$0 – $5K/year** |
| Legal/Privacy Policy Review | $3K–$8K | $1K–$2K |
| Backend API (CAS parsing endpoint) | $2K–$5K | $2K–$5K/year |
| Development Team (1-2 engineers, 8-10 weeks) | **$20K–$40K** | $5K–$10K/year (maintenance) |
| **TOTAL (NOW)** | **$25K–$58K** | **$8K–$22K/year** |

#### 🔮 LATER — At Scale (10K+ Users)

| Cost Category | One-Time (Incremental) | Recurring (Annual) |
|:--------------|:----------------------|:-------------------|
| Google API Usage | $0 | $0 |
| CASA Security Assessment (Tier 2-3) | $5K–$75K | **$5K–$75K/year** |
| Internal Security Remediation | $5K–$30K | $5K–$15K |
| Legal/Privacy Policy Updates | $2K–$5K | $2K–$5K |
| Backend Infrastructure Scaling | $5K–$15K | $10K–$30K/year |
| Additional Engineering | $20K–$40K | $10K–$20K/year (maintenance) |
| **TOTAL (LATER)** | **$37K–$165K** | **$32K–$145K/year** |

---

## 6. Regulatory & Compliance Landscape (India)

### 6.1 Digital Personal Data Protection Act, 2023 (DPDP Act)

The DPDP Act came into effect in 2023 and directly impacts this feature:

| DPDP Requirement | Impact on Our Feature |
|:-----------------|:---------------------|
| **Consent** — Must obtain explicit, informed, specific consent | User must consent to Gmail access + CAS data extraction separately |
| **Purpose Limitation** — Data used only for stated purpose | CAS data must only be used for portfolio display, not analytics/scoring |
| **Data Minimization** — Collect only what's necessary | Must NOT read/store emails beyond CAS-related messages |
| **Storage Limitation** — Don't retain data beyond necessity | Must delete Gmail tokens and raw email data after extraction |
| **Right to Erasure** — Users can request deletion | Must implement full data deletion pipeline |
| **Data Fiduciary** — NSE classified as Significant Data Fiduciary | Must appoint DPO, conduct Data Protection Impact Assessment (DPIA) |
| **Cross-border Transfer** — Restrictions on data transfer | Email data (even transient) may touch Google's global infra |
| **Penalties** — Up to ₹250 crore per violation | Non-compliance is extremely costly |

> [!IMPORTANT]
> NSE, as a market infrastructure institution, will almost certainly be classified as a **Significant Data Fiduciary** under DPDP Act. This requires a **Data Protection Officer (DPO)**, mandatory **Data Protection Impact Assessment (DPIA)**, and periodic **audits**.

### 6.2 SEBI Guidelines

| SEBI Requirement | Impact |
|:-----------------|:-------|
| Data localization | Email data must be processed on Indian servers (or ensure in-transit only) |
| Investor data protection | MF portfolio data extracted from CAS is investor financial data — high sensitivity |
| Third-party data sharing | Cannot share portfolio data with anyone without explicit SEBI/investor consent |
| Audit trail | Must maintain logs of all data access for regulatory audit |

### 6.3 RBI / AMFI Considerations

| Consideration | Detail |
|:-------------|:-------|
| Account Aggregator (AA) Framework | RBI's AA framework is the **preferred** method for financial data sharing in India. Gmail API as a data source sits **outside** this regulated framework. |
| KYC / AML | If portfolio data is used for any onboarding or risk assessment, KYC/AML compliance applies |
| AMFI CAS Distribution | AMFI/CAMS already provides API-based CAS delivery; this might be a better regulated path |

> [!TIP]
> **Consider the Account Aggregator (AA) framework** as a regulated alternative to Gmail scraping. CAMS and KFintech are registered as Financial Information Providers (FIPs) under RBI's AA framework. Using AA would bypass all Gmail-related compliance overhead.

---

## 7. Security Requirements for Financial Institutions

### 7.1 OWASP ASVS Requirements (CASA Alignment)

The CASA framework is based on OWASP ASVS. Key requirements include:

| Category | Requirements |
|:---------|:------------|
| **Authentication (V2)** | MFA, secure session management, credential storage |
| **Session Management (V3)** | Token expiration, refresh token handling, session invalidation |
| **Access Control (V4)** | Principle of least privilege, RBAC |
| **Input Validation (V5)** | Sanitization of all email content before processing |
| **Cryptography (V6)** | TLS 1.2+, encrypted storage of tokens, secure key management |
| **Error Handling (V7)** | No sensitive data in error messages/logs |
| **Data Protection (V8)** | Encryption at rest and in transit, data classification |
| **Communication (V9)** | Certificate pinning, HSTS |
| **Malicious Code (V10)** | Anti-tampering, integrity checks |
| **Business Logic (V11)** | Rate limiting, abuse prevention |
| **Files & Resources (V12)** | Secure file upload/download (PDF handling) |
| **API Security (V13)** | OAuth token validation, API input validation |

### 7.2 NSE-Specific Security Requirements

| Requirement | Implementation |
|:-----------|:--------------|
| Token Storage | OAuth tokens encrypted using platform keystore (Android Keystore / iOS Keychain) |
| Data-at-Rest | Portfolio data stored on backend; app caches display data only |
| Data-in-Transit | TLS 1.3, certificate pinning for all API calls (Gmail + NSE backend) |
| Token Lifecycle | Auto-revoke Gmail tokens after CAS extraction; don't persist |
| Audit Logging | Log all Gmail API calls with timestamp, user ID, action (no email content) |
| Penetration Testing | Required before launch (VAPT by CERT-In empaneled agency) |
| SOC 2 Alignment | NSE's existing SOC 2 controls must extend to this feature |

### 7.3 Data Flow — Security Architecture

```
┌──────────────────┐       TLS 1.3        ┌──────────────────┐
│   Flutter App    │◄─────────────────────►│   Google OAuth    │
│   (on device)    │                       │   Server          │
└───────┬──────────┘                       └──────────────────┘
        │
        │  Access Token (encrypted in Keystore)
        │
        ▼
┌──────────────────┐       TLS 1.3        ┌──────────────────┐
│   Flutter App    │◄─────────────────────►│   Gmail API       │
│   Gmail Service  │                       │   (googleapis)    │
└───────┬──────────┘                       └──────────────────┘
        │
        │  PDF Attachment downloaded
        │
        ▼
┌──────────────────┐
│   User enters    │
│   CAS password   │
└───────┬──────────┘
        │
        │  PDF + Password
        │
        ▼
┌──────────────────┐       TLS 1.3        ┌──────────────────┐
│   Flutter App    │─────────────────────►│   NSE Backend     │
│   Upload Service │   Multipart POST    │   CAS Parse API   │
└───────┬──────────┘                      └───────┬──────────┘
        │                                         │
        │  Portfolio JSON response                │  Backend parses
        │◄────────────────────────────────────────┘  PDF internally
        │
        ▼
┌──────────────────┐
│   Display        │
│   Portfolio Data  │
│   in App UI      │
└──────────────────┘
        │
        ▼
     🗑️ PDF deleted from device after upload
     🗑️ Gmail token auto-revoked
```

> [!IMPORTANT]
> **Key Principle: App is a thin client.** The Flutter app only downloads the CAS PDF from Gmail and uploads it to the NSE backend. All parsing happens server-side. The PDF and Gmail tokens are deleted from the device after the upload is complete.

---

## 8. Technical Architecture (Flutter)

### 8.1 Technology Stack (Simplified — No On-Device Parsing)

| Layer | Technology | Purpose |
|:------|:-----------|:--------|
| **Authentication** | `google_sign_in` + `googleapis_auth` | Google OAuth 2.0 flow |
| **Gmail API** | `googleapis` (Dart) | Official Google APIs client |
| **HTTP** | `http` / `dio` | Gmail API calls + backend upload |
| **Secure Storage** | `flutter_secure_storage` | Token storage via platform keystores |
| **State Management** | `riverpod` / `bloc` | Reactive state management |

> [!NOTE]
> **No PDF parsing or encrypted database packages needed on device.** The app only downloads the PDF and uploads it to the backend. This significantly reduces the app's complexity and dependency surface.

### 8.2 Package Dependencies

```yaml
dependencies:
  google_sign_in: ^6.2.1
  googleapis: ^13.2.0
  googleapis_auth: ^1.6.0
  dio: ^5.4.0                    # For multipart upload to backend
  flutter_secure_storage: ^9.2.0  # Token storage
```

### 8.3 Implementation Modules (Simplified)

```
lib/
├── features/
│   └── cas_import/
│       ├── data/
│       │   ├── datasources/
│       │   │   ├── gmail_remote_datasource.dart    # Gmail API calls
│       │   │   └── backend_remote_datasource.dart  # Upload to NSE backend
│       │   ├── repositories/
│       │   │   └── cas_import_repository_impl.dart
│       │   └── models/
│       │       ├── gmail_message_model.dart
│       │       └── portfolio_response_model.dart   # Backend JSON response
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── cas_email.dart
│       │   │   └── portfolio_data.dart
│       │   ├── repositories/
│       │   │   └── cas_import_repository.dart
│       │   └── usecases/
│       │       ├── search_cas_emails.dart
│       │       ├── download_cas_attachment.dart
│       │       ├── upload_cas_to_backend.dart      # Upload PDF + password
│       │       └── revoke_gmail_access.dart
│       └── presentation/
│           ├── pages/
│           │   ├── cas_import_page.dart
│           │   ├── password_input_page.dart         # User enters CAS password
│           │   └── portfolio_summary_page.dart
│           ├── widgets/
│           │   ├── gmail_connect_button.dart
│           │   └── import_progress_indicator.dart
│           └── bloc/
│               ├── cas_import_bloc.dart
│               ├── cas_import_event.dart
│               └── cas_import_state.dart
├── core/
│   ├── auth/
│   │   └── google_auth_service.dart        # OAuth token management
│   └── security/
│       └── token_manager.dart              # Secure token lifecycle
```

### 8.4 Key Implementation Snippet — Gmail CAS Search

```dart
/// Search for CAS emails in user's Gmail
Future<List<Message>> searchCASEmails(String accessToken) async {
  final gmailApi = GmailApi(authenticatedClient);
  
  // Search query targeting CAS emails from CAMS and KFintech
  const query = '''
    (from:donotreply@camsonline.com OR from:cams@camsonline.com 
     OR from:donotreply@kfintech.com)
    subject:(CAS OR "Consolidated Account Statement") 
    has:attachment 
    filename:pdf
  ''';
  
  final response = await gmailApi.users.messages.list(
    'me',
    q: query,
    maxResults: 10,  // Last 10 CAS emails
  );
  
  return response.messages ?? [];
}
```

---

## 9. Development Timeline & Effort Estimation

### 9.1 Phase Breakdown

```mermaid
gantt
    title CAS Gmail Import — Development Timeline (Simplified)
    dateFormat  YYYY-MM-DD
    
    section Phase 1: POC (Weeks 1-2)
    Google OAuth Setup               :p1a, 2026-02-17, 3d
    Gmail API Integration            :p1b, after p1a, 3d
    CAS Search & Download            :p1c, after p1b, 2d
    Backend Upload Integration       :p1d, after p1c, 2d
    POC Demo                         :milestone, after p1d, 0d
    
    section Phase 2: Production Build (Weeks 3-6)
    Password Input UI                :p2a, after p1d, 3d
    Token Management & Security      :p2b, after p2a, 5d
    Error Handling & Edge Cases      :p2c, after p2b, 3d
    Portfolio Display UI             :p2d, after p2a, 8d
    
    section Phase 3: Compliance (Weeks 6-8)
    Privacy Policy Drafting          :p3a, after p2c, 5d
    OAuth Consent Screen Setup       :p3b, after p3a, 2d
    Demo Video Recording             :p3c, after p3b, 2d
    Submit for Google Verification   :p3d, after p3c, 1d
    Google Review Wait               :crit, p3e, after p3d, 30d
    
    section Phase 4: Security & Launch (Weeks 8-10)
    CASA Self-Assessment (Tier 1-2)  :p4a, after p3d, 5d
    Beta Testing (<1K users)         :p5a, after p4a, 5d
    Production Release               :milestone, after p5a, 0d
```

### 9.2 Effort Estimation by Phase

| Phase | Duration | Engineers | Key Activities |
|:------|:---------|:----------|:--------------|
| **Phase 1: POC** | 2 weeks | 1 Flutter Dev | OAuth, Gmail API, CAS download, backend upload |
| **Phase 2: Production Build** | 4 weeks | 1 Flutter + 1 Backend | Password UI, token management, portfolio display, error handling |
| **Phase 3: Compliance** | 2 weeks | 1 Dev + 1 Legal | Privacy policy, verification submission, demo video |
| **Phase 4: Security & Launch** | 2 weeks | 1 Dev | CASA self-assessment (Tier 1-2), beta testing |
| **TOTAL** | **~8–10 weeks** | **1-2 engineers** | |

### 9.3 What Will Take the Most Time

| Activity | Est. Duration | Why It Takes Long |
|:---------|:-------------|:-----------------|
| **Google OAuth Verification** | 4–12 weeks | Google's review queue, back-and-forth on justification — **this is the biggest blocker** |
| **CASA Self-Assessment** | 1–2 weeks | With <1K users, likely Tier 1 (self-assessment) — much faster than Tier 3 |
| **Backend CAS Parse API** | 1–2 weeks | Backend team builds the PDF parsing endpoint |
| **Security Implementation** | 1–2 weeks | Token management, secure upload, cleanup |

---

## 10. Risk Assessment & Mitigation

### 10.1 Risk Matrix

| # | Risk | Probability | Impact | Severity | Mitigation |
|:--|:-----|:-----------|:-------|:---------|:-----------|
| R1 | **Google rejects verification** — Use case not deemed "appropriate" | Medium | Critical | 🔴 **Critical** | Frame as "portfolio monitoring/reporting for user benefit" (Category 4). Engage Google developer relations early. |
| R2 | **CASA audit failure** — Vulnerabilities found | Medium | High | 🟠 **High** | Conduct internal VAPT before CASA. Follow OWASP ASVS proactively. |
| R3 | **Google revokes access** post-launch due to policy violation | Low | Critical | 🟠 **High** | Strict compliance with Limited Use Policy. No data sharing with internal teams beyond display. Legal review. |
| R4 | **DPDP Act non-compliance** — Penalties up to ₹250 Cr | Low | Critical | 🟠 **High** | Engage DPO from day 1. Conduct DPIA. Implement consent management. |
| R5 | **CAS format changes** — CAMS/KFintech modify PDF format | Medium | Medium | 🟡 **Medium** | Maintain flexible regex patterns. Monitor format changes. Build format versioning. |
| R6 | **User trust concerns** — Users reluctant to grant Gmail access | High | Medium | 🟡 **Medium** | Clear UI explaining what data is accessed and what isn't. Show only targeted emails, not full inbox. |
| R7 | **Annual re-certification fails** | Low | High | 🟡 **Medium** | Budget for annual CASA audit. Maintain security hygiene year-round. |
| R8 | **Google deprecates/restricts Gmail API further** | Low | Critical | 🟡 **Medium** | Build abstraction layer. Have IMAP/alternative ready. Monitor Google announcements. |
| R9 | **Rate limiting at scale** | Low | Low | 🟢 **Low** | Implement exponential backoff. Queue-based processing. Low quota usage per user. |

### 10.2 Highest Risk Items

> [!WARNING]
> **Risk R1 (Google Verification Rejection) is the single biggest threat to this project.** If Google determines that a financial institution reading Gmail to extract financial documents doesn't fit their "approved use cases," the entire project is blocked. This should be validated FIRST before significant development investment.
>
> **Recommended:** Submit a minimal POC for verification ASAP (even before full development) to test if Google approves the use case.

---

## 11. Alternative Approaches

### 11.1 Comparison Matrix

| Approach | Feasibility | Compliance Burden | User Experience | Cost | Recommendation |
|:---------|:-----------|:-----------------|:----------------|:-----|:---------------|
| **Gmail API (this research)** | ✅ High | 🔴 Very High | ✅ Seamless auto-import | $$$ | Viable but risky |
| **IMAP/SMTP Access** | ✅ High | 🔴 Very High (same Gmail restrictions) | ⚠️ Requires app-specific password | $$$ | No advantage over API |
| **Manual PDF Upload** | ✅ Very High | ✅ Minimal | ⚠️ Manual user effort | $ | **Simplest fallback** |
| **RBI Account Aggregator (AA)** | ⚠️ Depends on FIP | ✅ Pre-regulated | ✅ Standardized | $$ | **Best long-term path** |
| **CAMS/KFintech Direct API** | ⚠️ Requires partnership | ✅ Direct relationship | ✅ Most reliable | $$ | **Ideal if available** |
| **Microsoft Graph (Outlook)** | ✅ High | 🟡 High (similar to Gmail) | ✅ Good for Outlook users | $$$ | Complementary option |

### 11.2 Recommended Hybrid Approach

```
Priority 1 (Immediate):     Manual PDF Upload — Zero compliance risk, works today
Priority 2 (Medium-term):   CAMS/KFintech Partnership API — Direct, regulated, reliable
Priority 3 (Long-term):     RBI Account Aggregator (AA) Integration — Industry standard
Priority 4 (If approved):   Gmail API Auto-Import — Best UX, highest compliance burden
```

### 11.3 Account Aggregator (AA) Framework — Why It May Be Better

| Feature | Gmail API | Account Aggregator |
|:--------|:---------|:-------------------|
| Regulatory approval | Google's discretion | RBI-regulated |
| Data ownership | Google's platform policies | User-consented via AA |
| Annual re-certification | Required (CASA) | Part of AA license |
| CAS availability | Via email | Direct from CAMS/KFintech |
| Cost (Now, <1K users) | CASA Tier 1-2 ($0-$5K/year) | AA license + integration |
| Cost (Later, at scale) | CASA Tier 3 ($15K-$75K/year) | AA license + integration |
| Implementation complexity | Medium | Medium |
| Industry adoption | Ad-hoc | Industry standard (growing) |

---

## 12. Recommendation & Go/No-Go Decision Matrix

### 12.1 Decision Matrix

| Criterion | Weight | Gmail API Score (1-5) | Weighted |
|:----------|:-------|:---------------------|:---------|
| Technical Feasibility | 15% | 5 | 0.75 |
| User Experience | 20% | 5 | 1.00 |
| Compliance Risk | 25% | 2 | 0.50 |
| Cost Efficiency | 15% | 3 | 0.45 |
| Time to Market | 15% | 2 | 0.30 |
| Long-term Sustainability | 10% | 2 | 0.20 |
| **TOTAL** | **100%** | | **3.20 / 5.0** |

### 12.2 Final Recommendation

> [!IMPORTANT]
> ### Proceed with a Phased, Validation-First Approach
>
> 1. **Immediate (Week 1-3):** Build the POC to validate technical feasibility
> 2. **Week 3-4:** Submit a minimal app with `gmail.readonly` to Google for verification — **this is the go/no-go gate**
> 3. **Parallel Track:** Implement manual PDF upload as the immediate production feature
> 4. **If Google approves (Week 8-12):** Proceed with full production build + CASA audit
> 5. **If Google rejects:** Pivot to CAMS/KFintech partnership API or AA framework
> 6. **Long-term:** Invest in Account Aggregator integration as the industry-standard path

### 12.3 Key Decision Points for NSE Leadership

1. **Initial cost is low ($25K–$58K total, $8K–$22K/year)** — with <1K users and CASA Tier 1-2, this is very manageable. Does NSE approve this investment?
2. **Can NSE guarantee** that CAS portfolio data will ONLY be used for displaying the user's own portfolio — no credit-scoring, lending, or third-party sharing?
3. **Is NSE's legal team** prepared to draft a Gmail-specific privacy policy and undergo Google's review?
4. **At what user count** should we plan for CASA tier escalation and increased annual costs?

---

## 13. Appendices

### Appendix A: Gmail API OAuth Scopes Reference

| Scope | Access Level | Classification |
|:------|:------------|:--------------|
| `https://www.googleapis.com/auth/gmail.readonly` | Read all messages & attachments | **Restricted** |
| `https://www.googleapis.com/auth/gmail.metadata` | Read message metadata/headers | **Restricted** |
| `https://www.googleapis.com/auth/gmail.modify` | Read, send, modify messages | **Restricted** |
| `https://www.googleapis.com/auth/gmail.compose` | Create drafts, send messages | **Restricted** |
| `https://www.googleapis.com/auth/gmail.insert` | Insert messages | **Restricted** |
| `https://www.googleapis.com/auth/gmail.settings.basic` | Manage basic settings | **Restricted** |
| `https://www.googleapis.com/auth/gmail.settings.sharing` | Manage sharing settings | **Restricted** |
| `https://mail.google.com/` | Full access (IMAP/SMTP/POP3) | **Restricted** |

### Appendix B: CASA Authorized Assessors

CASA assessments must be conducted by authorized security assessors listed at:
[https://appdefensealliance.dev/casa/casa-assessors](https://appdefensealliance.dev/casa/casa-assessors)

### Appendix C: Key Reference Documents

| Document | URL |
|:---------|:----|
| Gmail API Usage Limits | https://developers.google.com/gmail/api/reference/quota |
| Gmail API Developer Policy | https://developers.google.com/gmail/api/policy |
| OAuth Verification Help Center | https://support.google.com/cloud/answer/9110914 |
| Verification Requirements | https://support.google.com/cloud/answer/13464321 |
| Restricted Scopes List | https://support.google.com/cloud/answer/13464325 |
| Security Assessment (CASA) | https://support.google.com/cloud/answer/13465431 |
| CASA Tiering | https://appdefensealliance.dev/casa/casa-tiering |
| Google API Services User Data Policy | https://developers.google.com/terms/api-services-user-data-policy |
| DPDP Act, 2023 (India) | https://www.meity.gov.in/data-protection-framework |
| RBI Account Aggregator Framework | https://rbi.org.in/Scripts/BS_ViewMasDirections.aspx?id=12032 |

### Appendix D: Glossary

| Term | Definition |
|:-----|:----------|
| **CAS** | Consolidated Account Statement — Monthly statement of all mutual fund holdings |
| **CAMS** | Computer Age Management Services — MF registrar and transfer agent |
| **KFintech** | KFin Technologies — MF registrar and transfer agent |
| **CASA (Security)** | Cloud App Security Assessment — Google's security audit framework |
| **DPDP Act** | Digital Personal Data Protection Act, 2023 (India) |
| **AA** | Account Aggregator — RBI's framework for consent-based financial data sharing |
| **LOV** | Letter of Validation — Certificate from CASA assessor |
| **ASVS** | Application Security Verification Standard — OWASP standard |
| **DPO** | Data Protection Officer — Required under DPDP Act |
| **DPIA** | Data Protection Impact Assessment — Required under DPDP Act |

---

> **Document prepared by:** Flutter Engineering Team, NSE R&D Division  
> **Review required by:** Legal & Compliance, Information Security, Product Management  
> **Next Action:** Submit for internal review → Execute Phase 1 POC → Validate with Google
