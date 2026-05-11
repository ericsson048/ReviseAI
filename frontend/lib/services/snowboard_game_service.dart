import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:reviseai_live/services/api_service.dart';

/// Holds the parameters for a `submitAnswer` call that failed due to a network
/// error and is waiting to be retried once connectivity is restored.
class _PendingSubmission {
  _PendingSubmission({
    required this.sessionId,
    required this.questionId,
    required this.pathId,
    required this.selectedOption,
    required this.timeTaken,
  });

  final int sessionId;
  final int questionId;
  final int pathId;
  final String selectedOption;
  final int timeTaken;
}

class SnowboardGameService {
  SnowboardGameService({required this.apiService}) {
    _startConnectivityListener();
  }

  final ApiService apiService;
  static const String _base = '/quizzes/snowboard';
  static const String _sessions = '/quizzes/snowboard-sessions';

  // ---------------------------------------------------------------------------
  // Offline buffering
  // ---------------------------------------------------------------------------

  final List<_PendingSubmission> _pendingQueue = [];
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  /// Starts listening for connectivity changes. When the device reconnects,
  /// any buffered submissions are flushed in order.
  void _startConnectivityListener() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final isConnected = results.isNotEmpty &&
          !results.every((r) => r == ConnectivityResult.none);
      if (isConnected && _pendingQueue.isNotEmpty) {
        _flushQueue();
      }
    });
  }

  /// Retries all pending submissions in FIFO order.
  /// Successfully retried items are removed from the queue.
  Future<void> _flushQueue() async {
    // Iterate over a snapshot so we can safely remove items while iterating.
    final snapshot = List<_PendingSubmission>.from(_pendingQueue);
    for (final pending in snapshot) {
      try {
        await apiService.postRequest(
          '$_sessions/${pending.sessionId}/submit_answer/',
          data: {
            'question_id': pending.questionId,
            'path_id': pending.pathId,
            'selected_option': pending.selectedOption,
            'time_taken': pending.timeTaken,
          },
        );
        _pendingQueue.remove(pending);
      } catch (_) {
        // Stop flushing on the first failure; we'll retry on the next
        // connectivity-restored event.
        break;
      }
    }
  }

  /// Releases resources. Call this when the service is no longer needed.
  void dispose() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Récupère tous les quiz Snowboard
  Future<List<SnowboardQuizModel>> getSnowboardQuizzes() async {
    try {
      final response = await apiService.getRequest('$_base/');
      final results = response['results'] as List;
      return results.map((q) => SnowboardQuizModel.fromJson(q)).toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement des quiz: $e');
    }
  }

  /// Récupère les détails d'un quiz Snowboard avec ses questions
  Future<SnowboardQuizDetailModel> getQuizDetails(int quizId) async {
    try {
      final response = await apiService.getRequest('$_base/$quizId/');
      return SnowboardQuizDetailModel.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors du chargement du quiz: $e');
    }
  }

  /// Récupère toutes les questions d'un quiz
  Future<List<SnowboardQuestionModel>> getQuizQuestions(int quizId) async {
    try {
      final response =
          await apiService.getRequest('$_base/$quizId/questions/');
      return (response as List)
          .map((q) => SnowboardQuestionModel.fromJson(q))
          .toList();
    } catch (e) {
      throw Exception('Erreur lors du chargement des questions: $e');
    }
  }

  /// Crée une nouvelle session de jeu.
  ///
  /// Session creation errors are NOT buffered — a valid session must exist
  /// before gameplay can begin. Any exception is rethrown to the caller.
  Future<SnowboardGameSessionModel> startGameSession(int quizId) async {
    final response = await apiService.postRequest(
      '$_base/$quizId/start_game/',
      data: {},
    );
    return SnowboardGameSessionModel.fromJson(response);
  }

  /// Soumet une réponse.
  ///
  /// If the API call fails due to a network error or an HTTP error response
  /// ([ApiException]), the submission is buffered locally and an optimistic
  /// result is returned so the player can continue the local game session
  /// (Req 9.4, 9.5). The buffer is flushed automatically when connectivity is
  /// restored.
  Future<Map<String, dynamic>> submitAnswer({
    required int sessionId,
    required int questionId,
    required int pathId,
    required String selectedOption,
    required int timeTaken,
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_sessions/$sessionId/submit_answer/',
        data: {
          'question_id': questionId,
          'path_id': pathId,
          'selected_option': selectedOption,
          'time_taken': timeTaken,
        },
      );
      return response;
    } catch (e) {
      // Buffer the submission so it can be retried when connectivity returns.
      _pendingQueue.add(_PendingSubmission(
        sessionId: sessionId,
        questionId: questionId,
        pathId: pathId,
        selectedOption: selectedOption,
        timeTaken: timeTaken,
      ));

      // Return an optimistic result so the game screen can continue locally.
      return {
        'is_correct': false,
        'points_earned': 0,
        'explanation': 'Réponse mise en attente...',
      };
    }
  }

  /// Récupère la prochaine question
  Future<Map<String, dynamic>> getNextQuestion(int sessionId) async {
    try {
      final response = await apiService.getRequest(
        '$_sessions/$sessionId/next_question/',
      );
      return response;
    } catch (e) {
      throw Exception('Erreur lors du chargement de la question: $e');
    }
  }

  /// Saute une question
  Future<Map<String, dynamic>> skipQuestion({
    required int sessionId,
    required int questionId,
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_sessions/$sessionId/skip_question/',
        data: {'question_id': questionId},
      );
      return response;
    } catch (e) {
      throw Exception('Erreur lors du saut: $e');
    }
  }

  /// Récupère les stats de la session
  Future<Map<String, dynamic>> getSessionStats(int sessionId) async {
    try {
      final response = await apiService.getRequest(
        '$_sessions/$sessionId/stats/',
      );
      return response;
    } catch (e) {
      throw Exception('Erreur lors du chargement des stats: $e');
    }
  }

  /// Génère un quiz Snowboard depuis un cours via l'IA
  Future<SnowboardQuizModel> generateFromCourse({
    required int courseId,
    int count = 5,
    String difficulty = 'medium',
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_base/generate_from_course/',
        data: {
          'course_id': courseId,
          'count': count,
          'difficulty': difficulty,
        },
      );
      return SnowboardQuizModel.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors de la génération du quiz: $e');
    }
  }

  /// Crée un nouveau quiz Snowboard
  Future<SnowboardQuizModel> createSnowboardQuiz({
    required String title,
    required String description,
    required String difficulty,
    required int totalQuestions,
    int? courseId,
  }) async {
    try {
      final response = await apiService.postRequest(
        '$_base/',
        data: {
          'title': title,
          'description': description,
          'difficulty': difficulty,
          'total_questions': totalQuestions,
          'course': courseId,
        },
      );
      return SnowboardQuizModel.fromJson(response);
    } catch (e) {
      throw Exception('Erreur lors de la création du quiz: $e');
    }
  }

  /// Publie un quiz
  Future<Map<String, dynamic>> publishQuiz(int quizId) async {
    try {
      final response = await apiService.postRequest(
        '$_base/$quizId/publish/',
        data: {},
      );
      return response;
    } catch (e) {
      throw Exception('Erreur lors de la publication: $e');
    }
  }
}

