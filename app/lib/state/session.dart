import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_client.dart';
import '../data/models.dart';

/// Who the player is, kept for the whole app. Screens read it with
/// `context.watch<Session>()` and call `refresh()` after something changed.
class Session extends ChangeNotifier {
  static const _tokenKey = 'user_token';
  static const _firstDuelKey = 'first_duel_done';

  final ApiClient api = ApiClient();

  MeInfo? me;
  bool firstDuelDone = false;
  bool loading = true;
  String? error;

  bool get hasUser => api.token != null;
  bool get hasFighter => me?.fighter?.isReady == true;
  UserInfo? get user => me?.user;
  FighterInfo? get fighter => me?.fighter;

  /// Called once when the app starts.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    api.token = prefs.getString(_tokenKey);
    firstDuelDone = prefs.getBool(_firstDuelKey) ?? false;
    if (api.token != null) {
      try {
        me = await api.me();
      } on ApiException catch (e) {
        if (e.statusCode == 401) {
          // Server database was reset: start fresh
          api.token = null;
          await prefs.remove(_tokenKey);
        } else {
          error = e.message;
        }
      }
    }
    loading = false;
    notifyListeners();
  }

  /// Makes sure we have a user on the server (before the first photo upload).
  Future<void> ensureUser() async {
    if (api.token != null) return;
    final token = await api.createUser();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    me = await api.me();
    notifyListeners();
  }

  Future<void> refresh() async {
    if (api.token == null) return;
    try {
      me = await api.me();
      error = null;
    } on ApiException catch (e) {
      error = e.message;
    }
    notifyListeners();
  }

  void setFighter(FighterInfo fighter) {
    if (me == null) return;
    me = MeInfo(user: me!.user, fighter: fighter, openDuels: me!.openDuels, nemeses: me!.nemeses);
    notifyListeners();
  }

  Future<void> markFirstDuelDone() async {
    if (firstDuelDone) return;
    firstDuelDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstDuelKey, true);
  }
}
