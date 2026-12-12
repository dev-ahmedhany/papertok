import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'accounts_config.dart';
import 'apple_state_stub.dart'
    if (dart.library.js_interop) 'apple_state_web.dart';
import 'sha256.dart';
import 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';

class AppleCredential {
  const AppleCredential(
    this.identityToken,
    this.name, {
    this.nonce,
    this.authorizationCode,
  });
  final String identityToken;
  final String? name;

  /// The RAW nonce: Apple got its sha256, the server checks the token's claim against it.
  final String? nonce;

  /// Lets the server revoke the Apple token when the account is deleted.
  final String? authorizationCode;
}

/// The web/Android Apple flow came back with a `state` we did not start (possible CSRF).
class AppleStateMismatch implements Exception {
  @override
  String toString() => 'Apple sign-in was rejected (state mismatch).';
}

/// Random URL-safe text from the system's secure generator.
String randomToken([int bytes = 24, Random? random]) {
  final r = random ?? Random.secure();
  return base64Url
      .encode([for (var i = 0; i < bytes; i++) r.nextInt(256)])
      .replaceAll('=', '');
}

/// The browser flow's state: starts with "web" (the server's callback uses that to tell the
/// browser flow apart) and is random.
String newAppleState([Random? random]) => 'web${randomToken(24, random)}';

/// Throws [AppleStateMismatch] unless the returned state is exactly the one we saved.
void checkAppleState(String? saved, String? returned) {
  if (saved == null || returned == null || saved != returned) {
    throw AppleStateMismatch();
  }
}

/// Google / Apple sign-in behind an interface (fakes in tests). Each method returns
/// null when the user cancels.
abstract class SocialSignIn {
  bool get googleAvailable;
  bool get appleAvailable;
  Future<String?> googleIdToken();
  Future<AppleCredential?> apple();

  /// On the web Google draws its own button; this returns it (null = use a normal button).
  Widget? googleWebButton(void Function(String idToken) onIdToken) => null;
}

class PlatformSocialSignIn implements SocialSignIn {
  bool _googleReady = false;

  // Google needs a client id for the platform; no id = no button.
  @override
  bool get googleAvailable => kIsWeb
      ? googleWebClientId.isNotEmpty
      : googleServerClientId.isNotEmpty &&
            (defaultTargetPlatform != TargetPlatform.iOS ||
                googleIosClientId.isNotEmpty);

  // Apple is native on iOS; Android and web go through the browser and need the Services ID.
  @override
  bool get appleAvailable =>
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ||
      appleServicesId.isNotEmpty;

  @override
  Widget? googleWebButton(void Function(String idToken) onIdToken) =>
      kIsWeb ? buildGoogleWebButton(googleWebClientId, onIdToken) : null;

  @override
  Future<String?> googleIdToken() async {
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize(
        serverClientId: googleServerClientId,
        clientId: googleIosClientId.isEmpty ? null : googleIosClientId,
      );
      _googleReady = true;
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<AppleCredential?> apple() async {
    final browserFlow =
        !((!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ||
            appleServicesId.isEmpty);
    final rawNonce = randomToken(32);
    final state = browserFlow ? newAppleState() : null;
    if (state != null) saveAppleState(state);
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256Hex(
          rawNonce,
        ), // Apple puts this in the token; we send the raw one
        state: state,
        webAuthenticationOptions: !browserFlow
            ? null
            : WebAuthenticationOptions(
                clientId: appleServicesId,
                redirectUri: Uri.parse(appleRedirectUri),
              ),
      );
      if (state != null) {
        final saved = readAppleState();
        clearAppleState();
        checkAppleState(saved, c.state);
      }
      final token = c.identityToken;
      if (token == null) return null;
      final name = [c.givenName, c.familyName].whereType<String>().join(' ');
      return AppleCredential(
        token,
        name.isEmpty ? null : name,
        nonce: rawNonce,
        authorizationCode: c.authorizationCode,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      clearAppleState();
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }
}
