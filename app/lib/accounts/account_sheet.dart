import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'accounts_api.dart';
import 'auth_state.dart';

/// The "You" sheet: sign in (optional!) or manage the account, and the UI language. The same
/// content is the You tab of the bottom bar ([AccountSheet.inPage]).
Future<void> showAccountSheet(
  BuildContext context,
  AuthState auth, {
  LanguageController? language,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: const Color(0xFF14141C),
  showDragHandle: true,
  // On a desktop browser the sheet is a centred column, not a full-width slab.
  constraints: const BoxConstraints(maxWidth: 480),
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: AccountSheet(auth: auth, language: language),
  ),
);

String _errorText(AppLocalizations l, Object e) {
  final code = e is AccountsException ? e.code : '';
  return switch (code) {
    'bad_code' || 'bad_token' => l.errorBadCode,
    'too_many_tries' => l.errorTooManyTries,
    'network_error' => l.errorNetwork,
    'mail_not_configured' => l.errorMailNotConfigured,
    _ => l.errorGeneric,
  };
}

class AccountSheet extends StatefulWidget {
  const AccountSheet({
    super.key,
    required this.auth,
    this.language,
    this.inPage = false,
  });
  final AuthState auth;

  /// Shown as the You tab (a page), not as a sheet: nothing to close after sign-in or sign-out.
  final bool inPage;

  /// Where the Language row stores the choice (tests pass their own; the app uses [appLanguage]).
  final LanguageController? language;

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
      if (mounted) setState(() => _error = _errorText(context.l10n, e));
    }
    if (mounted) setState(() => _busy = false);
  }

  void _closeIfSignedIn() {
    if (auth.signedIn && mounted && !widget.inPage) Navigator.of(context).pop();
  }

  /// After sign-out / delete the sheet closes; the You tab just shows the signed-out state.
  void _closeSheet() {
    if (mounted && !widget.inPage) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListenableBuilder(
            listenable: auth,
            builder: (context, _) =>
                auth.signedIn ? _signedIn(context) : _signedOut(context),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Colors.white24),
          const SizedBox(height: 6),
          LanguageRow(language: widget.language),
        ],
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
        child: Text(context.l10n.signInTitle, style: display(22)),
      ),
      const SizedBox(height: 8),
      Text(
        context.l10n.signInIntro,
        style: body(14, color: Colors.white70, height: 1.35),
      ),
      const SizedBox(height: 18),
      FutureBuilder<Providers>(
        future: _providers,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Semantics(
              liveRegion: true,
              label: context.l10n.checkingSignIn,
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
            context.l10n.signInNotReady,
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
    final l = context.l10n;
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
            _bigButton(Icons.apple, l.continueWithApple, () async {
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
              l.continueWithGoogle,
              () async {
                await _run(() async {
                  await auth.signInWithGoogle();
                });
                _closeIfSignedIn();
              },
            ),
          if (p.email)
            _bigButton(Icons.mail_outline_rounded, l.continueWithEmail, () {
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
            // An email address is always written left to right, also in Arabic.
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: l.emailAddress,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          _bigButton(Icons.send_rounded, l.sendCode, () async {
            if (!_email.text.contains('@')) {
              setState(() => _error = l.enterValidEmail);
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
            // In a right-to-left sentence the address is isolated, so its dots and @ stay put.
            l.codeSent(
              isRtl(context)
                  ? '\u2068${_email.text.trim()}\u2069'
                  : _email.text.trim(),
            ),
            style: body(14, color: Colors.white70),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: l.codeLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          _bigButton(Icons.check_rounded, l.verifyAndSignIn, () async {
            if (_code.text.trim().length != 6) {
              setState(() => _error = l.enterCode);
              return;
            }
            await _run(() => auth.verifyEmailCode(_email.text, _code.text));
            _closeIfSignedIn();
          }),
          _backLink(),
        ];
    }
  }

  /// [mirror]: the icon points the reading way (sign out), so it flips in right-to-left languages.
  Widget _bigButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool mirror = false,
  }) => Padding(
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
          icon: Transform.flip(
            flipX: mirror && isRtl(context),
            child: Icon(icon),
          ),
          label: Text(label),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ),
    ),
  );

  Widget _backLink() => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Tooltip(
      message: context.l10n.otherSignInOptions,
      child: TextButton.icon(
        onPressed: _busy
            ? null
            : () => setState(() {
                _step = _Step.choose;
                _error = null;
              }),
        icon: const Icon(Icons.arrow_back_rounded),
        label: Text(context.l10n.otherOptions),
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
              context.l10n.errorLine(text),
              style: body(13, color: Colors.orangeAccent),
            ),
          ),
        ],
      ),
    ),
  );

  // --- signed in -------------------------------------------------------------

  Widget _signedIn(BuildContext context) {
    final l = context.l10n;
    final a = auth.account!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(l.youTitle, style: display(22))),
        const SizedBox(height: 8),
        Semantics(
          label: l.signedInAs(a.label),
          child: Text(
            a.name.isNotEmpty ? '${a.name}\n${a.email}' : a.email,
            style: body(15, color: Colors.white70, height: 1.35),
          ),
        ),
        const SizedBox(height: 18),
        _bigButton(Icons.logout_rounded, l.signOut, () async {
          await _run(auth.signOut);
          _closeSheet();
        }, mirror: true),
        _bigButton(Icons.delete_forever_rounded, l.deleteAccount, () async {
          if (!await _confirmDelete(context)) return;
          await _run(auth.deleteAccount);
          if (!auth.signedIn) _closeSheet();
        }),
        if (_error != null) _errorLine(_error!),
      ],
    );
  }

  /// Two steps, so it cannot happen by accident.
  Future<bool> _confirmDelete(BuildContext context) async {
    final l = context.l10n;
    Future<bool> ask(String title, String text, String yes) async =>
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(text),
            actions: [
              Tooltip(
                message: l.cancel,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.cancel),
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
      l.deleteAccountTitle,
      l.deleteAccountBody,
      l.continueLabel,
    )) {
      return false;
    }
    if (!context.mounted) return false;
    return ask(l.deleteForeverTitle, l.deleteForeverBody, l.deleteForever);
  }
}

