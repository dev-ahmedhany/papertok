# Owner steps (only the owner can do these)

Everything here needs a person with the owner's accounts. **Never paste a secret into chat.** Each step says where the result goes: either a GitHub secret (set by the owner with `gh secret set NAME`, value on stdin) or a file or env var on the live server. Values are never written into this repo.

Console labels move around. If a label below is not on screen, search the page for the nearest word.

Legend: **[GH]** = GitHub Actions secret, **[SRV]** = env var on the live server (the accounts service), **[LOCAL]** = a file on the build machine.

---

## 1. Firebase project (push notifications)

Use a Google account that the owner controls. Do not use a developer's personal account.

1. Open https://console.firebase.google.com and **Add project**. Name it `paperreels`. Disable Google Analytics unless wanted.
2. **Project settings (gear) → Users and permissions → Add member**: add the owner's own Google account as **Owner**. (If the project was created by someone else, they must transfer ownership to the owner.)
3. **Project settings → General → Your apps → Add app → Android**: package `com.zadcode.paperreels`. Register both SHA-1 fingerprints (see section 2 for the values). Download `google-services.json`.
4. **Project settings → General → Your apps → Add app → Apple**: bundle ID `com.zadcode.paperreels`. Download `GoogleService-Info.plist`.
5. Store the two files on the build machine:
   - **[LOCAL]** `~/.config/paperreels-firebase/google-services.json` and `~/.config/paperreels-firebase/GoogleService-Info.plist` (or any folder set in `PAPERREELS_FIREBASE_DIR`).
   - **[GH]** base64 each file, then set the secrets. Run on the build machine, not in chat:
     `base64 -w0 google-services.json | gh secret set GOOGLE_SERVICES_JSON_B64`
     `base64 -w0 GoogleService-Info.plist | gh secret set GOOGLE_SERVICE_INFO_PLIST_B64`

## 2. Google Auth: branding and OAuth clients

Google Cloud is linked to the Firebase project above.

1. Open https://console.cloud.google.com/auth/branding (select the Firebase project first).
   - App name: **PaperReels**. Support email: **support@zadcode.com**.
   - Authorised domain: **zadcode.com**. Home page: https://paperreels.zadcode.com/. Privacy policy: https://paperreels.zadcode.com/privacy/. Terms: https://paperreels.zadcode.com/terms/ if it exists.
   - Publishing status: **In production** once the privacy policy is live (otherwise only test users can sign in).
2. Open https://console.cloud.google.com/apis/credentials and **Create credentials → OAuth client ID**. Create four clients:

| # | Application type | Values | Use |
|---|---|---|---|
| 1 | Web application | Authorised JavaScript origin `https://paperreels.zadcode.com`. No redirect URI needed for ID-token sign-in. | Web sign-in, and it is the server audience |
| 2 | Android | Package `com.zadcode.paperreels`. SHA-1 **12:43:2C:2C:9C:1B:95:8A:73:AE:CC:99:F5:3D:89:A6:BB:51:17:09** (upload key) | Android, upload key |
| 3 | Android | Package `com.zadcode.paperreels`. SHA-1 **A7:8F:D0:84:6A:A1:22:22:7B:F6:8E:6F:C2:5A:CC:78:2E:AA:C4:12** (Play app signing key, from Play Console → Setup → App integrity) | Android, Play-installed builds |
| 4 | iOS | Bundle ID **com.zadcode.paperreels**. Team ID **486D2GX846** | iOS |

   Android clients need no secret. Web and iOS clients show a client ID (not secret); copy the IDs.
3. Put the client IDs on the server:
   - **[SRV]** `GOOGLE_CLIENT_IDS` = the four client IDs, comma separated (the accounts service checks `aud` against this list).
   - **[GH]** `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_SERVER_CLIENT_ID` (the web client), `GOOGLE_IOS_CLIENT_ID` (the iOS client). `gh secret set NAME` and paste the ID.

## 3. Apple: App ID, Services ID, keys

