import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saved reel ids, kept in shared_preferences.
class SavedStore extends ValueNotifier<Set<String>> {
  SavedStore({this.prefsKey = 'saved_reels'}) : super({});
  final String prefsKey;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    value = (prefs.getStringList(prefsKey) ?? const []).toSet();
  }

  /// Called after every local change (the account sync listens here).
  void Function(List<String> ids)? onChanged;

  /// Replaces the whole set (used when merging with the server list).
  Future<void> replaceAll(Iterable<String> ids) async {
    final list = ids.toList();
    value = list.toSet();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(prefsKey, list);
  }

  Future<void> clear() => replaceAll(const []);

  /// Adds [id] if missing, keeping only the newest [max] (used for the "seen" list).
  Future<void> addCapped(String id, {int max = 200}) async {
    if (value.contains(id)) return;
    final list = [...value, id];
    await replaceAll(
      list.length > max ? list.sublist(list.length - max) : list,
    );
  }

  bool isSaved(String id) => value.contains(id);

  Future<void> toggle(String id) async {
    final next = {...value};
    if (!next.remove(id)) next.add(id);
    value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(prefsKey, next.toList());
    onChanged?.call(next.toList());
  }
}
