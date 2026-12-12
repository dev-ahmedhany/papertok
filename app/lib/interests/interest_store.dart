import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'interest.dart';

/// The interests this device picked, kept in shared_preferences (works signed out).
/// Signed in, [AuthState] syncs the slugs with `/v1/me/interests`.
class InterestStore extends ChangeNotifier {
  InterestStore({this.resolve});

  /// Looks a slug up on the server (needed when slugs arrive from the account).
  final Future<Interest?> Function(String slug)? resolve;

  static const _key = 'interests';
  static const _welcomedKey = 'interests_welcomed';
  static const _referrerKey = 'install_referrer_applied';

  List<Interest> items = [];
  Set<String> _welcomed = {};
  bool _referrerApplied = false;

  /// Called after a LOCAL change (not after [setSlugs]) with the slugs; the account sync listens.
  void Function(List<String> slugs)? onChanged;

  List<String> get slugs => [for (final i in items) i.slug];
  bool get referrerApplied => _referrerApplied;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final raw = jsonDecode(p.getString(_key) ?? '[]') as List;
      items = [for (final e in raw) ?Interest.fromJson(e)];
    } catch (_) {
      items = [];
    }
    _welcomed = (p.getStringList(_welcomedKey) ?? const []).toSet();
    _referrerApplied = p.getBool(_referrerKey) ?? false;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode([for (final i in items) i.toJson()]));
  }

  /// A local pick: the newest interest goes first.
  Future<void> add(Interest i) async {
    items = [i, ...items.where((e) => e.slug != i.slug)];
    await _save();
    notifyListeners();
    onChanged?.call(slugs);
  }

  Future<void> remove(String slug) async {
    items = items.where((e) => e.slug != slug).toList();
    await _save();
    notifyListeners();
    onChanged?.call(slugs);
  }

  /// The server's list wins: keep known entries, look up new ones, drop the rest. No echo to the server.
  Future<void> setSlugs(List<String> slugs) async {
    final known = {for (final i in items) i.slug: i};
    final next = <Interest>[];
    for (final s in slugs) {
      final i = known[s] ?? await resolve?.call(s);
      if (i != null) next.add(i);
    }
    items = next;
    await _save();
    notifyListeners();
  }

  bool wasWelcomed(String slug) => _welcomed.contains(slug);

  Future<void> markWelcomed(String slug) async {
    _welcomed = {..._welcomed, slug};
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_welcomedKey, _welcomed.toList());
  }

  Future<void> markReferrerApplied() async {
    _referrerApplied = true;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_referrerKey, true);
  }
}
