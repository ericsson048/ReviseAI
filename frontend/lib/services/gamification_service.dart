import 'package:reviseai_live/services/api_service.dart';

// ─────────────────────────────────────────────
//  MODELS
// ─────────────────────────────────────────────

class GameSession {
  final int id;
  final int quizId;
  final String quizTitle;
  final String courseTitle;
  final String difficulty;
  final int score;
  final int totalPossible;
  final int correctAnswers;
  final int questionsAnswered;
  final double accuracy;
  final DateTime? completedAt;

  GameSession({
    required this.id,
    required this.quizId,
    required this.quizTitle,
    required this.courseTitle,
    required this.difficulty,
    required this.score,
    required this.totalPossible,
    required this.correctAnswers,
    required this.questionsAnswered,
    required this.accuracy,
    this.completedAt,
  });

  factory GameSession.fromJson(Map<String, dynamic> json) => GameSession(
        id: _int(json['id']),
        quizId: _int(json['quiz_id']),
        quizTitle: (json['quiz_title'] ?? '').toString(),
        courseTitle: (json['course_title'] ?? '').toString(),
        difficulty: (json['difficulty'] ?? '').toString(),
        score: _int(json['score']),
        totalPossible: _int(json['total_possible']),
        correctAnswers: _int(json['correct_answers']),
        questionsAnswered: _int(json['questions_answered']),
        accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
        completedAt: json['completed_at'] != null
            ? DateTime.tryParse(json['completed_at'].toString())
            : null,
      );
}

class LeaderboardEntry {
  final int rank;
  final int userId;
  final String username;
  final String displayName;
  final String avatarUrl;
  final int xpPoints;
  final int bestScore;
  final int gamesPlayed;
  final bool isMe;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.xpPoints,
    required this.bestScore,
    required this.gamesPlayed,
    required this.isMe,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) => LeaderboardEntry(
        rank: _int(json['rank']),
        userId: _int(json['user_id']),
        username: (json['username'] ?? '').toString(),
        displayName: (json['display_name'] ?? '').toString(),
        avatarUrl: (json['avatar_url'] ?? '').toString(),
        xpPoints: _int(json['xp_points']),
        bestScore: _int(json['best_score']),
        gamesPlayed: _int(json['games_played']),
        isMe: json['is_me'] == true,
      );
}

class GamificationBadge {
  final int id;
  final String key;
  final String name;
  final String description;
  final String emoji;
  final int xpReward;

  GamificationBadge({
    required this.id,
    required this.key,
    required this.name,
    required this.description,
    required this.emoji,
    required this.xpReward,
  });

  factory GamificationBadge.fromJson(Map<String, dynamic> json) => GamificationBadge(
        id: _int(json['id']),
        key: (json['key'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        emoji: (json['emoji'] ?? '🏅').toString(),
        xpReward: _int(json['xp_reward']),
      );
}

class UserAchievement {
  final int id;
  final GamificationBadge badge;
  final DateTime earnedAt;

  UserAchievement({required this.id, required this.badge, required this.earnedAt});

  factory UserAchievement.fromJson(Map<String, dynamic> json) => UserAchievement(
        id: _int(json['id']),
        badge: GamificationBadge.fromJson(json['badge'] as Map<String, dynamic>),
        earnedAt: DateTime.tryParse((json['earned_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class BadgesResult {
  final List<UserAchievement> earned;
  final List<GamificationBadge> locked;
  final int totalEarned;
  final int totalBadges;

  BadgesResult({
    required this.earned,
    required this.locked,
    required this.totalEarned,
    required this.totalBadges,
  });

  factory BadgesResult.fromJson(Map<String, dynamic> json) => BadgesResult(
        earned: (json['earned'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(UserAchievement.fromJson)
            .toList(),
        locked: (json['locked'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(GamificationBadge.fromJson)
            .toList(),
        totalEarned: _int(json['total_earned']),
        totalBadges: _int(json['total_badges']),
      );
}

class LevelInfo {
  final int xpPoints;
  final int streakDays;
  final int level;
  final int xpToNextLevel;
  final double levelProgress;
  final String role;

  LevelInfo({
    required this.xpPoints,
    required this.streakDays,
    required this.level,
    required this.xpToNextLevel,
    required this.levelProgress,
    required this.role,
  });

  factory LevelInfo.fromJson(Map<String, dynamic> json) => LevelInfo(
        xpPoints: _int(json['xp_points']),
        streakDays: _int(json['streak_days']),
        level: _int(json['level']),
        xpToNextLevel: _int(json['xp_to_next_level']),
        levelProgress: (json['level_progress'] as num?)?.toDouble() ?? 0.0,
        role: (json['role'] ?? '').toString(),
      );
}

class GamificationResult {
  final int xpEarned;
  final int totalXp;
  final int level;
  final bool leveledUp;
  final int oldLevel;
  final List<GamificationBadge> newBadges;

  GamificationResult({
    required this.xpEarned,
    required this.totalXp,
    required this.level,
    required this.leveledUp,
    required this.oldLevel,
    required this.newBadges,
  });

  factory GamificationResult.fromJson(Map<String, dynamic> json) => GamificationResult(
        xpEarned: _int(json['xp_earned']),
        totalXp: _int(json['total_xp']),
        level: _int(json['level']),
        leveledUp: json['leveled_up'] == true,
        oldLevel: _int(json['old_level']),
        newBadges: (json['new_badges'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map((b) => GamificationBadge(
                  id: 0,
                  key: b['key'] ?? '',
                  name: b['name'] ?? '',
                  description: '',
                  emoji: b['emoji'] ?? '🏅',
                  xpReward: _int(b['xp_reward']),
                ))
            .toList(),
      );
}

// ─────────────────────────────────────────────
//  SERVICE
// ─────────────────────────────────────────────

class GamificationService {
  final ApiService apiService;

  GamificationService({required this.apiService});

  Future<List<GameSession>> getMyHistory() async {
    final response = await apiService.getRequest('/quizzes/snowboard-history/my_history/');
    return (response['results'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(GameSession.fromJson)
        .toList();
  }

  Future<List<LeaderboardEntry>> getLeaderboard({int? quizId}) async {
    final path = quizId != null
        ? '/quizzes/snowboard-history/leaderboard/?quiz_id=$quizId'
        : '/quizzes/snowboard-history/leaderboard/';
    final response = await apiService.getRequest(path);
    return (response['results'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LeaderboardEntry.fromJson)
        .toList();
  }

  Future<BadgesResult> getMyBadges() async {
    final response = await apiService.getRequest('/users/badges/');
    return BadgesResult.fromJson(response);
  }

  Future<LevelInfo> getMyLevel() async {
    final response = await apiService.getRequest('/users/level/');
    return LevelInfo.fromJson(response);
  }
}

int _int(Object? value) {
  if (value is int) return value;
  return int.tryParse((value ?? '0').toString()) ?? 0;
}
