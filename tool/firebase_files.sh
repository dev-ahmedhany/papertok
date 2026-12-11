# shellcheck shell=bash disable=SC2034
# Sourced by the build scripts. Copies the (secret, gitignored) Firebase config files into the app,
# then sets FIREBASE_ENABLED=true only when BOTH are in place:
#   app/android/app/google-services.json   app/ios/Runner/GoogleService-Info.plist
# They come from $PAPERREELS_FIREBASE_DIR (default ~/.config/paperreels-firebase) or, in CI, were already
# written there by the workflow from secrets. Never commit them (the repo is public).
prepare_firebase() {
  local app="$1" dir="${PAPERREELS_FIREBASE_DIR:-$HOME/.config/paperreels-firebase}"
  [[ -f "$dir/google-services.json" ]] && cp "$dir/google-services.json" "$app/android/app/google-services.json"
  [[ -f "$dir/GoogleService-Info.plist" ]] && cp "$dir/GoogleService-Info.plist" "$app/ios/Runner/GoogleService-Info.plist"
  if [[ -f "$app/android/app/google-services.json" && -f "$app/ios/Runner/GoogleService-Info.plist" ]]; then
    FIREBASE_ENABLED=true
  else
    FIREBASE_ENABLED=false
    echo "note: Firebase config files missing -> building WITHOUT push notifications" >&2
  fi
}
