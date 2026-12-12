import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../feed/saved_store.dart';
import '../interests/interest_store.dart';
import 'accounts_api.dart';
import 'session_store.dart';
import 'social_sign_in.dart';

/// Everything about "who am I" in one place. Signed out is the normal state: the app
/// works fully without an account; this only adds synced saves, likes and "For you".
class AuthState extends ChangeNotifier {
  AuthState({
    AccountsApi? api,
    SessionStore? store,
    SocialSignIn? social,
    SavedStore? saved,
    SavedStore? likesStore,
    SavedStore? seenStore,
  }) : likesStore = likesStore ?? SavedStore(prefsKey: 'liked_reels'),
       seenStore = seenStore ?? SavedStore(prefsKey: 'seen_reels'),
       api = api ?? AccountsApi(),
       store = store ?? SecureSessionStore(),
       social = social ?? PlatformSocialSignIn() {
    if (saved != null) attachSaved(saved);
  }

  /// The store whose changes are synced while signed in.
  SavedStore? saved;

  void attachSaved(SavedStore store) {
    saved?.onChanged = null;
    saved = store;
    store.onChanged = _pushSaved;
  }

  /// Likes and seen ids live on the device whether or not there is an account.
  final SavedStore likesStore;
  final SavedStore seenStore;

  /// Loads the device-side lists (call once at startup).
  Future<void> loadLocal() async {
    await likesStore.load();
    await seenStore.load();
    notifyListeners();
  }

  /// The interests picked on this device; synced with `/me/interests` while signed in.
  InterestStore? interests;

  void attachInterests(InterestStore store) {
    interests?.onChanged = null;
    interests = store;
    store.onChanged = (slugs) {
      final t = token;
      if (t != null) api.putInterests(t, slugs).catchError((Object _) {});
    };
  }

  final AccountsApi api;
  final SessionStore store;
  final SocialSignIn social;

  Session? _session;

  bool get signedIn => _session != null;
  Account? get account => _session?.account;
  String? get token => _session?.token;
  Set<String> get likes => likesStore.value;
  bool isLiked(String paperId) => likes.contains(paperId);

  /// Which sign-in methods the server has set up (nothing is shown that cannot work).
  Future<Providers> loadProviders() async {
    try {
      return await api.providers();
    } catch (_) {
      return Providers
          .none; // not configured yet / offline: the sheet shows a calm note
    }
  }

  /// Remembers that a reel was shown, so "For you" does not repeat it.
  void markSeen(String paperId) => seenStore.addCapped(paperId);

  /// Called at startup: restores the stored session (and drops it if the server says it is dead).
  Future<void> restore() async {
    final s = await store.read();
    if (s == null) return;
    _session = s;
    notifyListeners();
    try {
      final fresh = await api.me(s.token);
      _session = Session(s.token, fresh);
      await _afterSignIn();
    } on AccountsException catch (e) {
      if (e.unauthorized) await _clearLocal(keepSaved: true);
      // other errors (offline): stay signed in with the stored session
    }
    notifyListeners();
  }

  // --- sign in -----------------------------------------------------------------

  Future<void> sendEmailCode(String email) => api.emailStart(email.trim());

  Future<void> verifyEmailCode(String email, String code) async =>
      _adopt(await api.emailVerify(email.trim(), code.trim()));

  /// false = the user cancelled the Google sheet.
  Future<bool> signInWithGoogle() async {
    final idToken = await social.googleIdToken();
    if (idToken == null) return false;
    await _adopt(await api.google(idToken));
    return true;
  }

  /// The web Google button hands over the id token itself.
  Future<void> signInWithGoogleToken(String idToken) async =>
      _adopt(await api.google(idToken));

  Future<bool> signInWithApple() async {
    final c = await social.apple();
    if (c == null) return false;
    await _adopt(
      await api.apple(
        c.identityToken,
        name: c.name,
        nonce: c.nonce,
        authorizationCode: c.authorizationCode,
      ),
    );
    return true;
  }

