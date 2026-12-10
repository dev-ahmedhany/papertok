import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../feed/saved_store.dart';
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
  }) : api = api ?? AccountsApi(),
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

  final AccountsApi api;
  final SessionStore store;
  final SocialSignIn social;

  Session? _session;
  Set<String> _likes = {};

  bool get signedIn => _session != null;
  Account? get account => _session?.account;
  String? get token => _session?.token;
  Set<String> get likes => _likes;
  bool isLiked(String paperId) => _likes.contains(paperId);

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

  Future<bool> signInWithApple() async {
    final c = await social.apple();
    if (c == null) return false;
    await _adopt(await api.apple(c.identityToken, name: c.name));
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
      _likes = (await api.getLikes(t)).toSet();
    } catch (_) {}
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

  /// Optimistic: the heart flips at once and flips back if the server refuses.
  Future<void> toggleLike(String paperId) async {
    final t = token;
    if (t == null) return;
    final was = _likes.contains(paperId);
    _likes = was ? ({..._likes}..remove(paperId)) : {..._likes, paperId};
    notifyListeners();
    try {
      await (was ? api.unlike(t, paperId) : api.like(t, paperId));
    } catch (_) {
      _likes = was ? {..._likes, paperId} : ({..._likes}..remove(paperId));
      notifyListeners();
    }
  }

  Future<FeedPage> forYou({int cursor = 0}) async {
    final t = token;
    if (t == null) return const FeedPage([], null);
    return api.forYou(t, cursor: cursor);
  }

  // --- sign out / delete ---------------------------------------------------------------

  /// Set by the push service: unregisters this device before the session goes away.
  Future<void> Function()? onBeforeSignOut;

  Future<void> signOut() async {
    await onBeforeSignOut?.call();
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
    _likes = {};
    await store.clear();
    if (!keepSaved) await saved?.clear();
  }

  @override
  void dispose() {
    saved?.onChanged = null;
    super.dispose();
  }
}
