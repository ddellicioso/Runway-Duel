// Plain data classes for what the server sends back.

int _int(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
double _double(dynamic v, [double fallback = 0]) => v is num ? v.toDouble() : fallback;

class UserInfo {
  final int id;
  final String nickname;
  final bool isBot;
  final int rankPoints;
  final String rankTitle;
  final String? nextRank;
  final int? pointsToNextRank;
  final int judgePoints;
  final int judgeStreak;
  final String judgeTitle;

  const UserInfo({
    required this.id,
    required this.nickname,
    required this.isBot,
    required this.rankPoints,
    required this.rankTitle,
    required this.nextRank,
    required this.pointsToNextRank,
    required this.judgePoints,
    required this.judgeStreak,
    required this.judgeTitle,
  });

  factory UserInfo.fromJson(Map<String, dynamic> j) => UserInfo(
        id: _int(j['id']),
        nickname: j['nickname'] as String? ?? '',
        isBot: j['is_bot'] == true,
        rankPoints: _int(j['rank_points']),
        rankTitle: j['rank_title'] as String? ?? '',
        nextRank: j['next_rank'] as String?,
        pointsToNextRank: j['points_to_next_rank'] as int?,
        judgePoints: _int(j['judge_points']),
        judgeStreak: _int(j['judge_streak']),
        judgeTitle: j['judge_title'] as String? ?? '',
      );
}

class FighterInfo {
  final int id;
  final String status; // processing | ready | failed
  final String? error;
  final String? bodyUrl; // full URL of the cartoon body layer
  final String headStyle;
  final double neckX;
  final String? name; // null when anonymous (judging)
  final int? rankPoints;
  final String? rankTitle;
  final int? userId;

  const FighterInfo({
    required this.id,
    required this.status,
    required this.error,
    required this.bodyUrl,
    required this.headStyle,
    required this.neckX,
    this.name,
    this.rankPoints,
    this.rankTitle,
    this.userId,
  });

  bool get isReady => status == 'ready';
  bool get isFailed => status == 'failed';

  factory FighterInfo.fromJson(Map<String, dynamic> j, String base) {
    final body = j['body_url'] as String?;
    return FighterInfo(
      id: _int(j['id']),
      status: j['status'] as String? ?? 'processing',
      error: j['error'] as String?,
      bodyUrl: body == null ? null : '$base$body',
      headStyle: j['head_style'] as String? ?? 'classic',
      neckX: _double(j['neck_x'], 0.5),
      name: j['name'] as String?,
      rankPoints: j['rank_points'] as int?,
      rankTitle: j['rank_title'] as String?,
      userId: j['user_id'] as int?,
    );
  }

  FighterInfo copyWith({String? headStyle, String? name}) => FighterInfo(
        id: id,
        status: status,
        error: error,
        bodyUrl: bodyUrl,
        headStyle: headStyle ?? this.headStyle,
        neckX: neckX,
        name: name ?? this.name,
        rankPoints: rankPoints,
        rankTitle: rankTitle,
        userId: userId,
      );
}

class CategoryInfo {
  final int id;
  final String question;
  final String shortName;
  final String hint;

  const CategoryInfo({required this.id, required this.question, required this.shortName, required this.hint});

  factory CategoryInfo.fromJson(Map<String, dynamic> j) => CategoryInfo(
        id: _int(j['id']),
        question: j['question'] as String? ?? '',
        shortName: j['short_name'] as String? ?? '',
        hint: j['hint'] as String? ?? '',
      );
}

/// A duel the user is part of (or a finished one).
class DuelInfo {
  final int id;
  final String status; // open | closed
  final CategoryInfo category;
  final FighterInfo a;
  final FighterInfo b;
  final int votesA;
  final int votesB;
  final int votesNeeded;
  final int secondsLeft;
  final String? winner; // a | b | draw | null while open
  final int pointsChangeA;
  final int pointsChangeB;
  final String? mySide; // a | b | null

  const DuelInfo({
    required this.id,
    required this.status,
    required this.category,
    required this.a,
    required this.b,
    required this.votesA,
    required this.votesB,
    required this.votesNeeded,
    required this.secondsLeft,
    required this.winner,
    required this.pointsChangeA,
    required this.pointsChangeB,
    required this.mySide,
  });

  bool get isOpen => status == 'open';
  int get totalVotes => votesA + votesB;
  FighterInfo get me => mySide == 'b' ? b : a;
  FighterInfo get opponent => mySide == 'b' ? a : b;
  int get myVotes => mySide == 'b' ? votesB : votesA;
  int get opponentVotes => mySide == 'b' ? votesA : votesB;
  int get myPointsChange => mySide == 'b' ? pointsChangeB : pointsChangeA;
  bool get iWon => winner != null && winner == mySide;
  bool get isDraw => winner == 'draw';

  factory DuelInfo.fromJson(Map<String, dynamic> j, String base) => DuelInfo(
        id: _int(j['id']),
        status: j['status'] as String? ?? 'open',
        category: CategoryInfo.fromJson(j['category'] as Map<String, dynamic>),
        a: FighterInfo.fromJson(j['a'] as Map<String, dynamic>, base),
        b: FighterInfo.fromJson(j['b'] as Map<String, dynamic>, base),
        votesA: _int(j['votes_a']),
        votesB: _int(j['votes_b']),
        votesNeeded: _int(j['votes_needed'], 20),
        secondsLeft: _int(j['seconds_left']),
        winner: j['winner'] as String?,
        pointsChangeA: _int(j['points_change_a']),
        pointsChangeB: _int(j['points_change_b']),
        mySide: j['my_side'] as String?,
      );
}

/// A stranger's duel to judge. Names stay hidden until it ends.
class JudgeCard {
  final int id;
  final CategoryInfo category;
  final FighterInfo a;
  final FighterInfo b;
  final int totalVotes;
  final int votesNeeded;

  const JudgeCard({
    required this.id,
    required this.category,
    required this.a,
    required this.b,
    required this.totalVotes,
    required this.votesNeeded,
  });

  factory JudgeCard.fromJson(Map<String, dynamic> j, String base) => JudgeCard(
        id: _int(j['id']),
        category: CategoryInfo.fromJson(j['category'] as Map<String, dynamic>),
        a: FighterInfo.fromJson(j['a'] as Map<String, dynamic>, base),
        b: FighterInfo.fromJson(j['b'] as Map<String, dynamic>, base),
        totalVotes: _int(j['total_votes']),
        votesNeeded: _int(j['votes_needed'], 20),
      );
}

class VoteResult {
  final int duelId;
  final String myPick;
  final int percentA;
  final int percentB;
  final int agreePercent;
  final int totalVotes;
  final int votesNeeded;
  final String duelStatus;
  final UserInfo me;

  const VoteResult({
    required this.duelId,
    required this.myPick,
    required this.percentA,
    required this.percentB,
    required this.agreePercent,
    required this.totalVotes,
    required this.votesNeeded,
    required this.duelStatus,
    required this.me,
  });

  factory VoteResult.fromJson(Map<String, dynamic> j) => VoteResult(
        duelId: _int(j['duel_id']),
        myPick: j['my_pick'] as String? ?? 'a',
        percentA: _int(j['percent_a'], 50),
        percentB: _int(j['percent_b'], 50),
        agreePercent: _int(j['agree_percent'], 50),
        totalVotes: _int(j['total_votes']),
        votesNeeded: _int(j['votes_needed'], 20),
        duelStatus: j['duel_status'] as String? ?? 'open',
        me: UserInfo.fromJson(j['me'] as Map<String, dynamic>),
      );
}

/// One player inside a league.
class LeaguePlayer {
  final int position;
  final int userId;
  final String nickname;
  final bool isBot;
  final int points;
  final String headStyle;
  final bool isMe;

  const LeaguePlayer({
    required this.position,
    required this.userId,
    required this.nickname,
    required this.isBot,
    required this.points,
    required this.headStyle,
    required this.isMe,
  });

  factory LeaguePlayer.fromJson(Map<String, dynamic> j) => LeaguePlayer(
        position: _int(j['position']),
        userId: _int(j['user_id']),
        nickname: j['nickname'] as String? ?? '',
        isBot: j['is_bot'] == true,
        points: _int(j['points']),
        headStyle: j['head_style'] as String? ?? 'classic',
        isMe: j['is_me'] == true,
      );
}

/// One rank title = one league (Duolingo style).
class League {
  final int index;
  final String title;
  final int minPoints;
  final int? maxPoints; // null for the top league
  final bool unlocked;
  final bool isCurrent;
  final int playerCount;
  final List<LeaguePlayer> players; // empty when locked

  const League({
    required this.index,
    required this.title,
    required this.minPoints,
    required this.maxPoints,
    required this.unlocked,
    required this.isCurrent,
    required this.playerCount,
    required this.players,
  });

  factory League.fromJson(Map<String, dynamic> j) => League(
        index: _int(j['index']),
        title: j['title'] as String? ?? '',
        minPoints: _int(j['min_points']),
        maxPoints: j['max_points'] as int?,
        unlocked: j['unlocked'] == true,
        isCurrent: j['is_current'] == true,
        playerCount: _int(j['player_count']),
        players: (j['players'] as List? ?? [])
            .map((e) => LeaguePlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Leagues {
  final int myPoints;
  final int currentTier;
  final List<League> tiers;

  const Leagues({required this.myPoints, required this.currentTier, required this.tiers});

  factory Leagues.fromJson(Map<String, dynamic> j) => Leagues(
        myPoints: _int(j['my_points']),
        currentTier: _int(j['current_tier']),
        tiers: (j['tiers'] as List? ?? []).map((e) => League.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Nemesis {
  final int userId;
  final String nickname;
  final int losses;

  const Nemesis({required this.userId, required this.nickname, required this.losses});

  factory Nemesis.fromJson(Map<String, dynamic> j) => Nemesis(
        userId: _int(j['user_id']),
        nickname: j['nickname'] as String? ?? '',
        losses: _int(j['losses']),
      );
}

class MeInfo {
  final UserInfo user;
  final FighterInfo? fighter;
  final int openDuels;
  final List<Nemesis> nemeses;

  const MeInfo({required this.user, required this.fighter, required this.openDuels, required this.nemeses});

  factory MeInfo.fromJson(Map<String, dynamic> j, String base) => MeInfo(
        user: UserInfo.fromJson(j['user'] as Map<String, dynamic>),
        fighter: j['fighter'] == null ? null : FighterInfo.fromJson(j['fighter'] as Map<String, dynamic>, base),
        openDuels: _int(j['open_duels']),
        nemeses: (j['nemeses'] as List? ?? [])
            .map((e) => Nemesis.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