Apple Developer account, team **486D2GX846**. Open https://developer.apple.com/account.

1. **Certificates, Identifiers & Profiles → Identifiers → App IDs** (create or open `com.zadcode.paperreels`). Tick:
   - **Push Notifications**
   - **Sign in with Apple** (configure: primary App ID is this one)
   - **Associated Domains**
   Save.
2. **Identifiers → + → Services IDs**: identifier **com.zadcode.paperreels.signin**, description "PaperReels sign in". Tick **Sign in with Apple** → Configure:
   - Primary App ID: `com.zadcode.paperreels`
   - Domains and subdomains: **paperreels.zadcode.com**
   - Return URLs: **https://paperreels.zadcode.com/v1/auth/apple/callback**
   Save and Continue, then Register.
   - **[SRV]** `APPLE_SERVICES_ID` = `com.zadcode.paperreels.signin`. `APPLE_AUDIENCES` = `com.zadcode.paperreels,com.zadcode.paperreels.signin`.
   - **[SRV]** `APPLE_WEB_RETURN_URL` = the return URL above (if the web flow uses it).
   - **[GH]** `APPLE_SERVICES_ID` = `com.zadcode.paperreels.signin`. `APPLE_TEAM_ID` = `486D2GX846`.
3. **Keys → +**: name "PaperReels Sign in with Apple", tick **Sign in with Apple**, configure the App ID `com.zadcode.paperreels`. Register, then download the `.p8` once (Apple will not show it again).
   - The key is for **token revocation** when an account is deleted. **Caveat:** the backend does not read a revocation key yet (`backend/accounts` has no variable for it). Keep the file safe and tell the developer. Do not send the `.p8` in chat.
   - **[LOCAL]** store it at `~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8`. Note the Key ID and Team ID.
4. **Keys → +** (a second key for **Apple Push Notification service**): tick **Apple Push Notifications service (APNs)**, download the `.p8`. Upload it in Firebase: **Project settings → Cloud Messaging → Apple app configuration → APNs authentication key**, with the Key ID and Team ID `486D2GX846`.

## 4. App Store Connect API key (Admin)

1. Open https://appstoreconnect.apple.com/access/integrations/api. **Users and Access → Integrations → App Store Connect API → Team Keys → Generate API Key**.
2. Role: **Admin**. (App Manager is not enough for TestFlight export.) Download the `.p8` once.
3. Note the **Issuer ID** and **Key ID** shown on that page.
   - **[GH]** `ASC_KEY_ID` (the Key ID) and `ASC_ISSUER_ID` (the Issuer ID).
   - **[GH]** `ASC_KEY_P8`: `gh secret set ASC_KEY_P8 < AuthKey_<KEYID>.p8`.
   - **[LOCAL]** `~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8`.

## 5. Associated Domains and iOS signing

The cloud build can add Associated Domains to the App ID itself. If the export fails with a provisioning error, go to developer.apple.com → Identifiers → `com.zadcode.paperreels` and tick **Associated Domains**, then re-run. Also make sure the Push Notifications capability (step 3.1) is on.

- **[GH]** `APPLE_TEAM_ID` = `486D2GX846` (also in step 3).

## 6. Google Play: signing and Play Console

1. Open https://play.google.com/console. Create the app **PaperReels**, package `com.zadcode.paperreels`.
2. **Setup → App integrity → App signing**: accept Google Play App Signing. Copy the **App signing key certificate SHA-1**. It should match **A7:8F:D0:84:…:C4:12** from step 2. If it does not, fix the OAuth client in step 2.
3. Upload key: the upload key SHA-1 must be **12:43:2C:2C:…:17:09**.
   - **[GH]** `ANDROID_KEYSTORE_B64` (base64 of the upload keystore), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
   - Keep the keystore and the passwords in a password manager. If the keystore is lost, Google can reset the upload key, but only through a support request.
