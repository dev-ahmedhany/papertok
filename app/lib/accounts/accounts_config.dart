/// Account settings, all from --dart-define (see tool/build_release.sh). Empty = feature hidden.
const String accountsBase = String.fromEnvironment(
  'ACCOUNTS_BASE',
  defaultValue: 'https://paperreels.zadcode.com/v1',
);
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);
const String googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

/// Google on the web (the browser needs its own OAuth web client id).
const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Apple on Android and web: the Services ID and the redirect the accounts service handles.
const String appleServicesId = String.fromEnvironment('APPLE_SERVICES_ID');
const String appleRedirectUri = '$accountsBase/auth/apple/callback';

/// true only in builds made with the Firebase config files present (see tool/build_release.sh).
const bool firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');
