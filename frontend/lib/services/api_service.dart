import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static String get connectionHelp {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'Backend inaccessible: verifie que le telephone et le PC sont sur le meme Wi-Fi, que Django tourne sur 0.0.0.0:8000, et que API_BASE_URL pointe vers l IP du PC.';
    }
    return 'Backend inaccessible: verifie que le serveur tourne sur $baseUrl.';
  }

  final http.Client _client = http.Client();
  String? _accessToken;
  User? currentUser;

  bool get isAuthenticated => _accessToken != null;

  Map<String, String> get _jsonHeaders => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  Future<User> login({
    required String username,
    required String password,
  }) async {
    final response = await _postJson(
        '/auth/login/',
        {
          'username': username,
          'password': password,
        },
        authenticated: false);
    _accessToken = response['access'] as String?;
    return me();
  }

  Future<User> register({
    required String username,
    required String email,
    required String password,
    String firstName = '',
    String lastName = '',
    String role = 'student',
  }) async {
    await _postJson(
        '/auth/register/',
        {
          'username': username,
          'email': email,
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
          'role': role,
        },
        authenticated: false);
    return login(username: username, password: password);
  }

  Future<User> me() async {
    final data = await _getJson('/users/me/');
    currentUser = User.fromJson(data);
    return currentUser!;
  }

  void logout() {
    _accessToken = null;
    currentUser = null;
  }

  /// Public method for generic GET requests
  Future<Map<String, dynamic>> getRequest(String path) async {
    return _getJson(path);
  }

  /// Public method for generic POST requests
  Future<Map<String, dynamic>> postRequest(
    String path, {
    required Map<String, dynamic> data,
    bool authenticated = true,
  }) async {
    return _postJson(path, data, authenticated: authenticated);
  }

  /// Public method for generic DELETE requests
  Future<void> deleteRequest(String path) async {
    final response = await _client
        .delete(_uri(path), headers: _jsonHeaders)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {}
    }
    final message = decoded is Map<String, dynamic>
        ? _structuredError(decoded)
        : _plainError(response.body);
    throw ApiException(
      message.isEmpty ? 'Request failed' : message,
      statusCode: response.statusCode,
    );
  }

  Future<List<Course>> listCourses() async {
    final data = await _getJson('/courses/');
    return _asList(data).map(Course.fromJson).toList();
  }

  Future<Course> getCourse(int id) async {
    final data = await _getJson('/courses/$id/');
    return Course.fromJson(data);
  }

  Future<Course> createCourse({
    required String title,
    required String filePath,
    String description = '',
  }) async {
    final request = http.MultipartRequest('POST', _uri('/courses/'));
    request.headers.addAll({
      'Accept': 'application/json',
      if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
    });
    request.fields['title'] = title;
    request.fields['description'] = description;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final response = await http.Response.fromStream(await request.send())
        .timeout(const Duration(seconds: 90));
    return Course.fromJson(_decodeResponse(response));
  }

  Future<Course> generateCourseSummary(int courseId) async {
    final data = await _postJson('/ai/courses/$courseId/summary/', {});
    return Course.fromJson(data);
  }

  Future<String> chatWithCourse({
    required int courseId,
    required String question,
  }) async {
    final data = await _postJson('/ai/courses/$courseId/chat/', {
      'question': question,
    });
    return (data['answer'] ?? '').toString();
  }

  Future<List<Quiz>> listQuizzes() async {
    final data = await _getJson('/quizzes/');
    return _asList(data).map(Quiz.fromJson).toList();
  }

  Future<Quiz> getQuiz(int id) async {
    final data = await _getJson('/quizzes/$id/');
    return Quiz.fromJson(data);
  }

  Future<Quiz> generateQuiz({
    required int courseId,
    int count = 8,
  }) async {
    final data = await _postJson('/quizzes/generate/', {
      'course_id': courseId,
      'count': count,
    });
    return Quiz.fromJson(data);
  }

  Future<List<LiveSession>> listLiveSessions() async {
    final data = await _getJson('/live/sessions/');
    return _asList(data).map(LiveSession.fromJson).toList();
  }

  Future<LiveSession> getLiveSession(int id) async {
    final data = await _getJson('/live/sessions/$id/');
    return LiveSession.fromJson(data);
  }

  Future<LiveSession> getLiveSessionByCode(String code) async {
    final data = await _getJson('/live/public/$code/');
    return LiveSession.fromJson(data);
  }

  Future<LiveSession> createLiveSession({
    required int quizId,
    int durationSeconds = 20,
  }) async {
    final data = await _postJson('/live/sessions/', {
      'quiz_id': quizId,
      'question_duration_seconds': durationSeconds,
    });
    return LiveSession.fromJson(data);
  }

  Future<LiveParticipant> joinLiveSession({
    required String code,
    required String displayName,
  }) async {
    final data = await _postJson('/live/sessions/join/', {
      'code': code,
      'display_name': displayName,
    });
    return LiveParticipant.fromJson(data);
  }

  Future<LiveSession> startLiveSession(int sessionId) async {
    final data = await _postJson('/live/sessions/$sessionId/start/', {});
    return LiveSession.fromJson(data);
  }

  Future<LiveSession> nextQuestion(int sessionId) async {
    final data =
        await _postJson('/live/sessions/$sessionId/next_question/', {});
    return LiveSession.fromJson(data);
  }

  Future<List<LeaderboardEntry>> leaderboard(int sessionId) async {
    final data = await _getJson('/live/sessions/$sessionId/leaderboard/');
    return _asList(data).map(LeaderboardEntry.fromJson).toList();
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final response = await _client
        .get(_uri(path), headers: _jsonHeaders)
        .timeout(const Duration(seconds: 12));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body, {
    bool authenticated = true,
  }) async {
    final headers = Map<String, String>.from(_jsonHeaders);
    if (!authenticated) {
      headers.remove('Authorization');
    }
    final response = await _client
        .post(
          _uri(path),
          headers: headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    return _decodeResponse(response);
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      return {'results': decoded};
    }
    final message = decoded is Map<String, dynamic>
        ? _structuredError(decoded)
        : _plainError(response.body);
    throw ApiException(
      message.isEmpty ? 'Request failed' : message,
      statusCode: response.statusCode,
    );
  }

  String _plainError(String body) {
    if (body.trim().isEmpty) return 'Request failed';
    final withoutTags = body.replaceAll(RegExp(r'<[^>]*>'), ' ');
    return withoutTags.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _structuredError(Map<String, dynamic> data) {
    final primary = data['detail'] ?? data['message'] ?? data['error'];
    if (primary != null) return _errorValue(primary);
    return data.entries
        .map((entry) => '${entry.key}: ${_errorValue(entry.value)}')
        .where((message) => message.trim().isNotEmpty)
        .join('\n');
  }

  String _errorValue(Object? value) {
    if (value is List) {
      return value
          .map(_errorValue)
          .where((item) => item.trim().isNotEmpty)
          .join(', ');
    }
    if (value is Map) {
      return value.entries
          .map((entry) => '${entry.key}: ${_errorValue(entry.value)}')
          .join(', ');
    }
    return (value ?? '').toString();
  }

  List<Map<String, dynamic>> _asList(Map<String, dynamic> data) {
    final value = data['results'] ?? data;
    if (value is List) {
      return value.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }
}

class User {
  const User({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.avatarUrl,
    required this.xpPoints,
    required this.streakDays,
  });

  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String avatarUrl;
  final int xpPoints;
  final int streakDays;

  String get displayName {
    final fullName =
        [firstName, lastName].where((part) => part.trim().isNotEmpty).join(' ');
    return fullName.isEmpty ? username : fullName;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return User(
      id: _int(json['id']),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      role: (profile['role'] ?? '').toString(),
      avatarUrl: (profile['avatar_url'] ?? '').toString(),
      xpPoints: _int(profile['xp_points']),
      streakDays: _int(profile['streak_days']),
    );
  }
}

class Course {
  const Course({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.shortSummary,
    required this.detailedSummary,
    required this.keyPoints,
    required this.formulas,
    required this.flashcards,
    required this.revisionRecommendations,
    required this.fileUrl,
    required this.originalFilename,
    required this.errorMessage,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String description;
  final String status;
  final String shortSummary;
  final String detailedSummary;
  final List<String> keyPoints;
  final List<String> formulas;
  final List<Map<String, dynamic>> flashcards;
  final List<String> revisionRecommendations;
  final String fileUrl;
  final String originalFilename;
  final String errorMessage;
  final DateTime? createdAt;

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: _int(json['id']),
        title: (json['title'] ?? 'Untitled course').toString(),
        description: (json['description'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        shortSummary: (json['short_summary'] ?? '').toString(),
        detailedSummary: (json['detailed_summary'] ?? '').toString(),
        keyPoints: _stringList(json['key_points']),
        formulas: _stringList(json['formulas']),
        flashcards: _objectList(json['flashcards']),
        revisionRecommendations: _stringList(json['revision_recommendations']),
        fileUrl: (json['file_url'] ?? '').toString(),
        originalFilename: (json['original_filename'] ?? '').toString(),
        errorMessage: (json['error_message'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      );
}

class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    required this.description,
    required this.questions,
  });

  final int id;
  final String title;
  final String description;
  final List<QuizQuestion> questions;

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
        id: _int(json['id']),
        title: (json['title'] ?? 'Quiz').toString(),
        description: (json['description'] ?? '').toString(),
        questions:
            _objectList(json['questions']).map(QuizQuestion.fromJson).toList(),
      );
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.text,
    required this.points,
    required this.options,
  });

  final int id;
  final String text;
  final int points;
  final List<AnswerChoice> options;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        id: _int(json['id']),
        text: (json['text'] ?? '').toString(),
        points: _int(json['points']),
        options:
            _objectList(json['options']).map(AnswerChoice.fromJson).toList(),
      );
}

