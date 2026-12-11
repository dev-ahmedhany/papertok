#!/usr/bin/env bash
# Obfuscated store builds. Usage: tool/build_release.sh [android|ios|all]   (default: all)
# Reads SENTRY_DSN and SENTRY_RELEASE from the environment (never commit them).
# After the build, upload symbols with:  dart run sentry_dart_plugin
#   (needs SENTRY_ORG, SENTRY_AUTH_TOKEN, SENTRY_RELEASE in the environment)
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:-all}"
# Accounts: ACCOUNTS_BASE has a default; the Google client ids are optional (no id = no Google button);
# GOOGLE_WEB_CLIENT_ID (web) and APPLE_SERVICES_ID (Apple on Android/web) too: empty = that button is hidden.
# Push: Firebase is switched on only when the platform config files exist (they come from the presenter).
firebase=false
if [[ -f android/app/google-services.json && -f ios/Runner/GoogleService-Info.plist ]]; then
  firebase=true
else
  echo "note: Firebase config files missing -> building WITHOUT push notifications" >&2
fi

defines=(
  --dart-define=API_BASE=https://paperreels.zadcode.com/v1
  --dart-define=ACCOUNTS_BASE="${ACCOUNTS_BASE:-https://paperreels.zadcode.com/v1}"
  --dart-define=GOOGLE_SERVER_CLIENT_ID="${GOOGLE_SERVER_CLIENT_ID:-}"
  --dart-define=GOOGLE_IOS_CLIENT_ID="${GOOGLE_IOS_CLIENT_ID:-}"
  --dart-define=GOOGLE_WEB_CLIENT_ID="${GOOGLE_WEB_CLIENT_ID:-}"
  --dart-define=APPLE_SERVICES_ID="${APPLE_SERVICES_ID:-}"
  --dart-define=FIREBASE_ENABLED="$firebase"
  --dart-define=SENTRY_DSN="${SENTRY_DSN:-}"
  --dart-define=SENTRY_RELEASE="${SENTRY_RELEASE:-}"
)

if [[ "$target" == android || "$target" == all ]]; then
  # Gradle falls back to the DEBUG key without this file; never ship that to the store.
  [[ -f android/key.properties ]] || { echo "error: android/key.properties missing (release signing)" >&2; exit 1; }
  flutter build appbundle --release --obfuscate --split-debug-info=build/symbols/android "${defines[@]}"
fi
if [[ "$target" == ios || "$target" == all ]]; then
  flutter build ipa --release --obfuscate --split-debug-info=build/symbols/ios "${defines[@]}"
fi
