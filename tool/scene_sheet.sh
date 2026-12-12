#!/usr/bin/env bash
# Screenshot sheets of one scene family at text scale 1.0 and 2.0 (no web build needed).
#   tool/scene_sheet.sh story            ->  ~/coord/wave6-shots/story/story-text1.0.png, story-text2.0.png
#   tool/scene_sheet.sh charts /tmp/out  ->  another output folder
# Needs once: Space Grotesk and Inter in ~/.cache/papertok-fonts (the test tells you how if missing).
set -euo pipefail
family="${1:?usage: tool/scene_sheet.sh <family> [output-dir]}"
cd "$(dirname "$0")/../app"
export SHEET_FAMILY="$family"
[ -n "${2:-}" ] && export SHEET_OUT="$2"
# google_fonts complains loudly in tests (it cannot download); the fonts come from disk, so hide that noise.
flutter test test/tool/scene_sheet_test.dart 2>&1 | grep -E '^wrote|All tests passed|Some tests failed|Missing|No such|reason:|Expected|Failed|EXCEPTION' || true
ls "${SHEET_OUT:-$HOME/coord/wave6-shots/$family}"
