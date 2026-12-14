import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../interests/interest_widgets.dart' show appStoreUrl, playStoreUrl;
import '../l10n/l10n.dart';
import 'reload_stub.dart' if (dart.library.js_interop) 'reload_web.dart';

/// The store page of this platform (used when the server did not send one).
String defaultStoreUrl([TargetPlatform? platform]) =>
    (platform ?? defaultTargetPlatform) == TargetPlatform.iOS
    ? appStoreUrl
    : playStoreUrl(null);

/// The one "update the app" action, shared by the force-update gate and the per-reel
/// "update required" scene: reload on the web, otherwise open the store page.
/// [open] lets tests replace the real launcher.
Future<void> updateApp(
  String storeUrl, {
  Future<void> Function(String url)? open,
}) async {
  if (kIsWeb) {
    reloadPage();
    return;
  }
  if (storeUrl.isEmpty) return;
  if (open != null) {
    await open(storeUrl);
    return;
  }
  await launchUrl(Uri.parse(storeUrl), mode: LaunchMode.externalApplication);
}

/// Button label that matches [updateApp].
String updateLabel(AppLocalizations l) =>
    kIsWeb ? l.updateReload : l.updateOpenStore;
