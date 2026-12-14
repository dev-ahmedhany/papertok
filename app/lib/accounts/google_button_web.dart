import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

import '../l10n/l10n.dart';

Future<void>? _init;

/// index.html holds Google's script back; this lets it load (only once the sign-in sheet shows
/// the Google button and a web client id is configured).
void _releaseGoogleScript() {
  if (globalContext.has('paperreelsLoadGsi')) {
    globalContext.callMethod('paperreelsLoadGsi'.toJS);
  }
}

/// Google's own "Sign in with Google" button for browsers. The id token arrives on
/// `authenticationEvents`, not from a call, so the button reports it through [onIdToken].
Widget? buildGoogleWebButton(
  String clientId,
  void Function(String) onIdToken,
) => _GoogleWebButton(clientId, onIdToken);

class _GoogleWebButton extends StatefulWidget {
  const _GoogleWebButton(this.clientId, this.onIdToken);
  final String clientId;
  final void Function(String) onIdToken;

  @override
  State<_GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<_GoogleWebButton> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _sub;
  late final Future<void> _ready = _init ??= _start();

  Future<void> _start() {
    _releaseGoogleScript();
    return GoogleSignIn.instance.initialize(clientId: widget.clientId);
  }

  @override
  void initState() {
    super.initState();
    _sub = GoogleSignIn.instance.authenticationEvents.listen((e) {
      if (e is GoogleSignInAuthenticationEventSignIn) {
        final t = e.user.authentication.idToken;
        if (t != null) widget.onIdToken(t);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.l10n.continueWithGoogle,
    child: FutureBuilder<void>(
      future: _ready,
      builder: (_, snap) => snap.connectionState == ConnectionState.done
          // Google draws its own button text: ask for it in the UI language.
          ? Center(
              child: web.renderButton(
                configuration: web.GSIButtonConfiguration(
                  locale: context.langCode,
                ),
              ),
            )
          : const SizedBox(height: 44),
    ),
  );
}