// Models
class SnowboardQuizModel {
  final int id;
  final String title;
  final String description;
  final String difficulty;
  final int totalQuestions;
  final bool isPublished;
  final DateTime createdAt;

  SnowboardQuizModel({
    required this.id,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.totalQuestions,
    required this.isPublished,
    required this.createdAt,
  });

  factory SnowboardQuizModel.fromJson(Map<String, dynamic> json) {
    return SnowboardQuizModel(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      difficulty: json['difficulty'],
      totalQuestions: json['total_questions'],
      isPublished: json['is_published'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class SnowboardQuizDetailModel {
  final int id;
  final String title;
  final String description;
  final String difficulty;
  final int totalQuestions;
  final int timeLimitPerQuestion;
  final int pointsPerCorrectAnswer;
  final bool isPublished;
  final List<SnowboardQuestionModel> questions;

  SnowboardQuizDetailModel({
    required this.id,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.totalQuestions,
    required this.timeLimitPerQuestion,
    required this.pointsPerCorrectAnswer,
    required this.isPublished,
    required this.questions,
  });

  factory SnowboardQuizDetailModel.fromJson(Map<String, dynamic> json) {
    return SnowboardQuizDetailModel(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      difficulty: json['difficulty'],
      totalQuestions: json['total_questions'],
      timeLimitPerQuestion: json['time_limit_per_question'],
      pointsPerCorrectAnswer: json['points_per_correct_answer'],
      isPublished: json['is_published'],
      questions: (json['questions'] as List)
          .map((q) => SnowboardQuestionModel.fromJson(q))
          .toList(),
    );
  }
}

class SnowboardQuestionModel {
  final int id;
  final String text;
  final String explanation;
  final int order;
  final List<SnowboardPathModel> paths;

  SnowboardQuestionModel({
    required this.id,
    required this.text,
    required this.explanation,
    required this.order,
    required this.paths,
  });

  factory SnowboardQuestionModel.fromJson(Map<String, dynamic> json) {
    return SnowboardQuestionModel(
      id: json['id'],
      text: json['text'],
      explanation: json['explanation'],
      order: json['order'],
      paths: (json['paths'] as List)
          .map((p) => SnowboardPathModel.fromJson(p))
          .toList(),
    );
  }
}

class SnowboardPathModel {
  final int id;
  final int position; // 0, 1, 2
  final String pathType; // 'correct', 'wrong'
  final String label;
  final int order;
  final SnowboardAnswerModel? answer;

  SnowboardPathModel({
    required this.id,
    required this.position,
    required this.pathType,
    required this.label,
    required this.order,
    this.answer,
  });

  factory SnowboardPathModel.fromJson(Map<String, dynamic> json) {
    return SnowboardPathModel(
      id: json['id'],
      position: json['position'],
      pathType: json['path_type'],
      label: json['label'],
      order: json['order'],
      answer: json['answer'] != null
          ? SnowboardAnswerModel.fromJson(json['answer'])
          : null,
    );
  }
}

class SnowboardAnswerModel {
  final int id;
  final String optionA;
  final String optionB;
  final String optionC;
  final String correctOption;
  final String explanation;

  SnowboardAnswerModel({
    required this.id,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.correctOption,
    required this.explanation,
  });

  factory SnowboardAnswerModel.fromJson(Map<String, dynamic> json) {
    return SnowboardAnswerModel(
      id: json['id'],
      optionA: json['option_a'],
      optionB: json['option_b'],
      optionC: json['option_c'],
      correctOption: json['correct_option'],
      explanation: json['explanation'],
    );
  }
}

class SnowboardGameSessionModel {
  final int id;
  final int quizId;
  final String status; // 'in_progress', 'completed', 'abandoned'
  final int score;
  final int totalPointsPossible;
  final int questionsAnswered;
  final DateTime startedAt;
  final DateTime? completedAt;

  SnowboardGameSessionModel({
    required this.id,
    required this.quizId,
    required this.status,
    required this.score,
    required this.totalPointsPossible,
    required this.questionsAnswered,
    required this.startedAt,
    this.completedAt,
  });

  factory SnowboardGameSessionModel.fromJson(Map<String, dynamic> json) {
    return SnowboardGameSessionModel(
      id: json['id'],
      quizId: json['quiz'],
      status: json['status'],
      score: json['score'],
      totalPointsPossible: json['total_points_possible'],
      questionsAnswered: json['questions_answered'],
      startedAt: DateTime.parse(json['started_at']),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
    );
  }
}