class AnswerChoice {
  const AnswerChoice({
    required this.id,
    required this.text,
    required this.isCorrect,
  });

  final int id;
  final String text;
  final bool isCorrect;

  factory AnswerChoice.fromJson(Map<String, dynamic> json) => AnswerChoice(
        id: _int(json['id']),
        text: (json['text'] ?? '').toString(),
        isCorrect: json['is_correct'] == true,
      );
}

class LiveSession {
  const LiveSession({
    required this.id,
    required this.code,
    required this.status,
    required this.currentQuestionIndex,
    required this.durationSeconds,
    required this.participants,
    this.quiz,
  });

  final int id;
  final String code;
  final String status;
  final int currentQuestionIndex;
  final int durationSeconds;
  final List<LiveParticipant> participants;
  final Quiz? quiz;

  factory LiveSession.fromJson(Map<String, dynamic> json) => LiveSession(
        id: _int(json['id']),
        code: (json['code'] ?? '').toString(),
        status: (json['status'] ?? '').toString(),
        currentQuestionIndex: _int(json['current_question_index']),
        durationSeconds: _int(json['question_duration_seconds']),
        participants: _objectList(json['participants'])
            .map(LiveParticipant.fromJson)
            .toList(),
        quiz: json['quiz'] is Map<String, dynamic>
            ? Quiz.fromJson(json['quiz'] as Map<String, dynamic>)
            : null,
      );
}

class LiveParticipant {
  const LiveParticipant({
    required this.id,
    required this.displayName,
    required this.score,
    required this.correctAnswers,
  });

  final int id;
  final String displayName;
  final int score;
  final int correctAnswers;

  factory LiveParticipant.fromJson(Map<String, dynamic> json) =>
      LiveParticipant(
        id: _int(json['id']),
        displayName: (json['display_name'] ?? '').toString(),
        score: _int(json['score']),
        correctAnswers: _int(json['correct_answers']),
      );
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.displayName,
    required this.score,
    required this.correctAnswers,
  });

  final String displayName;
  final int score;
  final int correctAnswers;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        displayName: (json['display_name'] ?? json['name'] ?? '').toString(),
        score: _int(json['score']),
        correctAnswers: _int(json['correct_answers']),
      );
}

int _int(Object? value) {
  if (value is int) return value;
  return int.tryParse((value ?? '0').toString()) ?? 0;
}

List<Map<String, dynamic>> _objectList(Object? value) {
  if (value is List) {
    return value.whereType<Map<String, dynamic>>().toList();
  }
  return const [];
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value.map((item) => item.toString()).toList();
  }
  return const [];
}
