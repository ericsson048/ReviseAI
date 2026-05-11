// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/services/api_service.dart';
import 'package:reviseai_live/services/friends_service.dart';

// ─────────────────────────────────────────────
//  MODELS
// ─────────────────────────────────────────────

class AppNotification {
  final int id;
  final String notifType;
  final String title;
  final String message;
  final bool isRead;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final FriendUser? sender;

  AppNotification({
    required this.id,
    required this.notifType,
    required this.title,
    required this.message,
    required this.isRead,
    required this.data,
    required this.createdAt,
    this.sender,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    FriendUser? sender;
    if (json['sender'] is Map<String, dynamic>) {
      sender = FriendUser.fromJson(json['sender'] as Map<String, dynamic>);
    }
    return AppNotification(
      id: _int(json['id']),
      notifType: (json['notif_type'] ?? json['notification_type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: json['is_read'] == true,
      data: json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : const {},
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
      sender: sender,
    );
  }
}

class Challenge {
  final int id;
  final FriendUser challenger;
  final FriendUser challenged;
  final int quizId;
  final String quizTitle;
  final String status;
  final int challengerScore;
  final int? challengedScore;
  final String message;
  final DateTime createdAt;

  Challenge({
    required this.id,
    required this.challenger,
    required this.challenged,
    required this.quizId,
    required this.quizTitle,
    required this.status,
    required this.challengerScore,
    this.challengedScore,
    required this.message,
    required this.createdAt,
  });

  factory Challenge.fromJson(Map<String, dynamic> json) {
    return Challenge(
      id: _int(json['id']),
      challenger: FriendUser.fromJson(json['challenger'] as Map<String, dynamic>),
      challenged: FriendUser.fromJson(json['challenged'] as Map<String, dynamic>),
      quizId: json['quiz'] is int ? json['quiz'] as int : _int(json['quiz_id']),
      quizTitle: (json['quiz_title'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      challengerScore: _int(json['challenger_score']),
      challengedScore: json['challenged_score'] != null
          ? _int(json['challenged_score'])
          : null,
      message: (json['message'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class SocialLeaderboardEntry {
  final int rank;
  final FriendUser user;
  final int xpPoints;
  final int streakDays;

  SocialLeaderboardEntry({
    required this.rank,
    required this.user,
    required this.xpPoints,
    required this.streakDays,
  });

  factory SocialLeaderboardEntry.fromJson(Map<String, dynamic> json, int rank) {
    final user = FriendUser.fromJson(json);
    return SocialLeaderboardEntry(
      rank: rank,
      user: user,
      xpPoints: user.xpPoints,
      streakDays: user.streakDays,
    );
  }
}

class ActivityItem {
  final int id;
  final FriendUser user;
  final String activityType;
  final String title;
  final String description;
  final Map<String, dynamic> data;
  final DateTime createdAt;

  ActivityItem({
    required this.id,
    required this.user,
    required this.activityType,
    required this.title,
    required this.description,
    required this.data,
    required this.createdAt,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    return ActivityItem(
      id: _int(json['id']),
      user: FriendUser.fromJson(json['user'] as Map<String, dynamic>),
      activityType: (json['activity_type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      data: json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : const {},
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class PublicProfile {
  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String avatarUrl;
  final int xpPoints;
  final int streakDays;
  final String role;
  final String friendshipStatus;
  final List<ActivityItem> recentActivities;

  PublicProfile({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.avatarUrl,
    required this.xpPoints,
    required this.streakDays,
    required this.role,
    required this.friendshipStatus,
    required this.recentActivities,
  });

  String get displayName {
    final full = [firstName, lastName]
        .where((p) => p.trim().isNotEmpty)
        .join(' ');
    return full.isEmpty ? username : full;
  }

  factory PublicProfile.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final activitiesRaw = json['recent_activities'] as List? ?? [];
    return PublicProfile(
      id: _int(json['id']),
      username: (json['username'] ?? '').toString(),
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      avatarUrl: (profile['avatar_url'] ?? '').toString(),
      xpPoints: _int(profile['xp_points']),
      streakDays: _int(profile['streak_days']),
      role: (profile['role'] ?? '').toString(),
      friendshipStatus: (json['friendship_status'] ?? 'none').toString(),
      recentActivities: activitiesRaw
          .whereType<Map<String, dynamic>>()
          .map(ActivityItem.fromJson)
          .toList(),
    );
  }
}

// ─────────────────────────────────────────────
//  SERVICE
// ─────────────────────────────────────────────

class SocialService {
  final ApiService apiService;
  static const _base = '/users';

  SocialService({required this.apiService});

  /// GET /users/notifications/
  Future<({List<AppNotification> notifications, int unreadCount})>
      getNotifications() async {
    try {
      final response = await apiService.getRequest('$_base/notifications/');
      final results = response['results'] as List? ?? [];
      final notifications = results
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
      final unreadCount = _int(response['unread_count']);
      return (notifications: notifications, unreadCount: unreadCount);
    } catch (e) {
      throw Exception('Erreur lors du chargement des notifications: $e');
    }
  }

  /// POST /users/notifications/read/
  Future<void> markNotificationsRead({List<int>? ids}) async {
    try {
      final body = ids != null ? {'ids': ids} : <String, dynamic>{};
      await apiService.postRequest('$_base/notifications/read/', data: body);
    } catch (e) {
      throw Exception('Erreur lors du marquage des notifications: $e');
    }
  }

  /// GET /users/challenges/
  Future<({List<Challenge> sent, List<Challenge> received})>
      getChallenges() async {
    try {
      final response = await apiService.getRequest('$_base/challenges/');
      final sentRaw = response['sent'] as List? ?? [];
      final receivedRaw = response['received'] as List? ?? [];
      final sent = sentRaw
          .whereType<Map<String, dynamic>>()
          .map(Challenge.fromJson)
          .toList();
      final received = receivedRaw
          .whereType<Map<String, dynamic>>()
          .map(Challenge.fromJson)
          .toList();
      return (sent: sent, received: received);
    } catch (e) {
      throw Exception('Erreur lors du chargement des défis: $e');
    }
  }

  /// POST /users/challenges/send/
  Future<Challenge> sendChallenge({
    required int friendId,
    required int quizId,
    String message = '',
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_base/challenges/send/',
        data: {
          'friend_id': friendId,
          'quiz_id': quizId,
          'message': message,
        },
      );
      return Challenge.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors de l\'envoi du défi: $e');
    }
  }

  /// POST /users/challenges/{id}/respond/
  Future<Challenge> respondChallenge({
    required int challengeId,
    required String action,
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_base/challenges/$challengeId/respond/',
        data: {'action': action},
      );
      return Challenge.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors de la réponse au défi: $e');
    }
  }

  /// POST /users/challenges/{id}/complete/
  Future<Challenge> completeChallenge({
    required int challengeId,
    required int score,
    int? sessionId,
  }) async {
    try {
      final body = <String, dynamic>{'score': score};
      if (sessionId != null) body['session_id'] = sessionId;
      final response = await apiService.postRequest(
        '$_base/challenges/$challengeId/complete/',
        data: body,
      );
      return Challenge.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors de la complétion du défi: $e');
    }
  }

  /// GET /users/friends/leaderboard/
  Future<List<SocialLeaderboardEntry>> getFriendLeaderboard() async {
    try {
      final response =
          await apiService.getRequest('$_base/friends/leaderboard/');
      final results = response['results'] as List? ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .toList()
          .asMap()
          .entries
          .map((e) => SocialLeaderboardEntry.fromJson(e.value, e.key + 1))
          .toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement du classement: $e');
    }
  }

  /// GET /users/feed/
  Future<List<ActivityItem>> getActivityFeed() async {
    try {
      final response = await apiService.getRequest('$_base/feed/');
      final results = response['results'] as List? ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(ActivityItem.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement du fil d\'activité: $e');
    }
  }

  /// GET /users/{id}/profile/
  Future<PublicProfile> getPublicProfile(int userId) async {
    try {
      final response = await apiService.getRequest('$_base/$userId/profile/');
      return PublicProfile.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors du chargement du profil: $e');
    }
  }
}

// ─────────────────────────────────────────────
//  HELPERS
// ─────────────────────────────────────────────

int _int(Object? value) {
  if (value is int) return value;
  return int.tryParse((value ?? '0').toString()) ?? 0;
}

/// Returns a human-readable "time ago" string in French.
String timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'à l\'instant';
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes}m';
  if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
  return 'il y a ${diff.inDays}j';
}
