import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'accounts_config.dart';
import 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';

class AppleCredential {
  const AppleCredential(this.identityToken, this.name);
  final String identityToken;
  final String? name;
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
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        webAuthenticationOptions:
            (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ||
                appleServicesId.isEmpty
            ? null
            : WebAuthenticationOptions(
                clientId: appleServicesId,
                redirectUri: Uri.parse(appleRedirectUri),
              ),
      );
      final token = c.identityToken;
      if (token == null) return null;
      final name = [c.givenName, c.familyName].whereType<String>().join(' ');
      return AppleCredential(token, name.isEmpty ? null : name);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }
}
