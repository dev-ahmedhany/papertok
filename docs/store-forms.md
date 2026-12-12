# Store console forms: exact answers (PaperReels 1.0.0+2)

What the app really collects (from `docs/privacy-policy.md` and the code): an **optional account** (email, optional
name; or a Sign in with Apple / Google id), the papers you **like and save**, a **push token** (only if you opt in to
notifications), and **crash reports** (Sentry, not linked to you). No ads, no tracking, no analytics SDK, no location.
Deletion: in the app (You → Delete account) and at https://paperreels.zadcode.com/delete-account/.
Privacy policy: https://paperreels.zadcode.com/privacy/ · Support: https://paperreels.zadcode.com/support/ ·
Support email: support@zadcode.com.

## 1. Google Play: Data safety

Does the app collect or share user data? **Yes, collects. Shares: No** (Sentry and the sign-in/push providers act as
service providers on our behalf, which Play does not count as sharing).
Is all data encrypted in transit? **Yes** (HTTPS). Can users request deletion? **Yes**, URL above.
Data used for tracking / advertising ID: **No**.

| Play data type | Collected | Shared | Optional | Purposes |
|---|---|---|---|---|
| Personal info → Email address | Yes | No | Yes (only for an account) | Account management |
| Personal info → Name | Yes | No | Yes | Account management, personalization |
| Personal info → User IDs (Apple/Google account id) | Yes | No | Yes (only if you use that sign-in) | Account management |
| App activity → Other user-generated content (likes, saves) | Yes | No | Yes (only for an account; guests keep them on the device) | App functionality, personalization |
| Device or other IDs (push token) | Yes | No | Yes (needs the notification permission) | App functionality |
| App info and performance → Crash logs, Diagnostics | Yes | No | No | Analytics (crash fixing), App functionality |

Everything else (location, contacts, photos, files, audio, health, financial, messages, web history, search history,
purchases, advertising ID): **Not collected**.
Account creation: **Yes** (Google, Apple, email). Account deletion URL: https://paperreels.zadcode.com/delete-account/.

## 2. App Store Connect: App Privacy

**Data used to track you: none.** Privacy policy URL: https://paperreels.zadcode.com/privacy/.

| Apple data type | Linked to you | Used for | Tracking |
|---|---|---|---|
| Contact Info → Email Address | Yes | App Functionality | No |
| Contact Info → Name (optional) | Yes | App Functionality | No |
| Identifiers → User ID (Apple/Google account id) | Yes | App Functionality | No |
| Identifiers → Device ID (push token) | Yes | App Functionality | No |
| User Content → Other User Content (likes, saves) | Yes | App Functionality, Personalization | No |
| Diagnostics → Crash Data | **No** | App Functionality | No |
| Diagnostics → Performance Data | **No** | App Functionality | No |

Everything else: not collected. Sign in with Apple is offered next to Google (rule 4.8); in-app account deletion
exists (rule 5.1.1(v)).

## 3. Content rating

- **Google Play (IARC):** category "Reference, News or Educational". Violence, blood, fear, sexual content, nudity,
  profanity, drugs, gambling, crude humour: **No**. Users interact or exchange content: **No**. Shares location:
  **No**. Digital purchases: **No**. Unrestricted web access: **No** (links open the paper in the browser).
  Expected: Everyone / PEGI 3 / ESRB Everyone.
- **App Store age rating:** every descriptor **None** → **4+**. Unrestricted web access: No. Made for Kids: **No**.
- **Target audience (Play):** 18 and over is the safe answer; the app is general-audience and **not** directed at
  children under 13. Do not enable "Designed for Families".
- **Other Play declarations:** ads: **No**. News app: **No**. Government app: **No**. Health app: **No** (some
  papers are medical; the app gives no medical advice). Financial features: **No**.
- **Export compliance (App Store):** the app only uses HTTPS. Answer "uses encryption: Yes, exempt (standard
  HTTPS only)". `Info.plist` already sets `ITSAppUsesNonExemptEncryption`, so the question is not asked per build.

## 4. Review notes (both stores)

```
No login is needed to review the app. Open it and swipe up through the reels; everything works as a guest.
Optional: the "You" tab offers sign-in (Apple, Google or email) to sync saved papers. No test account is needed.
Reels are short summaries of public research papers (arXiv and medRxiv preprints) written from each abstract.
The app gives no medical or legal advice. No ads, no purchases, no user-generated content.
Topic links such as https://paperreels.zadcode.com/dentistry open the matching topic in the app.
Account deletion: You → Delete account, or https://paperreels.zadcode.com/delete-account/.
Contact: support@zadcode.com
```

## 5. Before you submit

- Fill these answers **exactly** as above; if a build adds an SDK or a permission, change this file first.
- Play: Production → Countries/regions must be set by hand (the API does not do it); upload the first bundle by hand.
- App Store: age rating, privacy answers, review contact and export compliance must exist before `promote.yml`
  can submit for review.
