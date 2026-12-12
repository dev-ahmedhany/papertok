import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:play_install_referrer/play_install_referrer.dart';

/// Where links that open the installed app come from (Android App Links, iOS Universal Links).
/// An interface so tests can fake it.
abstract class AppLinkSource {
  /// The link that started the app (cold start), if any.
  Future<Uri?> initial();

  /// Links that arrive while the app is running (warm start).
  Stream<Uri> get stream;
}

class PlatformAppLinks implements AppLinkSource {
  final AppLinks _links = AppLinks();

  @override
  Future<Uri?> initial() async {
    try {
      return await _links.getInitialLink();
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<Uri> get stream => _links.uriLinkStream;
}

/// The Play install referrer string (e.g. `interest=dentistry`). Android only.
abstract class ReferrerSource {
  Future<String?> read();
}

class PlayReferrer implements ReferrerSource {
  @override
  Future<String?> read() async {
    try {
      final d = await PlayInstallReferrer.installReferrer;
      return d.installReferrer;
    } catch (_) {
      return null;
    }
  }
}

bool get isAndroidApp =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// `interest=dentistry` or `utm_source=x&interest=dentistry` -> `dentistry`.
String? interestFromReferrer(String? referrer) {
  if (referrer == null || referrer.isEmpty) return null;
  try {
    final q = Uri.splitQueryString(referrer);
    final v = q['interest'];
    return v == null || v.isEmpty ? null : v.toLowerCase();
  } catch (_) {
    return null;
  }
}
