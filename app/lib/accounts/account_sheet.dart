import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import 'accounts_api.dart';
import 'auth_state.dart';

/// The "You" sheet: sign in (optional!) or manage the account.
Future<void> showAccountSheet(
  BuildContext context,
  AuthState auth,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: const Color(0xFF14141C),
  showDragHandle: true,
  // On a desktop browser the sheet is a centred column, not a full-width slab.
  constraints: const BoxConstraints(maxWidth: 480),
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AccountSheet(auth: auth),
  ),
);

String _errorText(Object e) {
  final code = e is AccountsException ? e.code : '';
  return switch (code) {
    'bad_code' ||
    'bad_token' => 'That code is not right. Check it and try again.',
    'too_many_tries' => 'Too many tries. Ask for a new code.',
    'network_error' => 'No connection. Check your internet and try again.',
    'mail_not_configured' => 'Email sign-in is not available right now.',
    _ => 'Something went wrong. Please try again.',
  };
}

class AccountSheet extends StatefulWidget {
  const AccountSheet({super.key, required this.auth});
  final AuthState auth;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

enum _Step { choose, email, code }

class _AccountSheetState extends State<AccountSheet> {
  _Step _step = _Step.choose;
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  late final Future<Providers> _providers = auth.loadProviders();

  AuthState get auth => widget.auth;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Runs [job] with a spinner and a visible error line (never colour alone: it has an icon + text).
  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  void _closeIfSignedIn() {
    if (auth.signedIn && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: ListenableBuilder(
        listenable: auth,
        builder: (context, _) =>
            auth.signedIn ? _signedIn(context) : _signedOut(context),
      ),
    ),
  );

  // --- signed out ------------------------------------------------------------

  Widget _signedOut(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text('Sign in to PaperReels', style: display(22)),
      ),
      const SizedBox(height: 8),
      Text(
        'Optional. Everything works without an account. Signing in adds synced '
        'saved papers, likes that shape “For you”, and a daily top-paper notification.',
        style: body(14, color: Colors.white70, height: 1.35),
      ),
      const SizedBox(height: 18),
      FutureBuilder<Providers>(
        future: _providers,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Semantics(
              liveRegion: true,
              label: 'Checking sign-in options',
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              ),
            );
          }
          final p = snap.data!;
          final apple = p.apple && auth.social.appleAvailable;
          final google = p.google && auth.social.googleAvailable;
          // Only methods that can work are offered; if there are none, say so calmly.
          if (!p.email && !apple && !google) return _notReady();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._stepWidgets(p, apple: apple, google: google),
              if (_error != null) _errorLine(_error!),
            ],
          );
        },
      ),
    ],
  );

  Widget _notReady() => Semantics(
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 20, color: Colors.white70),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Sign-in is being set up. Your likes and saved papers stay on this device for now.',
            style: body(14, color: Colors.white70, height: 1.35),
          ),
        ),
      ],
    ),
  );

  List<Widget> _stepWidgets(
    Providers p, {
    required bool apple,
    required bool google,
  }) {
    switch (_step) {
      case _Step.choose:
        final webGoogle = google
            ? auth.social.googleWebButton((t) async {
                await _run(() => auth.signInWithGoogleToken(t));
                _closeIfSignedIn();
              })
            : null;
        return [
          if (apple)
            _bigButton(Icons.apple, 'Continue with Apple', () async {
              await _run(() async {
                await auth.signInWithApple();
              });
              _closeIfSignedIn();
            }),
          if (webGoogle != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: webGoogle,
            )
          else if (google)
            _bigButton(
              Icons.g_mobiledata_rounded,
              'Continue with Google',
              () async {
                await _run(() async {
                  await auth.signInWithGoogle();
                });
                _closeIfSignedIn();
              },
            ),
          if (p.email)
            _bigButton(Icons.mail_outline_rounded, 'Continue with email', () {
              setState(() {
                _step = _Step.email;
                _error = null;
              });
            }),
        ];
      case _Step.email:
        return [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email address',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          _bigButton(Icons.send_rounded, 'Send me a code', () async {
            if (!_email.text.contains('@')) {
              setState(() => _error = 'Enter a valid email address.');
              return;
            }
            await _run(() async {
              await auth.sendEmailCode(_email.text);
              setState(() => _step = _Step.code);
            });
          }),
          _backLink(),
        ];
      case _Step.code:
        return [
          Text(
            'We sent a 6-digit code to ${_email.text.trim()}.',
            style: body(14, color: Colors.white70),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(
              labelText: '6-digit code',
              border: OutlineInputBorder(),
            ),
          ),
          _bigButton(Icons.check_rounded, 'Verify and sign in', () async {
            if (_code.text.trim().length != 6) {
              setState(() => _error = 'Enter the 6-digit code.');
              return;
            }
            await _run(() => auth.verifyEmailCode(_email.text, _code.text));
            _closeIfSignedIn();
          }),
          _backLink(),
        ];
    }
  }

  Widget _bigButton(IconData icon, String label, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      enabled: !_busy,
      onTap: _busy ? null : onTap,
      child: Tooltip(
        message: label,
        child: FilledButton.icon(
          onPressed: _busy ? null : onTap,
          icon: Icon(icon),
          label: Text(label),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ),
    ),
  );

  Widget _backLink() => Align(
    alignment: Alignment.centerLeft,
    child: Tooltip(
      message: 'Other sign-in options',
      child: TextButton.icon(
        onPressed: _busy
            ? null
            : () => setState(() {
                _step = _Step.choose;
                _error = null;
              }),
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Other options'),
      ),
    ),
  );

  Widget _errorLine(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: Colors.orangeAccent,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Error: $text',
              style: body(13, color: Colors.orangeAccent),
            ),
          ),
        ],
      ),
    ),
  );

  // --- signed in -------------------------------------------------------------

  Widget _signedIn(BuildContext context) {
    final a = auth.account!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('You', style: display(22))),
        const SizedBox(height: 8),
        Semantics(
          label: 'Signed in as ${a.label}',
          child: Text(
            a.name.isNotEmpty ? '${a.name}\n${a.email}' : a.email,
            style: body(15, color: Colors.white70, height: 1.35),
          ),
        ),
        const SizedBox(height: 18),
        _bigButton(Icons.logout_rounded, 'Sign out', () async {
          await _run(auth.signOut);
          if (mounted) Navigator.of(this.context).pop();
        }),
        _bigButton(Icons.delete_forever_rounded, 'Delete account', () async {
          if (!await _confirmDelete(context)) return;
          await _run(auth.deleteAccount);
          if (mounted && !auth.signedIn) Navigator.of(this.context).pop();
        }),
        if (_error != null) _errorLine(_error!),
      ],
    );
  }

  /// Two steps, so it cannot happen by accident.
  Future<bool> _confirmDelete(BuildContext context) async {
    Future<bool> ask(String title, String text, String yes) async =>
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(text),
            actions: [
              Tooltip(
                message: 'Cancel',
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
              ),
              Tooltip(
                message: yes,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(yes),
                ),
              ),
            ],
          ),
        ) ??
        false;
    if (!await ask(
      'Delete your account?',
      'This removes your account, synced saved papers, likes and notification settings from our servers.',
      'Continue',
    )) {
      return false;
    }
    if (!context.mounted) return false;
    return ask(
      'This cannot be undone',
      'Your account and its data will be deleted permanently. Delete it now?',
      'Delete forever',
    );
  }
}
