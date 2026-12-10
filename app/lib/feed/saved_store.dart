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

  bool isSaved(String id) => value.contains(id);

  Future<void> toggle(String id) async {
    final next = {...value};
    if (!next.remove(id)) next.add(id);
    value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, next.toList());
  }
}
