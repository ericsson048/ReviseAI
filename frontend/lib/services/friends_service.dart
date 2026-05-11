import 'package:reviseai_live/services/api_service.dart';

// ─────────────────────────────────────────────
//  MODELS
// ─────────────────────────────────────────────

class FriendUser {
  final int id;
  final String username;
  final String firstName;
  final String lastName;
  final String avatarUrl;
  final int xpPoints;
  final int streakDays;
  final String role;
  // Only present in search results
  final String? friendshipStatus; // 'none' | 'pending_sent' | 'pending_received' | 'accepted'
  // Only present in friends list
  final int? friendshipId;

  FriendUser({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.avatarUrl,
    required this.xpPoints,
    required this.streakDays,
    required this.role,
    this.friendshipStatus,
    this.friendshipId,
  });

  String get displayName {
    final full = [firstName, lastName]
        .where((p) => p.trim().isNotEmpty)
        .join(' ');
    return full.isEmpty ? username : full;
  }

  factory FriendUser.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return FriendUser(
      id: _int(json['id']),
      username: (json['username'] ?? '').toString(),
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      avatarUrl: (profile['avatar_url'] ?? '').toString(),
      xpPoints: _int(profile['xp_points']),
      streakDays: _int(profile['streak_days']),
      role: (profile['role'] ?? '').toString(),
      friendshipStatus: json['friendship_status']?.toString(),
      friendshipId: json['friendship_id'] != null ? _int(json['friendship_id']) : null,
    );
  }
}

class FriendRequest {
  final int id;
  final FriendUser fromUser;
  final FriendUser toUser;
  final String status;
  final DateTime createdAt;

  FriendRequest({
    required this.id,
    required this.fromUser,
    required this.toUser,
    required this.status,
    required this.createdAt,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: _int(json['id']),
      fromUser: FriendUser.fromJson(json['from_user'] as Map<String, dynamic>),
      toUser: FriendUser.fromJson(json['to_user'] as Map<String, dynamic>),
      status: (json['status'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

// ─────────────────────────────────────────────
//  SERVICE
// ─────────────────────────────────────────────

class FriendsService {
  final ApiService apiService;
  static const String _base = '/users';

  FriendsService({required this.apiService});

  /// Recherche des utilisateurs par username ou nom
  Future<List<FriendUser>> searchUsers(String query) async {
    try {
      final response = await apiService.getRequest('$_base/search/?q=$query');
      final results = response['results'] as List? ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(FriendUser.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Erreur de recherche: $e');
    }
  }

  /// Liste des amis acceptés
  Future<List<FriendUser>> getFriends() async {
    try {
      final response = await apiService.getRequest('$_base/friends/');
      final results = response['results'] as List? ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(FriendUser.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement des amis: $e');
    }
  }

  /// Demandes d'amitié reçues en attente
  Future<List<FriendRequest>> getPendingRequests() async {
    try {
      final response = await apiService.getRequest('$_base/friends/requests/');
      final results = response['results'] as List? ?? [];
      return results
          .whereType<Map<String, dynamic>>()
          .map(FriendRequest.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement des demandes: $e');
    }
  }

  /// Envoyer une demande d'amitié
  Future<void> sendFriendRequest(int userId) async {
    try {
      await apiService.postRequest(
        '$_base/friends/send/',
        data: {'user_id': userId},
      );
    } catch (e) {
      throw Exception('$e');
    }
  }

  /// Accepter une demande
  Future<void> acceptRequest(int friendshipId) async {
    try {
      await apiService.postRequest(
        '$_base/friends/$friendshipId/respond/',
        data: {'action': 'accept'},
      );
    } catch (e) {
      throw Exception('Erreur lors de l\'acceptation: $e');
    }
  }

  /// Refuser une demande
  Future<void> declineRequest(int friendshipId) async {
    try {
      await apiService.postRequest(
        '$_base/friends/$friendshipId/respond/',
        data: {'action': 'decline'},
      );
    } catch (e) {
      throw Exception('Erreur lors du refus: $e');
    }
  }

  /// Supprimer un ami
  Future<void> removeFriend(int friendshipId) async {
    try {
      await apiService.deleteRequest('$_base/friends/$friendshipId/remove/');
    } catch (e) {
      throw Exception('Erreur lors de la suppression: $e');
    }
  }
}

int _int(Object? value) {
  if (value is int) return value;
  return int.tryParse((value ?? '0').toString()) ?? 0;
}
