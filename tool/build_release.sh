#!/usr/bin/env bash
# Release build for the stores: obfuscated, with Dart debug symbols split out.
#
#   tool/build_release.sh android   -> app/build/app/outputs/bundle/release/app-release.aab
#   tool/build_release.sh ios       -> app/build/ios/ipa/*.ipa  (needs the ASC_* + APPLE_TEAM_ID env, see below)
#
# Dart symbols (needed to read obfuscated stack traces) go to app/build/symbols/<platform>.
# Optional env: API_BASE, SENTRY_DSN. If $GITHUB_ENV exists, SENTRY_RELEASE is written to it.
# iOS signing env: APPLE_TEAM_ID, ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (path to the AuthKey .p8).
set -euo pipefail

platform="${1:-}"
case "$platform" in android | ios) ;; *)
  echo "usage: $0 android|ios" >&2
  exit 2
  ;;
esac

here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../app"
source "$here/firebase_files.sh"
prepare_firebase .

version=$(grep -E '^version:' pubspec.yaml | awk '{print $2}')   # e.g. 1.0.0+1
release="papertok@${version}"
symbols="build/symbols/${platform}"
mkdir -p "$symbols"
echo "build_release: $platform, release $release"
[ -n "${GITHUB_ENV:-}" ] && echo "SENTRY_RELEASE=$release" >> "$GITHUB_ENV"

flags=(
  --release
  --obfuscate
  "--split-debug-info=$symbols"
  "--dart-define=API_BASE=${API_BASE:-https://paperreels.zadcode.com/v1}"
  "--dart-define=ACCOUNTS_BASE=${ACCOUNTS_BASE:-https://paperreels.zadcode.com/v1}"
  "--dart-define=GOOGLE_SERVER_CLIENT_ID=${GOOGLE_SERVER_CLIENT_ID:-}"
  "--dart-define=GOOGLE_IOS_CLIENT_ID=${GOOGLE_IOS_CLIENT_ID:-}"
  "--dart-define=GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID:-}"
  "--dart-define=APPLE_SERVICES_ID=${APPLE_SERVICES_ID:-}"
  "--dart-define=FIREBASE_ENABLED=$FIREBASE_ENABLED"
  "--dart-define=SENTRY_DSN=${SENTRY_DSN:-}"
  "--dart-define=SENTRY_RELEASE=$release"
)

flutter pub get

if [ "$platform" = android ]; then
  flutter build appbundle "${flags[@]}"
  ls -l build/app/outputs/bundle/release/app-release.aab
  exit 0
fi

# ---- iOS ----
: "${APPLE_TEAM_ID:?APPLE_TEAM_ID is required}"
: "${ASC_KEY_ID:?ASC_KEY_ID is required}"
: "${ASC_ISSUER_ID:?ASC_ISSUER_ID is required}"
: "${ASC_KEY_PATH:?ASC_KEY_PATH is required}"

# Everything below is logged, and on failure the real errors are printed as GitHub annotations
# (so they can be read without downloading the job log).
mkdir -p build/ios
xclog=build/ios/xcodebuild.log
: > "$xclog"
logged() { "$@" 2>&1 | tee -a "$xclog"; }   # pipefail makes this fail when the command fails
annotate_failure() {
  [ -n "${GITHUB_ACTIONS:-}" ] || return 0
  grep -E "error:|\*\* (ARCHIVE|EXPORT|BUILD) FAILED|No profile|No signing|requires a development team|rovisioning|entitlement" "$xclog" \
    | sort -u | head -8 | while IFS= read -r l; do echo "::error::${l:0:400}"; done || true
  echo "::error::last lines: $(tail -n 12 "$xclog" | tr '\n' '|' | cut -c1-900)"
}
# shellcheck disable=SC2154
trap 'rc=$?; [ $rc -ne 0 ] && annotate_failure; exit $rc' EXIT

# 1. Flutter build (no signing): compiles Dart obfuscated and writes the obfuscation
#    options into ios/Flutter/Generated.xcconfig, which the archive below reuses.
logged flutter build ios --no-codesign "${flags[@]}"

auth=(
  -allowProvisioningUpdates
  -authenticationKeyPath "$ASC_KEY_PATH"
  -authenticationKeyID "$ASC_KEY_ID"
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
)

# 2. Archive with automatic signing through the App Store Connect API key.
rm -rf build/ios/Runner.xcarchive build/ios/ipa
logged xcodebuild archive \
  -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
  -archivePath build/ios/Runner.xcarchive \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic \
  "${auth[@]}"

# 3. Export the .ipa for App Store Connect / TestFlight.
cat > build/ios/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>teamID</key><string>${APPLE_TEAM_ID}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>destination</key><string>export</string>
  <key>uploadSymbols</key><true/>
</dict></plist>
PLIST
logged xcodebuild -exportArchive \
  -archivePath build/ios/Runner.xcarchive \
  -exportPath build/ios/ipa \
  -exportOptionsPlist build/ios/ExportOptions.plist \
  "${auth[@]}"
ls -l build/ios/ipa/*.ipa
