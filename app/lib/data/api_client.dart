import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';

/// Error with a message that can be shown to the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// All calls to the Runway Duel server.
class ApiClient {
  ApiClient({this.token, String? base}) : base = base ?? apiBase;

  final String base;
  String? token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'X-User-Token': token!,
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$base$path').replace(queryParameters: query);

  Future<dynamic> _send(Future<http.Response> request) async {
    final http.Response res;
    try {
      res = await request.timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException("Can't reach the server. Is it running and on the same Wi-Fi?");
    }
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 400) {
      throw ApiException(_errorMessage(body), res.statusCode);
    }
    return body;
  }

  String _errorMessage(dynamic body) {
    if (body is Map && body['detail'] is String) return body['detail'] as String;
    if (body is Map && body['detail'] is List) return 'Something in the request was not right.';
    return 'Something went wrong, try again.';
  }

  Future<dynamic> _get(String path, [Map<String, String>? query]) =>
      _send(http.get(_uri(path, query), headers: _headers));

  Future<dynamic> _post(String path, [Object? data]) =>
      _send(http.post(_uri(path), headers: _headers, body: jsonEncode(data ?? {})));

  Future<dynamic> _patch(String path, Object data) =>
      _send(http.patch(_uri(path), headers: _headers, body: jsonEncode(data)));

  // ---------------------------------------------------------------- users

  /// Returns the new token. Call once on first launch.
  Future<String> createUser({String nickname = 'New fighter'}) async {
    final j = await _post('/users', {'nickname': nickname}) as Map<String, dynamic>;
    token = j['token'] as String;
    return token!;
  }

  Future<MeInfo> me() async => MeInfo.fromJson(await _get('/me') as Map<String, dynamic>, base);

  // ---------------------------------------------------------------- fighters

  /// Uploads the outfit photo. The server makes the avatar in the background.
  Future<FighterInfo> uploadPhoto(String filePath, {String headStyle = 'classic'}) async {
    final req = http.MultipartRequest('POST', _uri('/fighters'))
      ..headers['X-User-Token'] = token ?? ''
      ..fields['head_style'] = headStyle
      ..files.add(await http.MultipartFile.fromPath('photo', filePath));
    final streamed = req.send().then(http.Response.fromStream);
    return FighterInfo.fromJson(await _send(streamed) as Map<String, dynamic>, base);
  }

  Future<FighterInfo> fighter(int id) async =>
      FighterInfo.fromJson(await _get('/fighters/$id') as Map<String, dynamic>, base);

  Future<FighterInfo> updateFighter(int id, {String? name, String? headStyle}) async {
    final j = await _patch('/fighters/$id', {
      if (name != null) 'name': name,
      if (headStyle != null) 'head_style': headStyle,
    });
    return FighterInfo.fromJson(j as Map<String, dynamic>, base);
  }

  // ---------------------------------------------------------------- duels

  Future<DuelInfo> findDuel() async =>
      DuelInfo.fromJson(await _post('/duels/find') as Map<String, dynamic>, base);

  Future<List<DuelInfo>> myDuels() async => (await _get('/duels/mine') as List)
      .map((e) => DuelInfo.fromJson(e as Map<String, dynamic>, base))
      .toList();

  Future<DuelInfo> duel(int id) async =>
      DuelInfo.fromJson(await _get('/duels/$id') as Map<String, dynamic>, base);

  Future<List<JudgeCard>> duelsToJudge({int limit = 10}) async =>
      (await _get('/duels/to-judge', {'limit': '$limit'}) as List)
          .map((e) => JudgeCard.fromJson(e as Map<String, dynamic>, base))
          .toList();

  Future<VoteResult> vote(int duelId, String pick, {double? secondsToVote}) async =>
      VoteResult.fromJson(await _post('/duels/$duelId/vote', {
        'pick': pick,
        if (secondsToVote != null) 'seconds_to_vote': secondsToVote,
      }) as Map<String, dynamic>);

  /// Demo mode only: end a duel right now.
  Future<DuelInfo> closeDuelNow(int duelId) async =>
      DuelInfo.fromJson(await _post('/duels/$duelId/close') as Map<String, dynamic>, base);

  // ---------------------------------------------------------------- ranks

  Future<List<CategoryInfo>> categories() async => (await _get('/categories') as List)
      .map((e) => CategoryInfo.fromJson(e as Map<String, dynamic>))
      .toList();

  Future<Leaderboard> leaderboard({int? categoryId}) async => Leaderboard.fromJson(
      await _get('/leaderboard', categoryId == null ? null : {'category_id': '$categoryId'})
          as Map<String, dynamic>);

  Future<String> report(int fighterId, {String reason = ''}) async {
    final j = await _post('/reports', {'fighter_id': fighterId, 'reason': reason}) as Map<String, dynamic>;
    return j['message'] as String? ?? 'Thanks for reporting.';
  }
}
