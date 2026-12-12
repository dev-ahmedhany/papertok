#!/usr/bin/env bash
# Store build of the web app into build/web. Usage: tool/build_web.sh
# From the environment (never commit them): SENTRY_DSN, SENTRY_RELEASE, GOOGLE_WEB_CLIENT_ID, APPLE_SERVICES_ID.
# Prints the API URLs found in the bundle and fails if any localhost address got in.
set -euo pipefail
cd "$(dirname "$0")/.."

# The Firebase files are not used on web (no web app config, push is mobile only), so FIREBASE_ENABLED=false.
source ../tool/firebase_files.sh
prepare_firebase .  # (prints a note when the files are missing; harmless here)

flutter build web --release --pwa-strategy=none --source-maps \
  --dart-define=API_BASE=https://paperreels.zadcode.com/v1 \
  --dart-define=ACCOUNTS_BASE=https://paperreels.zadcode.com/v1 \
  --dart-define=FIREBASE_ENABLED=false \
  --dart-define=SENTRY_DSN="${SENTRY_DSN:-}" \
  --dart-define=SENTRY_RELEASE="${SENTRY_RELEASE:-}" \
  --dart-define=GOOGLE_WEB_CLIENT_ID="${GOOGLE_WEB_CLIENT_ID:-}" \
  --dart-define=APPLE_SERVICES_ID="${APPLE_SERVICES_ID:-}"

js=build/web/main.dart.js
echo "API URLs in $js:"
(grep -oE 'https?://[A-Za-z0-9.-]+(:[0-9]+)?/v1' "$js" || true) | sort -u | sed 's/^/  /'
# grep exits 1 when nothing matches, which is the good case here
local_hits=$( (grep -oE 'localhost|127\.0\.0\.1|0\.0\.0\.0' "$js" || true) | wc -l | tr -d ' ')
echo "localhost references: $local_hits"
if [[ "$local_hits" != 0 ]]; then
  echo "error: the web bundle contains localhost addresses (must be 0)" >&2
  grep -oE '.{40}(localhost|127\.0\.0\.1).{40}' "$js" | head -5 >&2
  exit 1
fi