4. **Setup → API access → Create new service account**: follow the link to Google Cloud, give it a name, then **Keys → Add key → JSON**. In Play Console → API access, grant the service account **Release manager** (or Admin for releases).
   - **[GH]** `PLAY_SERVICE_ACCOUNT_JSON`: `gh secret set PLAY_SERVICE_ACCOUNT_JSON < key.json`, then delete the local copy.
5. **Policy → App content**: complete the forms from **docs/store-forms.md**: privacy policy URL, data safety, ads (none), content rating, target audience, news apps (no), government apps (no), financial features (none). Answers are in that doc; the owner must confirm each one.
6. **Release → Testing → Internal testing**: upload the first AAB by hand (required once). Add tester emails, copy the opt-in link.
7. **Countries and regions**: Production → Countries and regions → choose **all countries**. This is not changed by the script.
8. **New personal accounts** must run a closed test with 12 testers for 14 days before production. Plan for it.

## 7. App Store Connect: app record and privacy

1. https://appstoreconnect.apple.com → **Apps → +**: name **PaperReels**, bundle ID `com.zadcode.paperreels`, SKU of your choice.
2. **App Privacy**: answer from **docs/store-forms.md** (App Privacy section). Mark data types exactly as listed. Privacy policy URL: https://paperreels.zadcode.com/privacy/.
3. **Age rating**, **Review contact**: set in the version page. Use the answers in **docs/store-forms.md**.
4. **Export compliance**: answer when the first build is processed (standard HTTPS only).

## 8. ZeptoMail (email sign-in codes)

1. Open https://www.zoho.com/zeptomail/ and sign in with the owner's account.
2. **Mail Agents → Add Agent** (or use the existing agent) → verify the sending domain **zadcode.com** (add the DNS records it lists).
3. **Mail Agents → (agent) → Send Mail Token**: create a token for sending only.
   - **[SRV]** `ZEPTOMAIL_TOKEN` (paste with or without the `Zoho-enczapikey ` prefix). Sender used by the code: `no-reply@zadcode.com`.

## 9. Anthropic API key with a spend limit

1. Open https://console.anthropic.com → **Settings → Billing**. Set a **monthly spend limit** before creating a key.
2. **Settings → API keys → Create key**, name it `paperreels`.
   - **[SRV]** `ANTHROPIC_API_KEY` (the reel writer and fact-check scripts).
   - **[GH]** do not set it unless a workflow needs it (none do today).
3. Do not paste the key in chat. Keep it in the server env file only.

## 10. Sentry (read-only token for the live-fix runbook)

1. Open https://sentry.io/settings/account/api/auth-tokens/ → **Create New Token**.
2. Scopes: **project:read** and **event:read** only (no write scopes).
   - **[GH]** `SENTRY_AUTH_TOKEN`.
3. The DSN for the app build is a project key, not a secret: **Settings → Projects → (project) → Client Keys (DSN)** → **[GH]** `SENTRY_DSN`.

## 11. Where the server keys go (accounts service)

Set these on the live server in the accounts service environment (not in git, not in chat). The names and their meanings are in `backend/accounts/DONE-accounts.md`:

- `ZEPTOMAIL_TOKEN`, `GOOGLE_CLIENT_IDS`, `APPLE_AUDIENCES`, `APPLE_SERVICES_ID`, `APPLE_WEB_RETURN_URL`
- `FCM_SERVICE_ACCOUNT` (path to a Firebase service-account JSON: Firebase → Project settings → Service accounts → Generate new private key; keep it out of the repo and the chat)
- `ACCOUNTS_EDGE_SECRET` (if the Cloudflare worker fronts the service)
- `ANTHROPIC_API_KEY`

## 12. Checks when the steps are done

- `curl -s https://paperreels.zadcode.com/v1/auth/apple/callback` should not return a server error.
- Android: `curl -s https://paperreels.zadcode.com/.well-known/assetlinks.json` returns both fingerprints.
- iOS: `curl -s https://paperreels.zadcode.com/.well-known/apple-app-site-association` returns JSON.
- Gate 8 (`latest_build`) stays at 1 until the store build is live.
