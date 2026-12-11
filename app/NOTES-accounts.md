# Accounts, sign-in and push: what is wired and what the presenter still has to do

Sign-in is **optional**: every feed, the player and the voice work signed out. An account only adds
synced saved papers, likes (for "For you") and the daily notification.

## Dart-defines (tool/build_release.sh passes them)
| Define | Default | Effect |
|---|---|---|
| `ACCOUNTS_BASE` | `https://paperreels.zadcode.com/v1` | accounts service (`/auth/*`, `/me/*`) |
| `GOOGLE_SERVER_CLIENT_ID` | empty | empty = no "Continue with Google" button |
| `GOOGLE_IOS_CLIENT_ID` | empty | needed too on iOS, else no Google button there |
| `FIREBASE_ENABLED` | false | the script sets it to true only if both Firebase files exist |

"Continue with Apple" is shown on iOS only. Google is hidden on web. Email-code sign-in always shows.

## Still to do by hand (could not be verified here: no Android SDK / Xcode on this machine)
1. **Firebase files**: `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`.
2. **Android**: apply the Google services Gradle plugin (only after the file exists). Add
   `id("com.google.gms.google-services") version "<latest>" apply false` to `android/settings.gradle.kts`
   and `id("com.google.gms.google-services")` to `android/app/build.gradle.kts`. I did not add it: it cannot be
   tested without the SDK, and a plugin/AGP mismatch would break the Android build for everyone.
3. **iOS capabilities**: `ios/Runner/Runner.entitlements` (push + Sign in with Apple) is wired into the
   three Runner build configurations. The App ID `com.zadcode.paperreels` needs both capabilities enabled
   in the developer portal; push also needs an APNs key uploaded in the Firebase console.
4. **Google on iOS**: add the reversed iOS client id as a URL scheme (`CFBundleURLTypes`) in `Info.plist`.
5. **Accounts service**: needs `GOOGLE_CLIENT_IDS` (Android, iOS and the server/web client id),
   `APPLE_AUDIENCES=com.zadcode.paperreels`, `ZEPTOMAIL_TOKEN`, `FCM_SERVICE_ACCOUNT` (see backend/accounts/DONE-accounts.md).

## Behaviour worth knowing
- **Sign out** also clears the saved list on this device (shared phones); it stays on the server.
  **Delete account** calls `DELETE /me` first and only clears local data if that succeeded.
- **Saved sync** merges on sign-in (server order first, then device-only items), then pushes every later change.
- **Likes** are optimistic and roll back if the server refuses. Like route used: `POST/DELETE /me/likes/{paper_id}`;
  "For you": `GET /me/for-you?cursor=&limit=` (same JSON shape as a feed page).
- **Push** is asked once per install, after sign-in, with an in-app explanation first ("Not now" asks again next sign-in).
  The token is registered with `POST /me/devices` and removed on sign-out.
- **Time zone**: Dart only gives an abbreviation, so the device zone sent is `Etc/GMT±N` (whole hours; half-hour zones fall
  back to UTC). Adding `flutter_timezone` would give the real IANA name and DST; it was not on the approved list.
- `firebase_messaging` 17 deprecates `getToken` in favour of installation ids, but the server sends to FCM registration
  tokens, so the deprecated calls are kept (marked with `ignore`).

## Wave 4: providers, offline-first likes, web

- The sign-in sheet calls `GET {ACCOUNTS_BASE}/auth/providers` (`{"email":true,"google":true,"apple":true}`; a `{"providers":[...]}` list also works) and shows a button only if the server flag AND the platform can do it. No method = a calm "Sign-in is being set up" note, never an error. If the call fails, the same note is shown.
- Extra defines: `GOOGLE_WEB_CLIENT_ID` (Google on web, via google_sign_in_web's own button; needs the direct `google_sign_in_web` dependency) and `APPLE_SERVICES_ID` (Apple on Android and web; redirect is `{ACCOUNTS_BASE}/auth/apple/callback`). Empty = hidden. `tool/build_release.sh` passes both.
- Likes, saved papers and "seen" ids are stored on the device (shared_preferences) and work signed out. "For you" signed out calls `POST {ACCOUNTS_BASE}/recommend` with `{likes, seen, cursor, limit}` (assumed to answer in the feed-page shape: `items`, `next_cursor`). Signed in it uses `/me/for-you`, falling back to `/recommend`.
- At sign-in the local likes are uploaded (union with the server's, no duplicates) and saved papers are merged, as before. Sign-out and delete-account clear local likes and saves.
- Not verified: the real Google web button and Apple web flow (need real client ids), and `/auth/providers` + `/recommend` against the real backend (only a fake server was used).
