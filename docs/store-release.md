# Store release: Google Play + TestFlight

Workflow: `.github/workflows/release-mobile.yml` (manual). Build script: `tool/build_release.sh android|ios`.
App id on both stores: `com.zadcode.paperreels`. Crash reports go to the self-hosted Sentry (`https://sentry.mehrab-alquran.com`, org `sentry`, project `papertok`).

> Status: written but **never run end to end** (no Android SDK or Mac on the dev server). Expect to fix small things on the first run, starting with `internal` / TestFlight.

## 1. GitHub secrets and variables (repo `dev-ahmedhany/papertok`)

Already set: secrets `SENTRY_AUTH_TOKEN`, `SENTRY_DSN`, `API_BASE`; variables `SENTRY_ORG`, `SENTRY_PROJECT`, `SENTRY_URL`.

To add:

| Name | For | What |
|---|---|---|
| `ANDROID_KEYSTORE_B64` | Android | the upload keystore, base64 (`base64 -w0 upload-keystore.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Android | keystore password |
| `ANDROID_KEY_ALIAS` | Android | key alias (e.g. `upload`) |
| `ANDROID_KEY_PASSWORD` | Android | key password |
| `PLAY_SERVICE_ACCOUNT_JSON` | Android | the whole JSON of a Google Cloud service account with Play Console access |
| `ASC_KEY_ID` | iOS | App Store Connect API key id |
| `ASC_ISSUER_ID` | iOS | App Store Connect issuer id |
| `ASC_KEY_P8` | iOS | contents of the `AuthKey_<id>.p8` file (the whole text, including the BEGIN/END lines) |
| `APPLE_TEAM_ID` | iOS | **Optional.** 10-character Apple team id. If unset, the job looks it up through the App Store Connect API (`tool/asc_team_id.py`), which needs the App ID `com.zadcode.paperreels` registered. |

Create the keystore once and keep a copy in a password manager (losing the upload key means a reset request to Google):

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

## 2. Run a release

**Option A, push a tag (works from any branch, including `store`):**

```bash
git tag paperreels-1.0.1 && git push origin paperreels-1.0.1
```

The tag builds Android (internal track) and, if all of `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` exist, iOS; otherwise iOS is skipped with a notice. The signed `.aab`, `mapping.txt` and Dart symbols are **always** kept as a workflow artifact (7 days). Upload to Play happens **only if the repo variable `PLAY_UPLOAD` is `true`**: leave it unset until the first bundle has gone up by hand (section 3), then set it. Symbols go to Sentry in every run.
Artifacts of a public repo can be downloaded by any signed-in GitHub user, and they include the mapping and symbols that undo obfuscation; delete the run's artifacts if that matters (`retention-days` is 7).

**Option B, manual run** (GitHub only shows *Run workflow* for the default branch):

1. Bump `version:` in `app/pubspec.yaml` (`1.0.1+2`). **The number after `+` must be higher than every upload so far**, on both stores, or the upload is rejected.
2. Merge to `main`.
3. GitHub → Actions → **Release mobile** → Run workflow:
   - `track`: `internal` (testers, no review) or `production`. Production uploads as a **draft**: open Play Console → Production → press *Start rollout*. iOS ignores `track` and always goes to TestFlight.
   - `platforms`: `android`, `ios` or `both`.
4. Android: ~10 min (the AAB is also kept as the `android-release-<n>` artifact for 7 days). iOS: ~20 min, then App Store Connect processes the build (10–30 min) before it shows in TestFlight.

What the jobs do:
- Android: Flutter 3.50.2 + Java 21, write the keystore and `app/android/key.properties` (gitignored; `build.gradle.kts` falls back to the debug key when the file is missing, so local builds still work), `tool/build_release.sh android` (`--obfuscate --split-debug-info`), upload Dart symbols to Sentry (`sentry-cli debug-files upload`), upload the AAB and R8 `mapping.txt` to Play, then delete the signing files.
- iOS: Flutter 3.50.2, API key to `~/.appstoreconnect/private_keys`, `tool/build_release.sh ios` (obfuscated build, `xcodebuild archive` and `-exportArchive` with `-allowProvisioningUpdates` and the API key), upload dSYMs + Dart symbols to Sentry, `xcrun altool --upload-app` to TestFlight.
- Sentry release is `papertok@<version>+<build>`. Symbols match by debug id, so the name only matters for grouping.

Local obfuscated build (no signing, Android): `tool/build_release.sh android`.

## 3. First-time manual steps

### Play Console (https://play.google.com/console)
1. Create the app (name PaperReels, default language, free).
2. Complete the app content: privacy policy URL, data safety form (the app has email sign-in and push, so declare account info and device ids), content rating questionnaire, target audience (not for children), ads declaration, news/government declarations.
3. Store listing: short and full description, 512×512 icon, 1024×500 feature graphic, ≥ 2 phone screenshots (1080×1920 ones are in `showcase/screenshots/`).
4. Play App Signing: accept the default (Google holds the app key; our keystore is only the *upload* key). The very first AAB must go in by hand: push a tag (`PLAY_UPLOAD` is not set, so nothing is sent to Play), download the `android-release-<n>` artifact from the run page, then Testing → Internal testing → Create release → upload it. After that, finish steps 5–6 and set the repo variable `PLAY_UPLOAD` to `true`: from then on the workflow uploads by itself.
5. API access: Setup → API access → link a Google Cloud project, create a **service account**, grant it *Release manager* (or release to testing + production) on the app, create a JSON key → secret `PLAY_SERVICE_ACCOUNT_JSON`. It can take a few hours for the permission to propagate.
6. Internal testing: add tester emails (a list), copy the opt-in link.
7. New personal developer accounts must run a closed test with 12 testers for 14 days before production access. Plan for it.

### App Store Connect (https://appstoreconnect.apple.com)
1. Developer Program membership active; note the Team ID (Membership page) → `APPLE_TEAM_ID`.
2. Certificates, Identifiers & Profiles → Identifiers → register the App ID `com.zadcode.paperreels` with capabilities used by the app (Push Notifications, Sign in with Apple).
3. My Apps → New App: name PaperReels, bundle id `com.zadcode.paperreels`, SKU (e.g. `paperreels`), primary language.
4. Users and Access → Integrations → App Store Connect API → generate a key with role **Admin**. App Manager is not enough: exporting for TestFlight needs a cloud-managed *distribution* certificate, and with a lesser key `xcodebuild -exportArchive` fails with `No signing certificate "iOS Distribution" found` / `Cloud signing permission error` (seen in run 48544913820; the archive and the team lookup worked). Download the `.p8` **once**; note Key ID and Issuer ID → `ASC_KEY_P8`, `ASC_KEY_ID`, `ASC_ISSUER_ID`.
5. TestFlight: after the first upload completes processing, answer the export-compliance question (the app only uses standard HTTPS: "uses encryption: exempt"), add an internal testing group and testers.
6. For App Store review (later): privacy policy URL, App Privacy "nutrition labels", screenshots (6.9" 1290×2796 are in `showcase/screenshots/`), description, support URL, age rating, and a demo account if sign-in is required.
7. Because the workflow signs with automatic provisioning, a distribution certificate and profile are created on the first run. If Apple reports "maximum number of certificates", revoke an old Apple Distribution certificate in the developer portal.

## 4. Known gaps

- Never run end to end (see the status line).
- The Java/Kotlin R8 mapping goes to Play (for Play Console crashes) but not to Sentry; Dart stack traces, which are what the app throws, are symbolicated by the uploaded Dart symbols.
- `altool` still works but Apple is moving people to `notarytool`/Transporter; if it stops, swap the TestFlight step for fastlane `pilot` with the same API key.
- Native Android/iOS signing only: web is deployed by `deploy-web.yml`.

## Store listing and promotion (wave 4)

Nothing here uploads by itself: every workflow starts with `dry_run: true`.

| What | Where |
|---|---|
| Words (title, short/full description, subtitle, keywords, promo text) | `docs/store-listing.md` (single source) |
| Generated fastlane folders | one folder per language under `store/play/metadata/android/<locale>/` (en-US, es-ES, fr-FR, pt-BR, it-IT, de-DE, hi-IN, ja-JP, zh-CN, ar) and `store/appstore/metadata/<locale>/` (en-US, es-ES, fr-FR, pt-BR, it, de-DE, hi, ja, zh-Hans, ar-SA). Text is committed and generated from `docs/store-listing.md` by `tool/store_metadata.py write`; images are copied from `showcase/out` and `app/assets/brand` at build time. The stores create missing languages on upload; upload the translated listings only with the build that ships the languages. |
| URLs | privacy `https://paperreels.zadcode.com/privacy/`, support `https://paperreels.zadcode.com/support/` |

Edit `docs/store-listing.md`, run `python3 tool/store_metadata.py build`, commit `store/`. `check` fails CI if limits are exceeded (title 30, short 80, subtitle 30, keywords 100, promo 170, description 4000), if the committed text is stale, or if an image has the wrong size (feature graphic 1024x500, App Store 6.9" 1320x2868 and 6.5" 1284x2778).

**store-listing.yml** (inputs `store` = both|play|appstore, `dry_run` default true). Play uses `fastlane supply` with no APK/AAB and no changelogs, so no track or release is touched. App Store uses `fastlane deliver` with `skip_binary_upload`, `submit_for_review=false`. Uses the existing `PLAY_SERVICE_ACCOUNT_JSON` and `ASC_*` secrets.

**promote.yml** (inputs `version_code`, `app_version` default 1.0, `stores`, `dry_run` default true):
- Play: `tool/play_promote.py` checks that the versionCode is a completed release on the internal track, then releases it to production at 100% (no `userFraction`). Dry run opens an edit, reads, and deletes the edit. The countries list is a Play Console setting (Production > Countries/regions) and is not changed by the script: set it to all countries once by hand.
- App Store: `tool/asc_promote.py` finds the newest build with processing state VALID, attaches it to version 1.0, creates a review submission and submits it. Dry run only reads. App Store Connect needs the version page filled in (the listing upload does this), the export-compliance answer on the build, and age rating, privacy answers and review contact already set by hand, or the submission is rejected.

Both workflows only appear in the Actions tab once they are on the default branch. Until `store` is merged, test locally: `python3 tool/store_metadata.py check` and `python3 -m unittest discover -s tool/tests`.
Support email is support@zadcode.com (done).

## Firebase (push notifications only, no Firebase Auth)

The two config files are secret and gitignored (the repo is public):
`app/android/app/google-services.json` and `app/ios/Runner/GoogleService-Info.plist`.

- **Local builds:** keep them in `~/.config/paperreels-firebase/` (or set `PAPERREELS_FIREBASE_DIR`). `tool/build_release.sh`, `app/tool/build_release.sh` and `app/tool/build_web.sh` copy them in (`tool/firebase_files.sh`) and pass `FIREBASE_ENABLED=true` only when both exist. Otherwise the build still works, with push off. Web always builds with `FIREBASE_ENABLED=false` (there is no web app config, push is mobile only).
- **CI:** `release-mobile.yml` writes both files from the secrets `GOOGLE_SERVICES_JSON_B64` and `GOOGLE_SERVICE_INFO_PLIST_B64` (base64 of each file) when both are set. The presenter adds them: `base64 -w0 google-services.json | gh secret set GOOGLE_SERVICES_JSON_B64`.
- **Android:** the Google services Gradle plugin is applied only when `google-services.json` exists, so `Firebase.initializeApp()` needs no `firebase_options.dart`. Checked with a debug build using the real file: `google_app_id` is generated into the resources. Android 13+ asks for POST_NOTIFICATIONS through `requestPermission()`, which the app calls only after the user opts in (`offerAfterSignIn`).
- **iOS:** a "Copy GoogleService-Info.plist" build phase copies the plist into the app bundle when it exists (a plain file reference would break builds without the secret file). `Runner.entitlements` has `aps-environment`, and the Push Notifications and Sign in with Apple capabilities are enabled in the project. NOT tested here (no Mac): check the first iOS run, and that the App ID has the Push capability and an APNs key is uploaded in the Firebase console.

## Interest links (https://paperreels.zadcode.com/<slug>)

- **Files:** `app/web/well-known/assetlinks.json` (Android, both SHA-256: upload key and Play app signing key) and `app/web/well-known/apple-app-site-association` (iOS, `486D2GX846.com.zadcode.paperreels`, reserved paths excluded before `/*`, any path with a dot excluded). The edge worker serves them at `/.well-known/...` as `application/json` (no redirect, no HTML).
- **Android:** an `autoVerify` https intent filter for `paperreels.zadcode.com` in `AndroidManifest.xml`. It matches every path, so the app must open the reserved ones (privacy, terms, support, delete-account) in an in-app browser tab.
- **iOS:** `applinks:paperreels.zadcode.com` in `Runner.entitlements` and the Associated Domains capability in the project. The cloud-signed build (`-allowProvisioningUpdates`) should add the capability to the App ID by itself; if the export fails with a provisioning error, the owner ticks **Associated Domains** on the App ID in the developer portal.
- **CI:** `python3 tool/check_app_links.py` (both fingerprints present, AASA parses and excludes reserved paths before the catch-all, manifest filter, entitlement).
- **After the first deploy, verify:** `curl -s https://paperreels.zadcode.com/.well-known/assetlinks.json` and `.../apple-app-site-association` return the JSON with `content-type: application/json`; Google's check: `https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://paperreels.zadcode.com&relation=delegate_permission/common.handle_all_urls`.
- The **Play app signing** fingerprint only matches builds installed from Play; sideloaded release builds (upload key) match the first fingerprint.
