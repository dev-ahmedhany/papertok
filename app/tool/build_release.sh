#!/usr/bin/env bash
# Obfuscated store builds. Usage: tool/build_release.sh [android|ios|all]   (default: all)
# Reads SENTRY_DSN and SENTRY_RELEASE from the environment (never commit them).
# After the build, upload symbols with:  dart run sentry_dart_plugin
#   (needs SENTRY_ORG, SENTRY_AUTH_TOKEN, SENTRY_RELEASE in the environment)
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:-all}"
defines=(
  --dart-define=API_BASE=https://papertok.dev-ahmedhany.workers.dev/v1
  --dart-define=SENTRY_DSN="${SENTRY_DSN:-}"
  --dart-define=SENTRY_RELEASE="${SENTRY_RELEASE:-}"
)

if [[ "$target" == android || "$target" == all ]]; then
  flutter build appbundle --release --obfuscate --split-debug-info=build/symbols/android "${defines[@]}"
fi
if [[ "$target" == ios || "$target" == all ]]; then
  flutter build ipa --release --obfuscate --split-debug-info=build/symbols/ios "${defines[@]}"
fi
