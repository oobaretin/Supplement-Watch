# Supplement Watch Privacy Policy

**Last updated:** November 28, 2025  
**Contact:** Use the GitHub repository issue tracker for this project.

Supplement Watch (“the app”) is a United States–only utility for saving supplement names you enter and checking public FDA enforcement data for possible text matches. **The app is not medical advice.**

## What we collect

| Data | Stored where | Shared with |
|------|----------------|-------------|
| Supplement brand, product name, optional barcode | On your iPhone (SwiftData) | Only you, unless you use Pro sync (see below) |
| FDA match cache and check history | On your iPhone | Not shared |
| Onboarding completion flag | On your iPhone (UserDefaults) | Not shared |
| Push notification device token (Pro, optional) | On your iPhone; if you enable Pro sync, sent to **your** Cloudflare Worker | Your Worker operator (you) |

## What we do not collect

- No user accounts or passwords  
- No analytics SDK in the app  
- No sale of personal data  
- No cross-app tracking  

## Third-party services

When you use the app, your device may contact:

- **openFDA** (`api.fda.gov`) — public enforcement JSON for matching  
- **Open Food Facts** (`world.openfoodfacts.org`) — optional barcode lookup  
- **Your Cloudflare Worker** (Pro only, if configured) — shelf snapshot + device token for push registration  

Each service has its own privacy terms. We do not control FDA, Open Food Facts, or your Worker deployment.

## Children

The app is not directed at children under 13.

## Your choices

- Delete individual supplements from the Home list.  
- Use **Settings → Your data → Delete all supplements and cached FDA results** to remove local shelf data, match cache, and check history.  
- Decline camera or notification permissions (barcode scan and Pro push require them).

## Changes

We may update this policy; the “Last updated” date will change. Continued use after updates means you accept the revised policy.

## Apple App Privacy

Data linked to you: supplement entries you create (on-device). Data not used for tracking.