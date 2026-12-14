import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'app_config.dart';
import 'update_action.dart';

const _dismissedKey = 'update_banner_dismissed_build';
const recheckEvery = Duration(hours: 6);

/// Wraps the whole app. Below `min_build`: a blocking "Update PaperReels" page.
/// Below `latest_build`: a dismissible banner, shown once per latest_build.
/// Any failure to fetch the config means the app opens normally.
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.child,
    this.client,
    this.buildNumber,
    this.platform,
    this.now,
    this.openStore,
  });
  final Widget child;
  final http.Client? client; // tests pass a fake
  final Future<int?> Function()? buildNumber;
  final String? platform;
  final DateTime Function()? now;
  final Future<void> Function(String url)? openStore;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  AppConfig? _blocking;
  AppConfig? _banner;
  DateTime? _lastCheck;

  DateTime _now() => (widget.now ?? DateTime.now)();

  String get _platform =>
      widget.platform ??
      (kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase());

  /// The UI language (sent as `lang=`, so the server can word its message for it).
  String? _lang;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.langCode;
    if (lang == _lang) return;
    _lang = lang;
    _check(); // first build, and again when the language changes
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _lastCheck;
    if (last == null || _now().difference(last) >= recheckEvery) _check();
  }

  Future<int?> _build() async {
    if (widget.buildNumber != null) return widget.buildNumber!();
    try {
      return int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    } catch (_) {
      return null;
    }
  }

  Future<void> _check() async {
    _lastCheck = _now();
    final build = await _build();
    if (build == null) return;
    final cfg = await fetchAppConfig(
      platform: _platform,
      build: build,
      client: widget.client,
      lang: _lang ?? 'en',
    );
    if (cfg == null || !mounted) return;
    storeLive.value = cfg.storeLive;
    if (cfg.mustUpdate(build)) {
      setState(() => _blocking = cfg);
      return;
    }
    AppConfig? banner;
    if (cfg.canUpdate(build)) {
      final prefs = await SharedPreferences.getInstance();
      if ((prefs.getInt(_dismissedKey) ?? 0) < cfg.latestBuild) banner = cfg;
    }
    if (mounted) {
      setState(() {
        _blocking = null;
        _banner = banner;
      });
    }
  }

  Future<void> _dismissBanner() async {
    final b = _banner;
    setState(() => _banner = null);
    if (b == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dismissedKey, b.latestBuild);
  }

  Future<void> _update(AppConfig cfg) =>
      updateApp(cfg.storeUrl, open: widget.openStore);

  @override
  Widget build(BuildContext context) {
    final blocking = _blocking;
    if (blocking != null) {
      return _UpdatePage(cfg: blocking, onUpdate: () => _update(blocking));
    }
    final banner = _banner;
    if (banner == null) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            child: _UpdateBanner(
              cfg: banner,
              onUpdate: () => _update(banner),
              onDismiss: _dismissBanner,
            ),
          ),
        ),
      ],
    );
  }
}

String _message(AppLocalizations l, AppConfig cfg) =>
    cfg.message.isNotEmpty ? cfg.message : l.updateDefaultMessage;

class _UpdatePage extends StatelessWidget {
  const _UpdatePage({required this.cfg, required this.onUpdate});
  final AppConfig cfg;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          // scrolls when the text is huge (text x2.0 on a 280 px phone)
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.system_update_rounded, size: 64),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(
                      l.updateTitle,
                      textAlign: TextAlign.center,
                      style: display(26),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _message(l, cfg),
                    textAlign: TextAlign.center,
                    style: body(16, color: Colors.white70, height: 1.35),
                  ),
                  const SizedBox(height: 24),
                  Tooltip(
                    message: updateLabel(l),
                    child: FilledButton.icon(
                      onPressed: onUpdate,
                      icon: Icon(
                        kIsWeb
                            ? Icons.refresh_rounded
                            : Icons.open_in_new_rounded,
                      ),
                      label: Text(updateLabel(l)),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(220, 52),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({
    required this.cfg,
    required this.onUpdate,
    required this.onDismiss,
  });
  final AppConfig cfg;
  final VoidCallback onUpdate, onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Text(
      l.updateBanner(_message(l, cfg)),
      style: body(13, color: Colors.white),
    );
    final update = Tooltip(
      message: updateLabel(l),
      child: TextButton(onPressed: onUpdate, child: Text(updateLabel(l))),
    );
    final close = Tooltip(
      message: l.dismissUpdate,
      child: IconButton(
        onPressed: onDismiss,
        icon: const Icon(Icons.close_rounded),
      ),
    );
    // With big text (or a long translation) the button no longer fits beside the text: stack it.
    final big = MediaQuery.textScalerOf(context).scale(13) > 17;
    return Material(
      color: const Color(0xFF1F1B3A),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
          child: big
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.system_update_rounded, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: text),
                        close,
                      ],
                    ),
                    update,
                  ],
                )
              : Row(
                  children: [
                    const Icon(Icons.system_update_rounded, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: text),
                    update,
                    close,
                  ],
                ),
        ),
      ),
    );
  }
}
