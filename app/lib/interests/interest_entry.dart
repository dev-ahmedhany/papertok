import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/client.dart';
import 'interest.dart';
import 'interest_store.dart';
import 'link_sources.dart';

/// All the ways an interest reaches the app:
///  - web: the page path (`/dentistry`),
///  - the installed app: an App Link / Universal Link, on a cold or a warm start,
///  - Android first launch: the Play install referrer `interest=<slug>` (applied once).
/// Anything that does not resolve (unknown, not ready, offline) is ignored: the normal home stays.
class InterestEntry {
  InterestEntry({
    required this.api,
    required this.store,
    required this.onOpen,
    required this.openLegal,
    this.links,
    this.referrer,
    bool? web,
    bool? android,
    this.webUri,
  }) : _web = web ?? kIsWeb,
       _android = android ?? isAndroidApp;

  final PaperApi api;
  final InterestStore store;

  /// A link (or the referrer) picked this interest.
  final void Function(Interest interest) onOpen;

  /// A legal page reached the app: show it in an in-app browser tab.
  final void Function(Uri uri) openLegal;

  /// Fakes for tests; null = the real platform sources.
  final AppLinkSource? links;
  final ReferrerSource? referrer;
  final Uri? webUri;
  final bool _web, _android;
  StreamSubscription<Uri>? _sub;

  Future<void> start() async {
    var handled = false;
    if (_web) {
      handled = await handle(webUri ?? Uri.base);
    } else {
      final source = links ?? PlatformAppLinks();
      final first = await source.initial();
      if (first != null) handled = await handle(first);
      _sub = source.stream.listen(handle);
    }
    if (_android && !_web) await _applyReferrer(alreadyOpened: handled);
  }

  /// true if the link selected an interest.
  Future<bool> handle(Uri uri) async {
    if (!_web && isLegalPath(uri.path)) {
      openLegal(uri);
      return false;
    }
    final slug = interestSlugFromPath(uri.path);
    if (slug == null) return false;
    return _open(slug);
  }

  Future<bool> _open(String slug) async {
    final i = await api.interest(slug);
    if (i == null) return false;
    await store.add(i);
    onOpen(i);
    return true;
  }

  Future<void> _applyReferrer({required bool alreadyOpened}) async {
    if (store.referrerApplied) return;
    final raw = await (referrer ?? PlayReferrer()).read();
    await store.markReferrerApplied(); // once, whatever the answer was
    // A link that opened the app wins over the referrer.
    if (alreadyOpened) return;
    final slug = interestFromReferrer(raw);
    if (slug != null && interestSlugFromPath('/$slug') != null) {
      await _open(slug);
    }
  }

  void dispose() => _sub?.cancel();
}