  Future<void> _adopt(Session s) async {
    _session = s;
    await store.write(s);
    notifyListeners();
    await _afterSignIn();
    notifyListeners();
  }

  /// Merge local + server saves, load likes.
  Future<void> _afterSignIn() async {
    final t = token;
    if (t == null) return;
    try {
      await syncSaved();
    } catch (_) {}
    try {
      await syncLikes();
    } catch (_) {}
    try {
      await syncInterests();
    } catch (_) {}
  }

  /// The server wins; if it has none yet, the interest picked before signing in is uploaded.
  Future<void> syncInterests() async {
    final t = token, local = interests;
    if (t == null || local == null) return;
    final server = await api.getInterests(t);
    if (server.isNotEmpty) {
      await local.setSlugs(server);
    } else if (local.items.isNotEmpty) {
      await api.putInterests(t, local.slugs);
    }
  }

  /// Uploads the likes made while signed out, keeps the server's likes: a union, no duplicates.
  Future<void> syncLikes() async {
    final t = token;
    if (t == null) return;
    final server = await api.getLikes(t);
    final onlyHere = likes.where((id) => !server.contains(id)).toList();
    await likesStore.replaceAll([...server, ...onlyHere]);
    for (final id in onlyHere) {
      await api.like(t, id);
    }
  }

  // --- saved sync ----------------------------------------------------------------

  /// Two-way merge: server order first, then saves that exist only on this device.
  Future<void> syncSaved() async {
    final t = token, local = saved;
    if (t == null || local == null) return;
    final server = await api.getSaved(t);
    final merged = <String>{...server, ...local.value}.toList();
    await local.replaceAll(merged);
    if (merged.length != server.length) await api.putSaved(t, merged);
  }

  void _pushSaved(List<String> ids) {
    final t = token;
    if (t == null) return;
    api
        .putSaved(t, ids)
        .catchError((Object _) {}); // best effort; next sign-in merges again
  }

  // --- likes -----------------------------------------------------------------------

  /// The heart works signed out too (stored on the device). Signed in, the change is also sent
  /// to the server; if that fails the like stays here and is uploaded at the next sign-in.
  Future<void> toggleLike(String paperId) async {
    final was = isLiked(paperId);
    final next = {...likes};
    was ? next.remove(paperId) : next.add(paperId);
    await likesStore.replaceAll(next);
    notifyListeners();
    final t = token;
    if (t == null) return;
    try {
      await (was ? api.unlike(t, paperId) : api.like(t, paperId));
    } catch (_) {}
  }

  /// "For you": from the server profile when signed in, otherwise ranked from the
  /// likes + seen ids on this device (`POST /recommend`).
  Future<FeedPage> forYou({int cursor = 0}) async {
    final t = token;
    if (t != null) {
      try {
        return await api.forYou(t, cursor: cursor);
      } catch (_) {}
    }
    return api.recommend(
      likes.toList(),
      seenStore.value.toList(),
      cursor: cursor,
    );
  }

  // --- sign out / delete ---------------------------------------------------------------

  /// Set by the push service: unregisters this device before the session goes away.
  Future<void> Function()? onBeforeSignOut;

  Future<void> signOut() async {
    await onBeforeSignOut?.call();
    final t = token;
    if (t != null) {
      // Best effort: signing out must work offline too, so a failed call never blocks it.
      try {
        await api.logout(t);
      } catch (_) {}
    }
    await _clearLocal();
    notifyListeners();
  }

  /// Hard-deletes the account on the server, then clears everything stored on the device.
  /// Throws (and keeps the session) if the server call fails, so nothing is half-deleted.
  Future<void> deleteAccount() async {
    final t = token;
    if (t == null) return;
    await api.deleteMe(t);
    await _clearLocal();
    notifyListeners();
  }

  Future<void> _clearLocal({bool keepSaved = false}) async {
    _session = null;
    await store.clear();
    if (!keepSaved) {
      await saved?.clear();
      await likesStore.clear();
    }
  }

  @override
  void dispose() {
    saved?.onChanged = null;
    interests?.onChanged = null;
    super.dispose();
  }
}