/// A language's name in its own script, marked with its locale: the right glyphs (Japanese vs
/// Chinese forms) and the right screen-reader voice, whatever the UI language is.
Widget _nativeName(String code, TextStyle style) {
  final name = appLanguages[code]!;
  return Semantics(
    attributedLabel: AttributedString(
      name,
      attributes: [
        LocaleStringAttribute(
          range: TextRange(start: 0, end: name.length),
          locale: Locale(code),
        ),
      ],
    ),
    excludeSemantics: true,
    child: Text(name, locale: Locale(code), style: style),
  );
}

/// "Language: English" in the You sheet; opens the list of the ten languages. The choice is stored
/// on this device and applied at once (the feed reloads in the new language).
class LanguageRow extends StatelessWidget {
  const LanguageRow({super.key, this.language});
  final LanguageController? language;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final code = context.langCode;
    return Semantics(
      button: true,
      label: l.languageRowLabel(appLanguages[code]!),
      excludeSemantics: true,
      onTap: () => showLanguagePicker(context, language: language),
      child: Tooltip(
        message: l.language,
        child: InkWell(
          key: const ValueKey('language-row'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => showLanguagePicker(context, language: language),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              // The current language sits at the end, next to the chevron; the label takes the rest.
              child: LayoutBuilder(
                builder: (context, c) => Row(
                  children: [
                    const Icon(Icons.translate_rounded, color: Colors.white70),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l.language,
                        style: body(15, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.45),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _nativeName(
                          code,
                          body(15, color: Colors.white70),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white54,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The ten languages, each in its own script; the current one has a check mark (never colour alone).
Future<void> showLanguagePicker(
  BuildContext context, {
  LanguageController? language,
}) => showDialog<void>(
  context: context,
  builder: (ctx) {
    final current = ctx.langCode;
    return SimpleDialog(
      // Narrow phone with big text: use the width, and never break a name inside a word.
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      title: Semantics(
        header: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(ctx.l10n.language),
        ),
      ),
      children: [
        for (final code in appLanguages.keys)
          Semantics(
            button: true,
            selected: code == current,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              key: ValueKey('language-$code'),
              onTap: () {
                Navigator.pop(ctx);
                (language ?? appLanguage).select(code);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: _nativeName(
                            code,
                            body(
                              17,
                              weight: code == current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      if (code == current)
                        const Icon(Icons.check_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  },
);
