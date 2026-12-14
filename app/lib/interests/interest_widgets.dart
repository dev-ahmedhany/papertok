import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import '../update/app_config.dart' as config;
import 'interest.dart';

/// One-time card after an interest was picked. Returns true if the user chose "Remove".
/// The interest's texts come from the server in the UI language; the frame is ours.
Future<bool> showInterestWelcome(BuildContext context, Interest i) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final l = ctx.l10n;
        return AlertDialog(
          scrollable: true,
          // a narrow phone with big text (or a long translation): use the width
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          title: Semantics(
            header: true,
            child: Text(
              i.audience.isEmpty
                  ? l.welcomePickedForYou
                  : l.welcomePickedFor(i.audience),
            ),
          ),
          // The headline, then "Change anytime." as its own line (works whatever the headline's
          // closing punctuation is in its language).
          content: Text(
            '${i.headline.isEmpty ? l.welcomeDefaultHeadline : i.headline}\n${l.welcomeChangeAnytime}',
          ),
          actions: [
            Tooltip(
              message: l.welcomeRemoveTooltip(i.title),
              child: TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.remove),
              ),
            ),
            Tooltip(
              message: l.welcomeKeepTooltip(i.title),
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.gotIt),
              ),
            ),
          ],
        );
      },
    ) ??
    false;

const _playId = 'com.zadcode.paperreels';
const appStoreUrl = 'https://apps.apple.com/app/id6845496455';

/// The Play link carries the interest, so a fresh install opens on it (install referrer).
String playStoreUrl(String? slug) =>
    'https://play.google.com/store/apps/details?id=$_playId${slug == null ? '' : '&referrer=${Uri.encodeComponent('interest=$slug')}'}';

const _dismissedKey = 'get_app_bar_dismissed';

/// On the web on a phone: "Get the app". Dismissible; the choice is remembered.
class GetAppBar extends StatefulWidget {
  const GetAppBar({
    super.key,
    this.slug,
    this.platform,
    this.web,
    this.open,
    this.storeLive,
  });
  final String? slug;
  final TargetPlatform? platform; // tests
  final bool? web; // tests
  final Future<void> Function(String url)? open;
  final ValueListenable<bool>?
  storeLive; // tests; default: the app-config flag `store_live`

  @override
  State<GetAppBar> createState() => _GetAppBarState();
}

class _GetAppBarState extends State<GetAppBar> {
  bool _dismissed = true; // hidden until we know

  TargetPlatform get _platform => widget.platform ?? defaultTargetPlatform;
  bool get _onPhoneWeb =>
      (widget.web ?? kIsWeb) &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_onPhoneWeb) {
      SharedPreferences.getInstance().then((p) {
        if (mounted) {
          setState(() => _dismissed = p.getBool(_dismissedKey) ?? false);
        }
      });
    }
  }

  Future<void> _dismiss() async {
    setState(() => _dismissed = true);
    final p = await SharedPreferences.getInstance();
    await p.setBool(_dismissedKey, true);
  }

  Future<void> _open() async {
    final url = _platform == TargetPlatform.iOS
        ? appStoreUrl
        : playStoreUrl(widget.slug);
    if (widget.open != null) {
      await widget.open!(url);
      return;
    }
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.storeLive ?? config.storeLive,
      builder: (context, live, _) =>
          live ? _bar(context) : const SizedBox.shrink(),
    );
  }

  Widget _bar(BuildContext context) {
    if (!_onPhoneWeb || _dismissed) return const SizedBox.shrink();
    final l = context.l10n;
    final label = Text(l.getAppText, style: body(13, color: Colors.white));
    final get = Tooltip(
      message: l.getApp,
      child: TextButton(onPressed: _open, child: Text(l.getApp)),
    );
    final close = Tooltip(
      message: l.dismiss,
      child: IconButton(
        onPressed: _dismiss,
        icon: const Icon(Icons.close_rounded),
      ),
    );
    // With big text the three parts no longer fit in one row: stack them.
    final big = MediaQuery.textScalerOf(context).scale(13) > 17;
    return Material(
      color: const Color(0xFF1F1B3A),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
        child: big
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: label),
                      close,
                    ],
                  ),
                  get,
                ],
              )
            : Row(
                children: [
                  Expanded(child: label),
                  get,
                  close,
                ],
              ),
      ),
    );
  }
}
