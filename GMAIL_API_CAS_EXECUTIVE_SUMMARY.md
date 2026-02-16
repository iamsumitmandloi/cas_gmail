# Gmail API for CAS Import — Executive Summary

> **Date:** 11 Feb 2026 | **Team:** Flutter R&D | **Status:** Research Complete

## What We Want to Do

Use the **Gmail API** to automatically find and download **CAS (Consolidated Account Statement)** PDFs from the user's email, then send them to our backend to display their **mutual fund portfolio** in the NSE app.

**Flow:** Gmail OAuth → Search CAS emails → Download PDF → User enters password → Upload to backend → Show portfolio

## Key Facts

| Item | Detail |
|:-----|:-------|
| **Gmail API cost** | **Free** — no per-call charges |
| **OAuth scope needed** | `gmail.readonly` — classified as **Restricted** by Google |
| **Google verification** | Mandatory — includes app review + security audit (CASA) |
| **Verification timeline** | **4–12 weeks** (Google review queue) |
| **CASA audit cost (Now, <1K users)** | **$0–$5K/year** (Tier 1-2 — self-assessment, likely free) |
| **CASA audit cost (Later, 10K+ users)** | $15K–$75K/year (Tier 3 — full third-party audit) |
| **Development timeline** | **~8–10 weeks**, 1-2 engineers |
| **Total cost (Now)** | **$25K–$58K** one-time, **$8K–$22K/year** recurring |

## Critical Constraint

> ⚠️ Google **prohibits** using Gmail data for credit-worthiness or lending. CAS data must be used **only** for displaying the user's own portfolio — nothing else.

## Biggest Risk

**Google may reject our verification.** Our use case (extracting financial documents) is borderline under Google's approved categories. If rejected, the entire feature is blocked.

**Mitigation:** Submit a minimal POC for verification early — treat it as the **go/no-go gate** before investing in full development.

## Recommended Approach

| Priority | Action | Timeline |
|:---------|:-------|:---------|
| **1 (Immediate)** | Build POC + submit to Google for verification | Weeks 1–3 |
| **2 (Parallel)** | Implement manual PDF upload as fallback | Weeks 1–2 |
| **3 (If approved)** | Full production build + CASA audit | Weeks 4–10 |
| **4 (If rejected)** | Pivot to CAMS/KFintech direct API or RBI Account Aggregator | — |

## Decision Needed

1. Approve **$25K–$58K** initial investment for POC + Google verification
2. Confirm CAS data will be used **only for portfolio display** — no credit/lending use
3. Assign 1 Flutter dev + legal contact to begin immediately
