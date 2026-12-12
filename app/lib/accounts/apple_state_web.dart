import 'package:web/web.dart' as web;

const _key = 'paperreels_apple_state';

/// sessionStorage keeps the state if the page is reloaded by the redirect, but not across tabs.
void saveAppleState(String state) =>
    web.window.sessionStorage.setItem(_key, state);
String? readAppleState() => web.window.sessionStorage.getItem(_key);
void clearAppleState() => web.window.sessionStorage.removeItem(_key);
