import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saved reel ids, kept in shared_preferences.
class SavedStore extends ValueNotifier<Set<String>> {
  SavedStore() : super({});
  static const _key = 'saved_reels';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    value = (prefs.getStringList(_key) ?? const []).toSet();
  }

  /// Called after every local change (the account sync listens here).
  void Function(List<String> ids)? onChanged;

  /// Replaces the whole set (used when merging with the server list).
  Future<void> replaceAll(Iterable<String> ids) async {
    final list = ids.toList();
    value = list.toSet();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, list);
  }

  Future<void> clear() => replaceAll(const []);

  bool isSaved(String id) => value.contains(id);

  Future<void> toggle(String id) async {
    final next = {...value};
    if (!next.remove(id)) next.add(id);
    value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, next.toList());
    onChanged?.call(next.toList());
  }
}
