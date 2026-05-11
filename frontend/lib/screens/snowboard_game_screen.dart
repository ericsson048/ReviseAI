// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:reviseai_live/services/snowboard_game_service.dart';
import 'package:reviseai_live/services/api_service.dart';
import 'package:reviseai_live/services/gyroscope_service.dart';
import 'package:reviseai_live/services/snowboard_audio_service.dart';
import 'package:reviseai_live/services/gamification_service.dart';
import 'package:reviseai_live/models/snowboard_game_state.dart';
import 'package:reviseai_live/widgets/snowboard/character_select_screen.dart';
import 'package:reviseai_live/widgets/snowboard/hud_overlay.dart';
import 'package:reviseai_live/widgets/snowboard/game_over_screen.dart' as game_over_widget;
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────
//  CONSTANTS & PALETTE
// ─────────────────────────────────────────────
const Color _kSkyTop = Color(0xFF0D47A1);
const Color _kSkyBottom = Color(0xFF42A5F5);
const Color _kSnowWhite = Color(0xFFF0F8FF);
const Color _kTeal = Color(0xFF0D9488);
const Color _kOrange = Color(0xFFFF6B35);

const Color _kPathLeft = Color(0xFFE53935);
const Color _kPathCenter = Color(0xFFFDD835);
const Color _kPathRight = Color(0xFF1E88E5);

// ─────────────────────────────────────────────
//  GAME PHASE ENUM
// ─────────────────────────────────────────────
enum GamePhase {
  descending,
  answeringQuestion,
  feedback,
  gameOver,
}

// ─────────────────────────────────────────────
//  SNOW PARTICLE
// ─────────────────────────────────────────────
class SnowParticle {
  double x, y, size, speed, opacity;
  SnowParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}

// ─────────────────────────────────────────────
//  SNOWBOARD GAME SCREEN WRAPPER
// ─────────────────────────────────────────────
class SnowboardGameScreenWrapper extends StatefulWidget {
  final int quizId;
  const SnowboardGameScreenWrapper({Key? key, required this.quizId})
      : super(key: key);

  @override
  State<SnowboardGameScreenWrapper> createState() =>
      _SnowboardGameScreenWrapperState();
}

class _SnowboardGameScreenWrapperState
    extends State<SnowboardGameScreenWrapper> {
  late SnowboardGameService _service;
  late Future<_GameLoadResult> _loadFuture;

  @override
  void initState() {
    super.initState();
    _service = SnowboardGameService(apiService: ApiService.instance);
    _loadFuture = _loadGame();
  }

  Future<_GameLoadResult> _loadGame() async {
    final results = await Future.wait([
      _service.getQuizDetails(widget.quizId),
      _service.startGameSession(widget.quizId),
    ]);
    return _GameLoadResult(
      quizDetails: results[0] as SnowboardQuizDetailModel,
      session: results[1] as SnowboardGameSessionModel,
    );
  }

  bool _showInstructions = true;

  @override
  Widget build(BuildContext context) {
    // Show how-to-play screen before loading
    if (_showInstructions) {
      return _HowToPlayScreen(
        onStart: () => setState(() => _showInstructions = false),
      );
    }

    return FutureBuilder<_GameLoadResult>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }
        if (snapshot.hasError) {
          return _ErrorScreen(
            error: snapshot.error.toString(),
            onRetry: () => setState(() => _loadFuture = _loadGame()),
          );
        }
        final data = snapshot.data!;
        return SnowboardGameScreen(
          quizId: widget.quizId,
          quizDetails: data.quizDetails,
          session: data.session,
          service: _service,
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  HOW TO PLAY SCREEN
// ─────────────────────────────────────────────
class _HowToPlayScreen extends StatelessWidget {
  final VoidCallback onStart;
  const _HowToPlayScreen({required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kSkyTop, _kSkyBottom, _kSnowWhite],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Back button
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    children: [
                      const Text('🏂', style: TextStyle(fontSize: 64)),
                      const SizedBox(height: 12),
                      const Text(
                        'Snowboard Quiz Adventure',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Apprends en t\'amusant !',
                        style: TextStyle(
                          color: Colors.white.withOpacity(.8),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Instructions card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white30),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '📖 Comment jouer ?',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _HowToStep(
                                  number: '1',
                                  emoji: '🎿',
                                  title: 'Descends la pente',
                                  description:
                                      'Ton snowboarder dévale automatiquement la montagne.',
                                ),
                                const SizedBox(height: 16),
                                _HowToStep(
                                  number: '2',
                                  emoji: '🚪',
                                  title: 'Lis la question',
                                  description:
                                      'La question apparaît en haut de l\'écran.\n'
                                      '3 portes = 3 réponses (A, B, C) sur la pente !',
                                ),
                                const SizedBox(height: 16),
                                _HowToStep(
                                  number: '3',
                                  emoji: '❓',
                                  title: 'Fonce dans la bonne porte !',
                                  description:
                                      'Glisse vers la porte de la bonne réponse.\n'
                                      'Tu as un temps limité — sois rapide !',
                                ),
                                const SizedBox(height: 16),
                                _HowToStep(
                                  number: '4',
                                  emoji: '⭐',
                                  title: 'Gagne des points',
                                  description:
                                      'Bonne réponse = points bonus !\n'
                                      'Mauvais chemin = essaie encore.',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Tips
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withOpacity(.2)),
                        ),
                        child: Row(children: [
                          const Text('💡', style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Astuce : Glisse à gauche pour la réponse A, à droite pour C, ou tape au centre pour B !',
                              style: TextStyle(
                                color: Colors.white.withOpacity(.9),
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 28),
                      // Choose character button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.white.withOpacity(.15),
                            border: Border.all(color: Colors.white38),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const CharacterSelectScreen(),
                                  ),
                                );
                              },
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('🏂',
                                      style: TextStyle(fontSize: 20)),
                                  SizedBox(width: 10),
                                  Text(
                                    'Choisir un personnage',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Start button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [_kOrange, Color(0xFFFF8C42)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _kOrange.withOpacity(.4),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onStart,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('🏂',
                                      style: TextStyle(fontSize: 22)),
                                  SizedBox(width: 10),
                                  Text(
                                    'C\'est parti !',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowToStep extends StatelessWidget {
  final String number;
  final String emoji;
  final String title;
  final String description;

  const _HowToStep({
    required this.number,
    required this.emoji,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _kOrange,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: Colors.white.withOpacity(.8),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameLoadResult {
  final SnowboardQuizDetailModel quizDetails;
  final SnowboardGameSessionModel session;
  _GameLoadResult({required this.quizDetails, required this.session});
}


// ─────────────────────────────────────────────
//  LOADING SCREEN
// ─────────────────────────────────────────────
class _LoadingScreen extends StatefulWidget {
  const _LoadingScreen();

  @override
  State<_LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<_LoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.8, end: 1.2).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kSkyTop, _kSkyBottom, _kSnowWhite],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _pulse,
                child: const Text('🏂',
                    style: TextStyle(fontSize: 72)),
              ),
              const SizedBox(height: 24),
              const Text(
                'Préparation de la piste...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 200,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white30,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ERROR SCREEN
// ─────────────────────────────────────────────
class _ErrorScreen extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorScreen({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kSkyTop, _kSkyBottom],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('❌', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                const Text(
                  'Oups! Quelque chose s\'est mal passé.',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kOrange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SLOPE PAINTER  (the visual heart)
// ─────────────────────────────────────────────
class SlopePainter extends CustomPainter {
  final double slopeOffset;
  final GamePhase phase;
  final int snowboarderLane; // 0=left 1=center 2=right
  final int? selectedPathIndex;
  final List<SnowParticle> particles;
  final List<SnowboardPathModel>? paths;
  final double gateProgress; // 0→1 gates slide in
  final List<ObstacleModel> obstacles;
  final List<BonusItemModel> bonusItems;
  final int streak;
  /// Current difficulty level — controls snowstorm and curved lane visuals.
  final DifficultyLevel difficulty;
  /// Emoji representing the player's selected character (Req 11.1).
  final String characterEmoji;
  /// Whether to render radial speed lines (Req 2.6).
  final bool showSpeedLines;
  /// Answer labels for the 3 gates: ['Option A text', 'Option B text', 'Option C text']
  final List<String>? answerLabels;
  /// Whether the last selected answer was correct (for gate highlight after selection).
  final bool? isCorrectAnswer;
  /// Index (0/1/2) of the correct answer gate — used to highlight it green after a wrong selection.
  final int? correctAnswerIndex;

  SlopePainter({
    required this.slopeOffset,
    required this.phase,
    required this.snowboarderLane,
    required this.particles,
    this.selectedPathIndex,
    this.paths,
    this.gateProgress = 0,
    this.obstacles = const [],
    this.bonusItems = const [],
    this.streak = 0,
    this.difficulty = DifficultyLevel.easy,
    this.characterEmoji = '🏂',
    this.showSpeedLines = false,
    this.answerLabels,
    this.isCorrectAnswer,
    this.correctAnswerIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawSky(canvas, size);
    _drawMountains(canvas, size);
    _drawSlope(canvas, size);
    _drawTrees(canvas, size);
    _drawSnowParticles(canvas, size);
    _drawObstacles(canvas, size);
    _drawBonusItems(canvas, size);
    if (phase == GamePhase.answeringQuestion) {
      _drawGates(canvas, size);
    }
    _drawSpeedLines(canvas, size);
    _drawSnowboarder(canvas, size);
    _drawStreakFire(canvas, size);
  }

  void _drawSky(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height * 0.45);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_kSkyTop, _kSkyBottom],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _drawMountains(Canvas canvas, Size size) {
    final horizonY = size.height * 0.38;
    final paint = Paint()..style = PaintingStyle.fill;

    // Far mountains (lighter)
    paint.color = const Color(0xFF5C8FC7).withOpacity(0.6);
    final farPath = Path();
    farPath.moveTo(0, horizonY);
    farPath.lineTo(size.width * 0.1, horizonY - size.height * 0.12);
    farPath.lineTo(size.width * 0.25, horizonY - size.height * 0.06);
    farPath.lineTo(size.width * 0.4, horizonY - size.height * 0.16);
    farPath.lineTo(size.width * 0.55, horizonY - size.height * 0.08);
    farPath.lineTo(size.width * 0.7, horizonY - size.height * 0.18);
    farPath.lineTo(size.width * 0.85, horizonY - size.height * 0.09);
    farPath.lineTo(size.width, horizonY - size.height * 0.13);
    farPath.lineTo(size.width, horizonY);
    farPath.close();
    canvas.drawPath(farPath, paint);

    // Snow caps
    paint.color = Colors.white.withOpacity(0.85);
    final capPath = Path();
    capPath.moveTo(size.width * 0.38, horizonY - size.height * 0.16);
    capPath.lineTo(size.width * 0.4, horizonY - size.height * 0.16);
    capPath.lineTo(size.width * 0.43, horizonY - size.height * 0.11);
    capPath.lineTo(size.width * 0.37, horizonY - size.height * 0.11);
    capPath.close();
    canvas.drawPath(capPath, paint);

    final capPath2 = Path();
    capPath2.moveTo(size.width * 0.68, horizonY - size.height * 0.18);
    capPath2.lineTo(size.width * 0.70, horizonY - size.height * 0.18);
    capPath2.lineTo(size.width * 0.73, horizonY - size.height * 0.12);
    capPath2.lineTo(size.width * 0.67, horizonY - size.height * 0.12);
    capPath2.close();
    canvas.drawPath(capPath2, paint);
  }

  void _drawSlope(Canvas canvas, Size size) {
    final horizonY = size.height * 0.38;
    final vpX = size.width * 0.5; // vanishing point X

    // Snow ground
    final groundRect =
        Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY);
    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFD6EAF8),
          _kSnowWhite,
        ],
      ).createShader(groundRect);
    canvas.drawRect(groundRect, groundPaint);

    // At medium+ difficulty, compute a sinusoidal lane offset for curved sections
    // (Requirement 7.3 — curved lane sections at medium difficulty)
    final double curveOffset = (difficulty == DifficultyLevel.medium ||
            difficulty == DifficultyLevel.hard ||
            difficulty == DifficultyLevel.extreme)
        ? sin(slopeOffset * pi * 2) * 0.04 // ±4% of screen width
        : 0.0;

    // Perspective lane dividers (3 lanes = 4 lines)
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final shadowPaint = Paint()
      ..color = Colors.blueGrey.withOpacity(0.18)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    // Lane boundary fractions at bottom of screen — shifted by curve offset
    final bottomFractions = [
      0.05 + curveOffset,
      0.33 + curveOffset,
      0.67 + curveOffset,
      0.95 + curveOffset,
    ];
    for (final frac in bottomFractions) {
      final topX = vpX;
      final bottomX = size.width * frac;
      // shadow
      canvas.drawLine(
          Offset(topX, horizonY), Offset(bottomX + 2, size.height), shadowPaint);
      // line
      canvas.drawLine(
          Offset(topX, horizonY), Offset(bottomX, size.height), linePaint);
    }

    // Dashed center lines (perspective dashes scrolling)
    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (int lane = 0; lane < 3; lane++) {
      final bFrac = bottomFractions[lane] +
          (bottomFractions[lane + 1] - bottomFractions[lane]) / 2;
      final bottomX = size.width * bFrac;
      _drawPerspectiveDashes(
          canvas, size, vpX, horizonY, bottomX, dashPaint, slopeOffset);
    }
  }

  void _drawPerspectiveDashes(Canvas canvas, Size size, double vpX,
      double horizonY, double bottomX, Paint paint, double offset) {
    const dashCount = 8;
    for (int i = 0; i < dashCount; i++) {
      final t1 = ((i / dashCount) + offset * 0.3) % 1.0;
      final t2 = (((i + 0.4) / dashCount) + offset * 0.3) % 1.0;
      if (t1 > t2) continue;
      final y1 = horizonY + (size.height - horizonY) * t1;
      final y2 = horizonY + (size.height - horizonY) * t2;
      final x1 = vpX + (bottomX - vpX) * t1;
      final x2 = vpX + (bottomX - vpX) * t2;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }
  }

  void _drawTrees(Canvas canvas, Size size) {
    final horizonY = size.height * 0.38;
    final treePaint = Paint()..style = PaintingStyle.fill;

    // Trees scroll with slopeOffset
    final treePositions = [
      // (xFrac, yFrac, scale)
      (0.02, 0.42, 0.7),
      (0.04, 0.52, 0.9),
      (0.01, 0.65, 1.1),
      (0.03, 0.78, 1.3),
      (0.06, 0.88, 1.5),
      (0.98, 0.44, 0.7),
      (0.96, 0.55, 0.9),
      (0.99, 0.67, 1.1),
      (0.97, 0.80, 1.3),
      (0.94, 0.90, 1.5),
    ];

    for (final pos in treePositions) {
      final rawY = pos.$2 + slopeOffset * 0.4;
      final yFrac = rawY % 1.0;
      if (yFrac < (horizonY / size.height)) continue;
      final x = size.width * pos.$1;
      final y = size.height * yFrac;
      final scale = pos.$3 * (yFrac - horizonY / size.height) * 2.5;
      _drawTree(canvas, treePaint, x, y, scale * 28);
    }
  }

  void _drawTree(Canvas canvas, Paint paint, double x, double y, double h) {
    if (h < 4) return;
    // Trunk
    paint.color = const Color(0xFF5D4037);
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(x, y + h * 0.1),
            width: h * 0.12,
            height: h * 0.25),
        paint);
    // Foliage layers
    final greens = [
      const Color(0xFF1B5E20),
      const Color(0xFF2E7D32),
      const Color(0xFF388E3C),
    ];
    for (int i = 0; i < 3; i++) {
      paint.color = greens[i];
      final layerH = h * (0.55 - i * 0.1);
      final layerY = y - h * 0.1 - i * h * 0.18;
      final path = Path()
        ..moveTo(x, layerY - layerH)
        ..lineTo(x + layerH * 0.55, layerY)
        ..lineTo(x - layerH * 0.55, layerY)
        ..close();
      canvas.drawPath(path, paint);
    }
    // Snow on top
    paint.color = Colors.white.withOpacity(0.8);
    final snowPath = Path()
      ..moveTo(x, y - h * 0.95)
      ..lineTo(x + h * 0.18, y - h * 0.65)
      ..lineTo(x - h * 0.18, y - h * 0.65)
      ..close();
    canvas.drawPath(snowPath, paint);
  }

  void _drawSnowParticles(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    
    // Base snow particles (always present)
    for (final p in particles) {
      paint.color = Colors.white.withOpacity(p.opacity);
      canvas.drawCircle(
          Offset(p.x * size.width, p.y * size.height), p.size, paint);
    }
    
    // Snowstorm overlay at hard difficulty (Requirement 7.4)
    // Increase particle density and add motion blur effect
    if (difficulty == DifficultyLevel.hard ||
        difficulty == DifficultyLevel.extreme) {
      _drawSnowstormOverlay(canvas, size, paint);
    }
  }
  
  /// Draws an intensified snowstorm particle overlay for hard difficulty.
  /// Adds extra particles with motion blur to create a blizzard effect.
  void _drawSnowstormOverlay(Canvas canvas, Size size, Paint paint) {
    // Use slopeOffset as animation seed for storm particles
    final rng = Random((slopeOffset * 1000).toInt());
    
    // Add 40 extra storm particles (in addition to base 80)
    for (int i = 0; i < 40; i++) {
      final x = rng.nextDouble();
      final y = (rng.nextDouble() + slopeOffset * 2) % 1.0;
      final size_ = 1.5 + rng.nextDouble() * 3.5;
      final opacity = 0.4 + rng.nextDouble() * 0.5;
      
      paint.color = Colors.white.withOpacity(opacity);
      
      // Draw particle with slight horizontal motion blur
      final xOffset = (rng.nextDouble() - 0.5) * 4;
      canvas.drawCircle(
          Offset(x * size.width + xOffset, y * size.height), size_, paint);
      
      // Add motion streak for larger particles
      if (size_ > 2.5) {
        paint.color = Colors.white.withOpacity(opacity * 0.3);
        canvas.drawLine(
          Offset(x * size.width + xOffset, y * size.height),
          Offset(x * size.width + xOffset - 3, y * size.height + 8),
          paint..strokeWidth = 1.0,
        );
      }
    }
  }

  void _drawGates(Canvas canvas, Size size) {
    final horizonY = size.height * 0.38;
    const bottomFractions = [0.05, 0.33, 0.67, 0.95];
    final vpX = size.width * 0.5;
    final gateY = horizonY + (size.height - horizonY) * 0.45;
    const t = 0.45;

    const gateColors = [_kPathLeft, _kPathCenter, _kPathRight];
    const optionLetters = ['A', 'B', 'C'];

    for (int lane = 0; lane < 3; lane++) {
      final leftFrac = bottomFractions[lane];
      final rightFrac = bottomFractions[lane + 1];
      final leftX = vpX + (size.width * leftFrac - vpX) * t;
      final rightX = vpX + (size.width * rightFrac - vpX) * t;
      final centerX = (leftX + rightX) / 2;

      final isSelected = selectedPathIndex == lane;
      final isCorrectGate = correctAnswerIndex == lane;

      // Determine gate color after selection
      Color color;
      if (selectedPathIndex == null) {
        // No selection yet — normal colors
        color = gateColors[lane];
      } else if (isSelected) {
        // The gate the player chose
        color = isCorrectAnswer == true
            ? const Color(0xFF00C853)  // green — correct
            : const Color(0xFFD50000); // red   — wrong
      } else if (isCorrectGate && isCorrectAnswer == false) {
        // Reveal the correct gate in green when player was wrong
        color = const Color(0xFF00C853);
      } else {
        // Other gates — grey out
        color = gateColors[lane].withOpacity(0.25);
      }

      // Gate slide-in animation
      final slideOffset = (1.0 - gateProgress) * size.height * 0.3;

      final gatePaint = Paint()
        ..color = color.withOpacity(
            selectedPathIndex == null ? 0.82 :
            (isSelected || isCorrectGate) ? 1.0 : 0.35)
        ..style = PaintingStyle.fill;

      final borderPaint = Paint()
        ..color = Colors.white.withOpacity(
            selectedPathIndex == null ? 0.9 :
            (isSelected || isCorrectGate) ? 1.0 : 0.3)
        ..strokeWidth = (isSelected || isCorrectGate) ? 3.5 : 1.5
        ..style = PaintingStyle.stroke;

      // Gate arch
      final gateWidth = (rightX - leftX) * 0.85;
      final gateHeight = gateWidth * 1.2;
      final gateRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, gateY - gateHeight / 2 + slideOffset),
          width: gateWidth,
          height: gateHeight,
        ),
        const Radius.circular(8),
      );

      // Shadow
      final shadowPaint = Paint()
        ..color = Colors.black.withOpacity(0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawRRect(gateRect.shift(const Offset(3, 4)), shadowPaint);

      canvas.drawRRect(gateRect, gatePaint);
      canvas.drawRRect(gateRect, borderPaint);

      // Option letter (A, B, C) — large, at top of gate
      final letterStyle = TextStyle(
        color: Colors.white,
        fontSize: gateWidth * 0.28,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      );
      final letterTp = TextPainter(
        text: TextSpan(text: optionLetters[lane], style: letterStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: gateWidth);
      letterTp.paint(
        canvas,
        Offset(
          centerX - letterTp.width / 2,
          gateY - gateHeight + gateHeight * 0.12 + slideOffset,
        ),
      );

      // Answer text (short, max 20 chars + ellipsis) — below the letter
      if (answerLabels != null && lane < answerLabels!.length) {
        final rawText = answerLabels![lane];
        final displayText = rawText.length > 22
            ? '${rawText.substring(0, 20)}...'
            : rawText;
        final textStyle = TextStyle(
          color: Colors.white.withOpacity(selectedPathIndex != null && !isSelected ? 0.5 : 0.92),
          fontSize: gateWidth * 0.12,
          fontWeight: FontWeight.w600,
          height: 1.3,
        );
        final tp2 = TextPainter(
          text: TextSpan(text: displayText, style: textStyle),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: gateWidth * 0.88);
        tp2.paint(
          canvas,
          Offset(
            centerX - tp2.width / 2,
            gateY - gateHeight + gateHeight * 0.45 + slideOffset,
          ),
        );
      }

      // Selected glow
      if (isSelected) {
        final glowPaint = Paint()
          ..color = color.withOpacity(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
        canvas.drawRRect(gateRect, glowPaint);
      }
    }
  }

  void _drawSpeedLines(Canvas canvas, Size size) {
    if (!showSpeedLines) return;
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final rng = Random(42);
    for (int i = 0; i < 12; i++) {
      final x = rng.nextDouble() * size.width * 0.12;
      final y = size.height * 0.4 + rng.nextDouble() * size.height * 0.55;
      final len = 20 + rng.nextDouble() * 40;
      canvas.drawLine(Offset(x, y), Offset(x + 4, y + len), paint);
    }
    for (int i = 0; i < 12; i++) {
      final x = size.width * 0.88 + rng.nextDouble() * size.width * 0.12;
      final y = size.height * 0.4 + rng.nextDouble() * size.height * 0.55;
      final len = 20 + rng.nextDouble() * 40;
      canvas.drawLine(Offset(x, y), Offset(x - 4, y + len), paint);
    }
  }

  void _drawSnowboarder(Canvas canvas, Size size) {
    final horizonY = size.height * 0.38;
    const bottomFractions = [0.05, 0.33, 0.67, 0.95];
    final vpX = size.width * 0.5;

    // Snowboarder sits at ~70% down the slope
    const t = 0.70;
    final leftFrac = bottomFractions[snowboarderLane];
    final rightFrac = bottomFractions[snowboarderLane + 1];
    final leftX = vpX + (size.width * leftFrac - vpX) * t;
    final rightX = vpX + (size.width * rightFrac - vpX) * t;
    final centerX = (leftX + rightX) / 2;
    final y = horizonY + (size.height - horizonY) * t;

    // Shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(centerX, y + 18), width: 36, height: 10),
        shadowPaint);

    // Emoji snowboarder via TextPainter
    final tp = TextPainter(
      text: TextSpan(text: characterEmoji, style: const TextStyle(fontSize: 32)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerX - tp.width / 2, y - tp.height / 2));
  }

  // ── Perspective helper ────────────────────────────────────────────────────

  /// Returns the screen X coordinate for the center of [lane] at slope
  /// depth [t] (0.0 = horizon, 1.0 = bottom of screen).
  double _laneX(Size size, int lane, double t) {
    const bottomFractions = [0.05, 0.33, 0.67, 0.95];
    final vpX = size.width * 0.5;
    final leftX = vpX + (size.width * bottomFractions[lane] - vpX) * t;
    final rightX = vpX + (size.width * bottomFractions[lane + 1] - vpX) * t;
    return (leftX + rightX) / 2;
  }

  /// Returns the screen Y coordinate for slope depth [t].
  double _laneY(Size size, double t) {
    final horizonY = size.height * 0.38;
    return horizonY + (size.height - horizonY) * t;
  }

  // ── Obstacle rendering (Requirement 5.1) ─────────────────────────────────

  /// Maps each [ObstacleType] to an emoji string.
  static String _obstacleEmoji(ObstacleType type) {
    switch (type) {
      case ObstacleType.tree:
        return '🌲';
      case ObstacleType.rock:
        return '🪨';
      case ObstacleType.snowball:
        return '⛄';
      case ObstacleType.penguin:
        return '🐧';
      case ObstacleType.barrier:
        return '🚧';
      case ObstacleType.ramp:
        return '📐';
      case ObstacleType.icePatch:
        return '🧊';
    }
  }

  /// Renders each [ObstacleModel] as an emoji at its perspective-projected
  /// position on the slope (Requirement 5.1).
  void _drawObstacles(Canvas canvas, Size size) {
    if (obstacles.isEmpty) return;

    for (final obstacle in obstacles) {
      // yPosition 0.0 = top of slope (horizon), 1.0 = bottom of screen.
      // We map it to the perspective t parameter (0 = horizon, 1 = bottom).
      final t = obstacle.yPosition.clamp(0.0, 1.0);
      final x = _laneX(size, obstacle.lane, t);
      final y = _laneY(size, t);

      // Scale the emoji with perspective depth (smaller near horizon).
      final scale = 0.4 + t * 0.6; // 0.4 at top, 1.0 at bottom
      final fontSize = (28 * scale).clamp(8.0, 32.0);

      // Shadow beneath the obstacle
      final shadowPaint = Paint()
        ..color = Colors.black.withOpacity(0.2 * scale)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y + fontSize * 0.4),
          width: fontSize * 0.9,
          height: fontSize * 0.25,
        ),
        shadowPaint,
      );

      // Emoji sprite
      final tp = TextPainter(
        text: TextSpan(
          text: _obstacleEmoji(obstacle.type),
          style: TextStyle(fontSize: fontSize),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  // ── Bonus item rendering (Requirement 6.1) ────────────────────────────────

  /// Maps each [BonusType] to an emoji string.
  static String _bonusEmoji(BonusType type) {
    switch (type) {
      case BonusType.turbo:
        return '⚡';
      case BonusType.shield:
        return '🛡️';
      case BonusType.magnet:
        return '🧲';
      case BonusType.timeSlow:
        return '⏳';
    }
  }

  /// Renders each [BonusItemModel] as a luminous star with blue glow and
  /// particle halo (Requirement 6.1).
  void _drawBonusItems(Canvas canvas, Size size) {
    if (bonusItems.isEmpty) return;

    // Use slopeOffset as a simple animation seed so the halo pulses.
    final pulse = (sin(slopeOffset * 8) * 0.5 + 0.5); // 0.0–1.0

    for (final item in bonusItems) {
      final t = item.yPosition.clamp(0.0, 1.0);
      final x = _laneX(size, item.lane, t);
      final y = _laneY(size, t);

      final scale = 0.4 + t * 0.6;
      final baseRadius = (18 * scale).clamp(6.0, 22.0);

      // ── Outer blue glow ──────────────────────────────────────────────────
      final glowRadius = baseRadius * (1.6 + pulse * 0.4);
      final glowPaint = Paint()
        ..color = const Color(0xFF29B6F6).withOpacity(0.25 + pulse * 0.15)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius * 0.8);
      canvas.drawCircle(Offset(x, y), glowRadius, glowPaint);

      // ── Inner bright core ────────────────────────────────────────────────
      final corePaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withOpacity(0.95),
            const Color(0xFF29B6F6).withOpacity(0.8),
            const Color(0xFF0288D1).withOpacity(0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(
          Rect.fromCircle(center: Offset(x, y), radius: baseRadius),
        );
      canvas.drawCircle(Offset(x, y), baseRadius, corePaint);

      // ── Particle halo (8 small dots orbiting the item) ───────────────────
      const particleCount = 8;
      final particlePaint = Paint()
        ..color = const Color(0xFF81D4FA).withOpacity(0.7)
        ..style = PaintingStyle.fill;
      final orbitRadius = baseRadius * (1.8 + pulse * 0.3);
      for (int i = 0; i < particleCount; i++) {
        final angle =
            (i / particleCount) * 2 * pi + slopeOffset * 4;
        final px = x + cos(angle) * orbitRadius;
        final py = y + sin(angle) * orbitRadius;
        final dotRadius = (2.5 * scale).clamp(1.0, 3.5);
        canvas.drawCircle(Offset(px, py), dotRadius, particlePaint);
      }

      // ── Star shape ───────────────────────────────────────────────────────
      _drawStar(canvas, Offset(x, y), baseRadius * 0.65, 5,
          const Color(0xFFFFFFFF).withOpacity(0.9));

      // ── Bonus type emoji (small, above the star) ─────────────────────────
      final emojiSize = (14 * scale).clamp(6.0, 16.0);
      final tp = TextPainter(
        text: TextSpan(
          text: _bonusEmoji(item.type),
          style: TextStyle(fontSize: emojiSize),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(x - tp.width / 2, y - baseRadius - tp.height - 2),
      );
    }
  }

  /// Draws a [points]-pointed star centred at [center] with outer radius
  /// [outerRadius] and inner radius = outerRadius * 0.45.
  void _drawStar(
      Canvas canvas, Offset center, double outerRadius, int points, Color color) {
    final innerRadius = outerRadius * 0.45;
    final path = Path();
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerRadius : innerRadius;
      final angle = (i / (points * 2)) * 2 * pi - pi / 2;
      final px = center.dx + cos(angle) * r;
      final py = center.dy + sin(angle) * r;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  // ── Streak fire rendering (Requirement 4.5) ───────────────────────────────

  /// Renders blue fire particles on the snowboarder's board when [streak] ≥ 2
  /// (Requirement 4.5).
  void _drawStreakFire(Canvas canvas, Size size) {
    if (streak < 2) return;

    final horizonY = size.height * 0.38;
    const bottomFractions = [0.05, 0.33, 0.67, 0.95];
    final vpX = size.width * 0.5;

    const t = 0.70; // same depth as the snowboarder
    final leftFrac = bottomFractions[snowboarderLane];
    final rightFrac = bottomFractions[snowboarderLane + 1];
    final leftX = vpX + (size.width * leftFrac - vpX) * t;
    final rightX = vpX + (size.width * rightFrac - vpX) * t;
    final centerX = (leftX + rightX) / 2;
    final boardY = horizonY + (size.height - horizonY) * t + 14;

    // Intensity increases with streak (capped at streak 6 for visual reasons).
    final intensity = (streak - 1).clamp(1, 5) / 5.0; // 0.2–1.0
    final particleCount = 6 + (intensity * 10).round(); // 8–16 particles

    // Use slopeOffset as animation seed so particles flicker.
    final rng = Random((slopeOffset * 1000).toInt());

    for (int i = 0; i < particleCount; i++) {
      final xOffset = (rng.nextDouble() - 0.5) * 28;
      final yOffset = -(rng.nextDouble() * 22 * intensity);
      final particleX = centerX + xOffset;
      final particleY = boardY + yOffset;
      final radius = (2.0 + rng.nextDouble() * 4.0 * intensity).clamp(1.0, 6.0);
      final opacity = (0.5 + rng.nextDouble() * 0.5) * intensity;

      // Gradient from bright cyan core to deep blue edge
      final firePaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withOpacity(opacity),
            const Color(0xFF00E5FF).withOpacity(opacity * 0.8),
            const Color(0xFF1565C0).withOpacity(0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(
          Rect.fromCircle(
              center: Offset(particleX, particleY), radius: radius * 2),
        );
      canvas.drawCircle(Offset(particleX, particleY), radius, firePaint);
    }

    // Glow beneath the board
    final glowPaint = Paint()
      ..color = const Color(0xFF29B6F6).withOpacity(0.3 * intensity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, boardY),
        width: 40 * intensity,
        height: 8,
      ),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(SlopePainter old) =>
      old.slopeOffset != slopeOffset ||
      old.phase != phase ||
      old.snowboarderLane != snowboarderLane ||
      old.selectedPathIndex != selectedPathIndex ||
      old.gateProgress != gateProgress ||
      old.particles.length != particles.length ||
      old.obstacles.length != obstacles.length ||
      old.bonusItems.length != bonusItems.length ||
      old.streak != streak ||
      old.difficulty != difficulty ||
      old.characterEmoji != characterEmoji ||
      old.showSpeedLines != showSpeedLines ||
      old.answerLabels != answerLabels ||
      old.isCorrectAnswer != isCorrectAnswer ||
      old.correctAnswerIndex != correctAnswerIndex;
}

// ─────────────────────────────────────────────
//  QUESTION BANNER  (shown at top during descending + answeringQuestion)
// ─────────────────────────────────────────────
class _QuestionBanner extends StatelessWidget {
  final String questionText;
  final int timeRemaining;
  final int maxTime;
  final int questionNumber;
  final int totalQuestions;

  const _QuestionBanner({
    required this.questionText,
    required this.timeRemaining,
    required this.maxTime,
    required this.questionNumber,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    final timerFraction =
        maxTime > 0 ? (timeRemaining / maxTime).clamp(0.0, 1.0) : 0.0;
    final timerColor = timerFraction > 0.5
        ? _kTeal
        : timerFraction > 0.25
            ? _kOrange
            : Colors.red;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          color: Colors.black.withOpacity(0.65),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Row: question counter + timer bar
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: _kTeal.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: _kTeal.withOpacity(0.6), width: 1),
                        ),
                        child: Text(
                          'Q$questionNumber/$totalQuestions',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: timerFraction,
                            minHeight: 6,
                            backgroundColor: Colors.white24,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(timerColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$timeRemaining s',
                        style: TextStyle(
                          color: timerColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Question text
                  Text(
                    questionText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  GAME HUD
// ─────────────────────────────────────────────
class GameHUD extends StatelessWidget {
  final int score;
  final int currentQuestion;
  final int totalQuestions;
  final int timeRemaining;
  final int maxTime;
  final double progress;

  const GameHUD({
    Key? key,
    required this.score,
    required this.currentQuestion,
    required this.totalQuestions,
    required this.timeRemaining,
    required this.maxTime,
    required this.progress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final timerFraction =
        maxTime > 0 ? (timeRemaining / maxTime).clamp(0.0, 1.0) : 0.0;
    final timerColor = timerFraction > 0.5
        ? _kTeal
        : timerFraction > 0.25
            ? _kOrange
            : Colors.red;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Score
                _HudCard(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⭐',
                          style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        '$score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Question counter
                _HudCard(
                  child: Text(
                    'Q$currentQuestion / $totalQuestions',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Spacer(),
                // Timer
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: timerFraction,
                        strokeWidth: 5,
                        backgroundColor: Colors.white24,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(timerColor),
                      ),
                      Text(
                        '$timeRemaining',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: Colors.white24,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(_kTeal),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudCard extends StatelessWidget {
  final Widget child;
  const _HudCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  PATH CHOICE OVERLAY
// ─────────────────────────────────────────────
class PathChoiceOverlay extends StatefulWidget {
  final List<SnowboardPathModel> paths;
  final int? selectedIndex;
  final Function(int) onPathSelected;

  const PathChoiceOverlay({
    Key? key,
    required this.paths,
    required this.selectedIndex,
    required this.onPathSelected,
  }) : super(key: key);

  @override
  State<PathChoiceOverlay> createState() => _PathChoiceOverlayState();
}

class _PathChoiceOverlayState extends State<PathChoiceOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _slide = Tween<Offset>(
            begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static const List<Color> _colors = [_kPathLeft, _kPathCenter, _kPathRight];
  static const List<String> _icons = ['◀', '▲', '▶'];
  static const List<String> _labels = ['GAUCHE', 'CENTRE', 'DROITE'];

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: ClipRRect(
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Choisissez votre chemin 🛣️',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(
                    widget.paths.length.clamp(0, 3),
                    (i) {
                      final isSelected = widget.selectedIndex == i;
                      final color = _colors[i];
                      return Expanded(
                        child: GestureDetector(
                          onTap: widget.selectedIndex == null
                              ? () => widget.onPathSelected(i)
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin:
                                const EdgeInsets.symmetric(horizontal: 5),
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isSelected
                                    ? [
                                        color,
                                        color.withOpacity(0.7)
                                      ]
                                    : [
                                        color.withOpacity(0.25),
                                        color.withOpacity(0.1)
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : color.withOpacity(0.6),
                                width: isSelected ? 2.5 : 1.5,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withOpacity(0.5),
                                        blurRadius: 12,
                                        spreadRadius: 2,
                                      )
                                    ]
                                  : [],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _icons[i],
                                  style: TextStyle(
                                    fontSize: 24,
                                    color: isSelected
                                        ? Colors.white
                                        : color,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _labels[i],
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (i < widget.paths.length)
                                  Text(
                                    widget.paths[i].label,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.white54,
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  QUESTION OVERLAY
// ─────────────────────────────────────────────
class QuestionOverlay extends StatefulWidget {
  final SnowboardQuestionModel question;
  final SnowboardAnswerModel answer;
  final int timeRemaining;
  final int maxTime;
  final Function(String) onAnswerSelected;
  final bool isLoading;

  const QuestionOverlay({
    Key? key,
    required this.question,
    required this.answer,
    required this.timeRemaining,
    required this.maxTime,
    required this.onAnswerSelected,
    required this.isLoading,
  }) : super(key: key);

  @override
  State<QuestionOverlay> createState() => _QuestionOverlayState();
}

class _QuestionOverlayState extends State<QuestionOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;
  String? _tappedOption;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _slide = Tween<Offset>(
            begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleTap(String option) {
    if (widget.isLoading || _tappedOption != null) return;
    setState(() => _tappedOption = option);
    widget.onAnswerSelected(option);
  }

  @override
  Widget build(BuildContext context) {
    final timerFraction = widget.maxTime > 0
        ? (widget.timeRemaining / widget.maxTime).clamp(0.0, 1.0)
        : 0.0;
    final timerColor = timerFraction > 0.5
        ? _kTeal
        : timerFraction > 0.25
            ? _kOrange
            : Colors.red;

    return SlideTransition(
      position: _slide,
      child: ClipRRect(
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF0D47A1).withOpacity(0.88),
                  const Color(0xFF0D9488).withOpacity(0.88),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                // Timer + question header
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: timerFraction,
                            strokeWidth: 4,
                            backgroundColor: Colors.white24,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(timerColor),
                          ),
                          Text(
                            '${widget.timeRemaining}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.question.text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Options
                _OptionButton(
                  label: 'A',
                  text: widget.answer.optionA,
                  onTap: () => _handleTap('A'),
                  isSelected: _tappedOption == 'A',
                  enabled: !widget.isLoading && _tappedOption == null,
                  color: const Color(0xFF1565C0),
                ),
                const SizedBox(height: 10),
                _OptionButton(
                  label: 'B',
                  text: widget.answer.optionB,
                  onTap: () => _handleTap('B'),
                  isSelected: _tappedOption == 'B',
                  enabled: !widget.isLoading && _tappedOption == null,
                  color: const Color(0xFF00695C),
                ),
                const SizedBox(height: 10),
                _OptionButton(
                  label: 'C',
                  text: widget.answer.optionC,
                  onTap: () => _handleTap('C'),
                  isSelected: _tappedOption == 'C',
                  enabled: !widget.isLoading && _tappedOption == null,
                  color: const Color(0xFF4527A0),
                ),
                if (widget.isLoading) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(
                    backgroundColor: Colors.white24,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  final String label;
  final String text;
  final VoidCallback onTap;
  final bool isSelected;
  final bool enabled;
  final Color color;

  const _OptionButton({
    required this.label,
    required this.text,
    required this.onTap,
    required this.isSelected,
    required this.enabled,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected
              ? color
              : Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white30,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.5),
                    blurRadius: 10,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.25)
                    : color.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: enabled || isSelected
                      ? Colors.white
                      : Colors.white54,
                  fontSize: 13,
                  fontWeight: isSelected
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  FEEDBACK OVERLAY
// ─────────────────────────────────────────────
class FeedbackOverlay extends StatefulWidget {
  final bool isCorrect;
  final int pointsEarned;
  final String explanation;

  const FeedbackOverlay({
    Key? key,
    required this.isCorrect,
    required this.pointsEarned,
    required this.explanation,
  }) : super(key: key);

  @override
  State<FeedbackOverlay> createState() => _FeedbackOverlayState();
}

class _FeedbackOverlayState extends State<FeedbackOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;
  late Animation<Offset> _pointsSlide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _scale = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.0, 0.4, curve: Curves.easeIn)));
    _pointsSlide = Tween<Offset>(
            begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isCorrect
        ? Colors.green.shade700.withOpacity(0.92)
        : Colors.red.shade700.withOpacity(0.92);

    return FadeTransition(
      opacity: _fade,
      child: Container(
        color: bgColor,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scale,
                child: Text(
                  widget.isCorrect ? '✅' : '❌',
                  style: const TextStyle(fontSize: 80),
                ),
              ),
              const SizedBox(height: 16),
              ScaleTransition(
                scale: _scale,
                child: Text(
                  widget.isCorrect ? 'Excellent! 🎉' : 'Pas tout à fait...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (widget.isCorrect) ...[
                const SizedBox(height: 12),
                SlideTransition(
                  position: _pointsSlide,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white54),
                    ),
                    child: Text(
                      '+${widget.pointsEarned} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
              if (!widget.isCorrect && widget.explanation.isNotEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    widget.explanation,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  GAME OVER SCREEN
// ─────────────────────────────────────────────
class GameOverScreen extends StatefulWidget {
  final int score;
  final int totalQuestions;
  final int correctAnswers;
  final int totalPossiblePoints;
  final VoidCallback onReplay;
  final VoidCallback onExit;

  const GameOverScreen({
    Key? key,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.totalPossiblePoints,
    required this.onReplay,
    required this.onExit,
  }) : super(key: key);

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with TickerProviderStateMixin {
  late AnimationController _entryCtrl;
  late AnimationController _countCtrl;
  late AnimationController _snowCtrl;
  late Animation<double> _entryScale;
  late Animation<int> _countAnim;
  late List<SnowParticle> _particles;
  Timer? _snowTimer;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _particles = List.generate(
      60,
      (_) => SnowParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 1.5 + rng.nextDouble() * 3,
        speed: 0.001 + rng.nextDouble() * 0.002,
        opacity: 0.4 + rng.nextDouble() * 0.6,
      ),
    );

    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _entryScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _entryCtrl, curve: Curves.elasticOut));

    _countCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _countAnim =
        IntTween(begin: 0, end: widget.score).animate(_countCtrl);

    _snowCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat();

    _snowTimer =
        Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted) return;
      setState(() {
        for (final p in _particles) {
          p.y += p.speed;
          if (p.y > 1.0) p.y = 0.0;
        }
      });
    });

    _entryCtrl.forward().then((_) => _countCtrl.forward());
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _countCtrl.dispose();
    _snowCtrl.dispose();
    _snowTimer?.cancel();
    super.dispose();
  }

  int _starCount() {
    if (widget.totalQuestions == 0) return 0;
    final pct = widget.correctAnswers / widget.totalQuestions;
    if (pct >= 0.8) return 3;
    if (pct >= 0.5) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final stars = _starCount();
    final accuracy = widget.totalQuestions > 0
        ? ((widget.correctAnswers / widget.totalQuestions) * 100).round()
        : 0;

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_kSkyTop, _kSkyBottom, _kSnowWhite],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
          // Snow particles
          CustomPaint(
            painter: _SnowParticlePainter(particles: _particles),
            child: const SizedBox.expand(),
          ),
          // Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ScaleTransition(
                  scale: _entryScale,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🏁',
                          style: TextStyle(fontSize: 56)),
                      const SizedBox(height: 8),
                      const Text(
                        'Partie terminée!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Stars
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          return AnimatedScale(
                            scale: i < stars ? 1.0 : 0.6,
                            duration: Duration(
                                milliseconds: 400 + i * 150),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6),
                              child: Text(
                                '⭐',
                                style: TextStyle(
                                  fontSize: 40,
                                  color: i < stars
                                      ? Colors.amber
                                      : Colors.white24,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 28),
                      // Score card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter:
                              ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: Colors.white30),
                            ),
                            child: Column(
                              children: [
                                AnimatedBuilder(
                                  animation: _countAnim,
                                  builder: (_, __) => Text(
                                    '${_countAnim.value}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 56,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const Text(
                                  'POINTS',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                    letterSpacing: 3,
                                  ),
                                ),
                                const Divider(
                                    color: Colors.white24, height: 28),
                                _StatRow2(
                                    '✅ Bonnes réponses',
                                    '${widget.correctAnswers} / ${widget.totalQuestions}'),
                                const SizedBox(height: 8),
                                _StatRow2('🎯 Précision', '$accuracy%'),
                                const SizedBox(height: 8),
                                _StatRow2('🏆 Score max',
                                    '${widget.totalPossiblePoints} pts'),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Buttons
                      Row(
                        children: [
                          Expanded(
                            child: _GameButton(
                              label: 'Quitter',
                              icon: '🚪',
                              color: Colors.white24,
                              onTap: widget.onExit,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _GameButton(
                              label: 'Rejouer',
                              icon: '🔄',
                              color: _kOrange,
                              onTap: widget.onReplay,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow2 extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow2(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 14)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _GameButton extends StatelessWidget {
  final String label;
  final String icon;
  final Color color;
  final VoidCallback onTap;

  const _GameButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnowParticlePainter extends CustomPainter {
  final List<SnowParticle> particles;
  const _SnowParticlePainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      paint.color = Colors.white.withOpacity(p.opacity);
      canvas.drawCircle(
          Offset(p.x * size.width, p.y * size.height), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowParticlePainter old) => true;
}

// ─────────────────────────────────────────────
//  MAIN GAME SCREEN
// ─────────────────────────────────────────────
class SnowboardGameScreen extends StatefulWidget {
  final int quizId;
  final SnowboardQuizDetailModel quizDetails;
  final SnowboardGameSessionModel session;
  final SnowboardGameService service;

  const SnowboardGameScreen({
    Key? key,
    required this.quizId,
    required this.quizDetails,
    required this.session,
    required this.service,
  }) : super(key: key);

  @override
  State<SnowboardGameScreen> createState() => _SnowboardGameScreenState();
}

class _SnowboardGameScreenState extends State<SnowboardGameScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────
  int _snowboarderLane = 1; // 0=left 1=center 2=right
  double _slopeOffset = 0.0;
  /// Random threshold at which the answer gates appear (0.5–0.9).
  /// Re-randomised at the start of each descent so questions arrive at
  /// unpredictable moments.
  double _gateThreshold = 0.7;
  GamePhase _phase = GamePhase.descending;
  int _currentQuestionIndex = 0;
  int _currentScore = 0;
  int _correctAnswers = 0;
  int _timeRemaining = 30;
  int _maxTimeRemaining = 30;
  int _timeTaken = 0;
  int? _selectedPathIndex;
  bool? _isCorrectAnswer;
  String? _feedbackExplanation;
  bool _isSubmitting = false;

  /// Emoji of the currently selected character (loaded from SharedPreferences).
  String _characterEmoji = '🏂';

  // ── Gyroscope ─────────────────────────────
  GyroscopeService? _gyroscopeService;
  StreamSubscription<int>? _laneSubscription;
  StreamSubscription<void>? _shakeSubscription;
  double _sensitivity = 15.0;
  late SnowboardGameState _gameState;

  // ── Audio ──────────────────────────────────
  late SnowboardAudioService _audioService;
  bool _isMuted = false;

  // ── Score engine & obstacle/bonus logic ───
  late ScoreEngine _scoreEngine;
  Timer? _icePatchTimer;
  Timer? _jumpTimer;
  DateTime? _lastTickTime;
  bool _icePatchSkipNext = false;

  // ── New badges earned this session ────────
  List<GamificationBadge> _newBadges = [];

  // Snow particles
  late List<SnowParticle> _snowParticles;

  // ── Animation Controllers ──────────────────
  late AnimationController _slopeAnimCtrl;
  late AnimationController _gateAnimCtrl;
  late Animation<double> _gateAnim;

  // ── Camera tilt animation (Req 2.5) ───────
  late AnimationController _tiltCtrl;
  late Animation<double> _tiltAnim;
  double _tiltTarget = 0.0;

  // ── Timers ────────────────────────────────
  Timer? _gameLoopTimer;
  Timer? _countdownTimer;
  Timer? _snowTimer;
  Timer? _feedbackTimer;
  Timer? _questionTimer;

  // ── Helpers ───────────────────────────────
  SnowboardQuestionModel? get _currentQuestion {
    if (_currentQuestionIndex < widget.quizDetails.questions.length) {
      return widget.quizDetails.questions[_currentQuestionIndex];
    }
    return null;
  }

  int get _maxTime => widget.quizDetails.timeLimitPerQuestion;
  int get _totalQuestions => widget.quizDetails.questions.length;

  @override
  void initState() {
    super.initState();

    _currentScore = widget.session.score;

    // Init local game state with difficulty from quiz
    final difficulty = _difficultyFromString(widget.quizDetails.difficulty);
    _gameState = SnowboardGameState(
      currentLane: _snowboarderLane,
      difficulty: difficulty,
      scrollSpeed: SnowboardGameState.baseScrollSpeed(difficulty),
    );
    _scoreEngine = ScoreEngine(_gameState);

    // Init audio service (req 8.1–8.7)
    _audioService = SnowboardAudioService();

    // Init snow particles
    final rng = Random();
    _snowParticles = List.generate(
      80,
      (_) => SnowParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 1.0 + rng.nextDouble() * 2.5,
        speed: 0.0008 + rng.nextDouble() * 0.0015,
        opacity: 0.3 + rng.nextDouble() * 0.7,
      ),
    );

    // Slope scroll animation
    _slopeAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    );

    // Gate slide-in animation
    _gateAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _gateAnim = CurvedAnimation(
        parent: _gateAnimCtrl, curve: Curves.easeOutCubic);

    // Camera tilt animation (Req 2.5) — ±8° over 200 ms
    _tiltCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _tiltAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _tiltCtrl, curve: Curves.easeOut),
    );

    // Snow particle animation
    _snowTimer =
        Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) return;
      setState(() {
        for (final p in _snowParticles) {
          p.y += p.speed;
          if (p.y > 1.0) p.y = 0.0;
        }
      });
    });

    // Load sensitivity from SharedPreferences, then init gyroscope
    _initGyroscope();

    // Load selected character emoji from SharedPreferences (Req 11.1)
    _loadSelectedCharacterEmoji();

    _startDescending();
  }

  /// Loads persisted sensitivity, instantiates [GyroscopeService], and
  /// subscribes to lane and shake streams (Requirements 1.1–1.7).
  Future<void> _initGyroscope() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble('snowboard_gyro_sensitivity');
    if (saved != null) {
      _sensitivity = saved.clamp(10.0, 30.0);
    }

    final service = GyroscopeService(sensitivity: _sensitivity);

    // Subscribe to lane stream (req 1.1, 1.2, 1.3)
    _laneSubscription = service.laneStream.listen((delta) {
      if (!mounted) return;
      setState(() {
        // Ice patch: 50% steering penalty — skip every other lane change
        if (_gameState.isIcePatch && delta != 0) {
          _icePatchSkipNext = !_icePatchSkipNext;
          if (_icePatchSkipNext) return;
        }
        final prevLane = _gameState.currentLane;
        _gameState.currentLane =
            (_gameState.currentLane + delta).clamp(0, 2);
        _snowboarderLane = _gameState.currentLane;

        // Camera tilt on lane change (Req 2.5): ±8° over 200 ms
        if (_gameState.currentLane != prevLane) {
          _tiltTarget = delta < 0 ? -8.0 : 8.0;
          _tiltCtrl.forward(from: 0.0).then((_) {
            if (mounted) {
              setState(() => _tiltTarget = 0.0);
            }
          });
        }
      });
    });

    // Subscribe to shake stream (req 1.4) — activates held bonus if any
    _shakeSubscription = service.shakeStream.listen((_) {
      if (!mounted) return;
      _activateHeldBonus();
    });

    if (!mounted) {
      service.dispose();
      return;
    }

    setState(() {
      _gyroscopeService = service;
    });
  }

  /// Activates the currently held bonus in [_gameState] if one is present.
  void _activateHeldBonus() {
    final bonus = _gameState.activeBonus;
    if (bonus == null) return;
    // Bonus is already active — nothing extra to do; the shake just
    // re-confirms the activation. Future tasks may extend this.
    setState(() {
      // Re-set remaining duration to full to "re-trigger" the effect.
      _gameState.activeBonus = ActiveBonus(
        type: bonus.type,
        remainingDuration: ScoreEngine.kBonusDuration,
      );
    });
  }

  /// Saves the sensitivity value to SharedPreferences (req 1.7).
  Future<void> _saveSensitivity(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('snowboard_gyro_sensitivity', value);
  }

  /// Loads the selected character id from SharedPreferences and resolves its
  /// emoji via the characters API (Req 11.1).
  Future<void> _loadSelectedCharacterEmoji() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final selectedId = prefs.getInt(kSelectedCharacterIdKey);
      if (selectedId == null) return;

      final response = await ApiService.instance
          .getRequest('/quizzes/snowboard-characters/');
      final raw = response['results'] ?? response;
      if (raw is! List) return;

      final characters = raw
          .whereType<Map<String, dynamic>>()
          .map(SnowboardCharacterModel.fromJson)
          .toList();

      final match = characters.cast<SnowboardCharacterModel?>().firstWhere(
            (c) => c?.id == selectedId,
            orElse: () => null,
          );

      if (match != null && mounted) {
        setState(() => _characterEmoji = match.emoji);
      }
    } catch (_) {
      // Silently fall back to default emoji
    }
  }

  @override
  void dispose() {
    _slopeAnimCtrl.dispose();
    _gateAnimCtrl.dispose();
    _tiltCtrl.dispose();
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();
    _questionTimer?.cancel();
    _snowTimer?.cancel();
    _feedbackTimer?.cancel();
    _icePatchTimer?.cancel();
    _jumpTimer?.cancel();
    _laneSubscription?.cancel();
    _shakeSubscription?.cancel();
    _gyroscopeService?.dispose();
    _audioService.dispose();
    super.dispose();
  }

  // ── Phase transitions ──────────────────────

  void _startDescending() {
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();
    _questionTimer?.cancel();

    setState(() {
      _phase = GamePhase.descending;
      _selectedPathIndex = null;
      _isCorrectAnswer = null;
      _slopeOffset = 0.0;
      // Pick a random gate threshold between 0.5 and 0.9 so questions
      // appear at unpredictable moments during each descent.
      _gateThreshold = 0.5 + Random().nextDouble() * 0.4;
      _snowboarderLane = 1;
      _gameState.currentLane = 1;
      _tiltTarget = 0.0;
    });

    // Play background music during descending phase (req 8.1)
    _audioService.playBackground();

    _gateAnimCtrl.reset();
    _lastTickTime = DateTime.now();

    // Generate initial obstacles and bonuses
    _generateObstaclesAndBonuses();

    _gameLoopTimer =
        Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = _lastTickTime == null
          ? 0.016
          : now.difference(_lastTickTime!).inMicroseconds / 1e6;
      _lastTickTime = now;

      if (_phase != GamePhase.descending) {
        timer.cancel();
        return;
      }

      _tick(dt.clamp(0.001, 0.1));
    });
  }

  // ── Game loop tick ─────────────────────────

  void _tick(double dt) {
    if (!mounted) return;
    bool shouldAdvance = false;

    setState(() {
      // 1. Scroll slope offset
      _slopeOffset += 0.004;

      // 2. Tick bonus duration
      _scoreEngine.tickBonusDuration(dt);

      // 3. Scroll obstacles downward
      _scrollObstacles(dt);

      // 4. Scroll bonus items downward
      _scrollBonusItems(dt);

      // 5. Detect and handle obstacle collisions
      _detectObstacleCollisions();

      // 6. Detect and handle bonus collections
      _detectBonusCollections();

      // 7. Regenerate if needed
      _maybeRegenerateObstaclesAndBonuses();

      // 8. Advance to choosing path when slope offset reaches the random threshold
      if (_slopeOffset >= _gateThreshold) {
        shouldAdvance = true;
      }
    });

    // Play ambient sound while snowboarder is in motion (req 8.2)
    _audioService.playAmbient();

    // Play wind sound when speed exceeds medium threshold (350 px/s) (req 8.3)
    final mediumThreshold = SnowboardGameState.baseScrollSpeed(DifficultyLevel.medium);
    if (_gameState.scrollSpeed > mediumThreshold) {
      final speedFactor = _gameState.scrollSpeed / mediumThreshold;
      _audioService.playWind(speedFactor);
    } else {
      _audioService.stopWind();
    }

    if (shouldAdvance) {
      _gameLoopTimer?.cancel();
      _showAnswerGates();
    }
  }

  // ── Obstacle scrolling ─────────────────────

  void _scrollObstacles(double dt) {
    const double screenHeightRef = 800.0;
    final double scrollDelta = (_gameState.scrollSpeed / screenHeightRef) * dt;

    _gameState.obstacles = _gameState.obstacles.map((o) {
      double newY = o.yPosition + scrollDelta;
      int newLane = o.lane;

      // Lateral drift for moving obstacles at hard/extreme
      if (o.speed != 0 &&
          SnowboardGameState.hasMovingObstacles(_gameState.difficulty)) {
        // Use yPosition as a proxy for time: change lane every ~0.3 units of travel
        final lanePhase = (newY / 0.3).floor();
        final direction = (lanePhase % 2 == 0) ? 1 : -1;
        newLane = (o.lane + (o.speed > 0 ? direction : -direction)).clamp(0, 2);
      }

      return o.copyWith(yPosition: newY, lane: newLane);
    }).toList();

    // Remove obstacles that have scrolled past the bottom
    _gameState.obstacles.removeWhere((o) => o.yPosition > 1.2);
  }

  // ── Bonus item scrolling ───────────────────

  void _scrollBonusItems(double dt) {
    const double screenHeightRef = 800.0;
    final double scrollDelta = (_gameState.scrollSpeed / screenHeightRef) * dt;

    _gameState.bonusItems = _gameState.bonusItems.map((b) {
      return b.copyWith(yPosition: b.yPosition + scrollDelta);
    }).toList();

    _gameState.bonusItems.removeWhere((b) => b.yPosition > 1.2);
  }

  // ── Obstacle collision detection ───────────

  void _detectObstacleCollisions() {
    if (_gameState.isJumping) return; // ramp immunity

    final List<ObstacleModel> toRemove = [];

    for (final obstacle in _gameState.obstacles) {
      if (obstacle.yPosition > 0.85 &&
          obstacle.lane == _gameState.currentLane) {
        toRemove.add(obstacle);
        _handleObstacleHit(obstacle);
      }
    }

    _gameState.obstacles.removeWhere((o) => toRemove.contains(o));
  }

  void _handleObstacleHit(ObstacleModel obstacle) {
    // Shield absorbs the hit
    if (_gameState.hasShield) {
      _gameState.hasShield = false;
      _gameState.activeBonus = null;
      return;
    }

    // Apply score penalty and speed reduction
    _scoreEngine.applyObstacleHit();

    // Play wrong/fall sound on obstacle hit (req 8.5)
    _audioService.playWrong();

    // Special effects per obstacle type
    switch (obstacle.type) {
      case ObstacleType.icePatch:
        _applyIcePatchEffect();
        break;
      case ObstacleType.ramp:
        _applyRampEffect();
        break;
      default:
        // Standard fall: speed reduction already applied by applyObstacleHit()
        break;
    }
  }

  void _applyIcePatchEffect() {
    _gameState.isIcePatch = true;
    _icePatchTimer?.cancel();
    _icePatchTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _gameState.isIcePatch = false);
      }
    });
  }

  void _applyRampEffect() {
    _gameState.isJumping = true;
    _jumpTimer?.cancel();
    _jumpTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() => _gameState.isJumping = false);
      }
    });
  }

  // ── Bonus collection detection ─────────────

  void _detectBonusCollections() {
    final List<BonusItemModel> toCollect = [];

    for (final item in _gameState.bonusItems) {
      bool shouldCollect = false;

      if (item.yPosition > 0.85) {
        if (item.lane == _gameState.currentLane) {
          shouldCollect = true;
        } else if (_gameState.hasMagnet &&
            (item.lane - _gameState.currentLane).abs() <= 1) {
          // Magnet: auto-collect within ±1 lane
          shouldCollect = true;
        }
      }

      if (shouldCollect) {
        toCollect.add(item);
      }
    }

    for (final item in toCollect) {
      _collectBonus(item);
    }

    _gameState.bonusItems.removeWhere((b) => toCollect.contains(b));
  }

  void _collectBonus(BonusItemModel item) {
    _scoreEngine.applyBonusCollect(item.type);
    // Play collect sound (req 8.x)
    _audioService.playCollect();
    _showBonusCollectedFeedback(item.type);
  }

  void _showBonusCollectedFeedback(BonusType type) {
    final String emoji;
    final String label;
    switch (type) {
      case BonusType.turbo:
        emoji = '⚡';
        label = 'Turbo activé!';
        break;
      case BonusType.shield:
        emoji = '🛡️';
        label = 'Bouclier activé!';
        break;
      case BonusType.magnet:
        emoji = '🧲';
        label = 'Aimant activé!';
        break;
      case BonusType.timeSlow:
        emoji = '⏳';
        label = 'Temps ralenti!';
        break;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(label,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          backgroundColor: const Color(0xFF0288D1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ── Obstacle/bonus generation ──────────────

  void _generateObstaclesAndBonuses() {
    final rng = Random();
    final maxObs = SnowboardGameState.maxObstacles(_gameState.difficulty);
    final hasMoving =
        SnowboardGameState.hasMovingObstacles(_gameState.difficulty);

    final newObstacles = <ObstacleModel>[];
    final usedLanes = <int>{};
    final availableTypes =
        _obstacleTypesForDifficulty(_gameState.difficulty);

    for (int i = 0; i < maxObs; i++) {
      int lane;
      int attempts = 0;
      do {
        lane = rng.nextInt(3);
        attempts++;
      } while (usedLanes.contains(lane) && attempts < 10);
      usedLanes.add(lane);

      final type = availableTypes[rng.nextInt(availableTypes.length)];
      final yPos = 0.05 + (i / maxObs) * 0.55; // spread from 0.05 to 0.60
      final speed = hasMoving ? (rng.nextBool() ? 0.5 : -0.5) : 0.0;

      newObstacles.add(ObstacleModel(
        lane: lane,
        yPosition: yPos,
        type: type,
        speed: speed,
      ));
    }

    // Generate 0–1 bonus items (less frequent than obstacles)
    final bonusCount = rng.nextInt(2); // 0 or 1
    final newBonusItems = <BonusItemModel>[];

    for (int i = 0; i < bonusCount; i++) {
      final lane = rng.nextInt(3);
      final yPos = 0.1 + rng.nextDouble() * 0.4;
      final type = BonusType.values[rng.nextInt(BonusType.values.length)];
      newBonusItems.add(BonusItemModel(lane: lane, yPosition: yPos, type: type));
    }

    _gameState.obstacles = newObstacles;
    _gameState.bonusItems = newBonusItems;
  }

  List<ObstacleType> _obstacleTypesForDifficulty(DifficultyLevel level) {
    switch (level) {
      case DifficultyLevel.easy:
        return [ObstacleType.tree, ObstacleType.rock];
      case DifficultyLevel.medium:
        return [
          ObstacleType.tree,
          ObstacleType.rock,
          ObstacleType.snowball,
          ObstacleType.icePatch,
        ];
      case DifficultyLevel.hard:
        return [
          ObstacleType.tree,
          ObstacleType.rock,
          ObstacleType.snowball,
          ObstacleType.penguin,
          ObstacleType.barrier,
          ObstacleType.icePatch,
        ];
      case DifficultyLevel.extreme:
        return ObstacleType.values;
    }
  }

  void _maybeRegenerateObstaclesAndBonuses() {
    // Regenerate if no obstacles remain and we haven't reached the end yet
    if (_gameState.obstacles.isEmpty && _slopeOffset < 0.75) {
      _generateObstaclesAndBonuses();
    }
  }

  // ── Difficulty helper ──────────────────────

  DifficultyLevel _difficultyFromString(String? difficulty) {
    switch (difficulty?.toLowerCase()) {
      case 'medium':
        return DifficultyLevel.medium;
      case 'hard':
        return DifficultyLevel.hard;
      case 'extreme':
        return DifficultyLevel.extreme;
      default:
        return DifficultyLevel.easy;
    }
  }

  void _showAnswerGates() {
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();
    final timeLimitSecs = _maxTime > 0 ? _maxTime : 30;

    setState(() {
      _phase = GamePhase.answeringQuestion;
      _timeRemaining = timeLimitSecs;
      _maxTimeRemaining = timeLimitSecs;
      _timeTaken = 0;
    });

    // Continue background music
    _audioService.playBackground();
    _audioService.stopAmbient();
    _audioService.stopWind();

    _gateAnimCtrl.forward();

    // Countdown timer
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _timeTaken++;
        _timeRemaining--;
        if (_timeRemaining <= 0) {
          timer.cancel();
          _onTimerExpired();
        }
      });
    });
  }

  void _onPathSelected(int index) {
    if (_phase != GamePhase.answeringQuestion) return;
    if (_selectedPathIndex != null) return;
    if (_currentQuestion == null) return;

    final answer = _getAnswerForCurrentQuestion();
    if (answer == null) {
      debugPrint('🔴 [DEBUG] _onPathSelected: answer is NULL for question ${_currentQuestion?.id}');
      return;
    }

    // index 0 = A, 1 = B, 2 = C
    final options = ['A', 'B', 'C'];
    if (index >= options.length) return;
    final selectedOption = options[index];

    debugPrint('🟡 [DEBUG] _onPathSelected: index=$index → selectedOption=$selectedOption');
    debugPrint('🟡 [DEBUG] answer.correctOption=${answer.correctOption}');
    debugPrint('🟡 [DEBUG] optionA="${answer.optionA}" optionB="${answer.optionB}" optionC="${answer.optionC}"');

    setState(() => _selectedPathIndex = index);

    // Directly call answer logic
    _onAnswerSelected(selectedOption);
  }

  /// Returns the [SnowboardAnswerModel] for the current question by finding
  /// the path that has an answer attached.
  SnowboardAnswerModel? _getAnswerForCurrentQuestion() {
    final question = _currentQuestion;
    if (question == null) return null;
    for (final path in question.paths) {
      if (path.answer != null) return path.answer;
    }
    return null;
  }

  /// Called when the question countdown reaches 0 (Req 3.8).
  void _onTimerExpired() {
    if (_isSubmitting || _phase != GamePhase.answeringQuestion) return;
    _questionTimer?.cancel();
    _scoreEngine.applyWrongAnswer();
    _audioService.playWrong();
    setState(() {
      _isCorrectAnswer = false;
      _feedbackExplanation = '';
      _phase = GamePhase.feedback;
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      _advanceToNextQuestion(false, '');
    });
  }

  Future<void> _onAnswerSelected(String option) async {
    if (_isSubmitting || _phase != GamePhase.answeringQuestion) return;
    if (_currentQuestion == null) return;

    _questionTimer?.cancel();
    _countdownTimer?.cancel();
    setState(() => _isSubmitting = true);

    final question = _currentQuestion!;
    final answer = _getAnswerForCurrentQuestion();
    if (answer == null) {
      setState(() => _isSubmitting = false);
      _advanceToNextQuestion(false, '');
      return;
    }

    final isCorrect = option == answer.correctOption;

    // Always submit using the CORRECT path's id.
    // In the new flow the gates represent answer options (A/B/C), not paths.
    // The backend checks path_type first — if we send a 'wrong' path id it
    // returns is_correct=false regardless of selected_option.
    // So we always send the correct path id and let selected_option determine
    // whether the answer is right.
    final paths = question.paths;
    final correctPath = paths.firstWhere(
      (p) => p.pathType == 'correct',
      orElse: () => paths.first,
    );
    final pathId = correctPath.id;

    debugPrint('🔵 [DEBUG] _onAnswerSelected:');
    debugPrint('  selectedOption  = "$option"');
    debugPrint('  correctOption   = "${answer.correctOption}"');
    debugPrint('  isCorrect       = $isCorrect');
    debugPrint('  pathId (correct path) = $pathId');
    debugPrint('  paths: ${paths.map((p) => 'id=${p.id} pos=${p.position} type=${p.pathType}').join(', ')}');
    debugPrint('  optionA="${answer.optionA}"');
    debugPrint('  optionB="${answer.optionB}"');
    debugPrint('  optionC="${answer.optionC}"');

    try {
      final result = await widget.service.submitAnswer(
        sessionId: widget.session.id,
        questionId: question.id,
        pathId: pathId,
        selectedOption: option,
        timeTaken: _timeTaken,
      );
      debugPrint('🟢 [DEBUG] backend response: $result');
    } catch (e) {
      debugPrint('🔴 [DEBUG] submitAnswer error: $e');
      // Continue even if network fails
    }

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _isCorrectAnswer = isCorrect;
      _feedbackExplanation = answer.explanation;
      if (isCorrect) {
        _correctAnswers++;
        _scoreEngine.applyCorrectAnswer();
        _currentScore = _gameState.score;
      } else {
        _scoreEngine.applyWrongAnswer();
        _currentScore = _gameState.score;
      }
      _phase = GamePhase.feedback;
    });

    // Play correct/wrong sound within 100ms of selection (req 8.4, 8.5)
    if (isCorrect) {
      _audioService.playCorrect();
      // Play streak activation sound when streak reaches 2 or more (req 8.6)
      if (_gameState.streak >= 2) {
        _audioService.playStreak();
      }
    } else {
      _audioService.playWrong();
    }

    _feedbackTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      _advanceToNextQuestion(isCorrect, answer.explanation);
    });
  }

  void _advanceToNextQuestion(bool wasCorrect, String explanation) {
    setState(() {
      _currentQuestionIndex++;
    });

    if (_currentQuestionIndex >= _totalQuestions) {
      setState(() => _phase = GamePhase.gameOver);
    } else {
      _startDescending();
    }
  }

  /// Resets all game state and starts a new session (Req 9.1).
  Future<void> _onPlayAgain() async {
    try {
      await widget.service.startGameSession(widget.quizId);
      if (!mounted) return;
      setState(() {
        // Reset score engine with fresh game state
        final difficulty = _difficultyFromString(widget.quizDetails.difficulty);
        _gameState = SnowboardGameState(
          currentLane: 1,
          difficulty: difficulty,
          scrollSpeed: SnowboardGameState.baseScrollSpeed(difficulty),
        );
        _scoreEngine = ScoreEngine(_gameState);

        // Reset counters
        _currentScore = 0;
        _correctAnswers = 0;
        _currentQuestionIndex = 0;
        _newBadges = [];
        _timeRemaining = _maxTime > 0 ? _maxTime : 30;
        _maxTimeRemaining = _maxTime > 0 ? _maxTime : 30;
        _timeTaken = 0;
        _selectedPathIndex = null;
        _isCorrectAnswer = null;
        _feedbackExplanation = null;
        _isSubmitting = false;
        _tiltTarget = 0.0;
      });
      // Ignore newSession — session id is already stored in widget.session
      // but we need to restart the game loop
      _startDescending();
    } catch (_) {
      // If session creation fails, just restart locally
      if (!mounted) return;
      setState(() {
        final difficulty = _difficultyFromString(widget.quizDetails.difficulty);
        _gameState = SnowboardGameState(
          currentLane: 1,
          difficulty: difficulty,
          scrollSpeed: SnowboardGameState.baseScrollSpeed(difficulty),
        );
        _scoreEngine = ScoreEngine(_gameState);
        _currentScore = 0;
        _correctAnswers = 0;
        _currentQuestionIndex = 0;
        _newBadges = [];
        _timeRemaining = _maxTime > 0 ? _maxTime : 30;
        _maxTimeRemaining = _maxTime > 0 ? _maxTime : 30;
        _timeTaken = 0;
        _selectedPathIndex = null;
        _isCorrectAnswer = null;
        _feedbackExplanation = null;
        _isSubmitting = false;
        _tiltTarget = 0.0;
      });
      _startDescending();
    }
  }

  // ── Build ──────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_phase == GamePhase.gameOver) {
      return game_over_widget.GameOverScreen(
        finalScore: _currentScore,
        correctAnswers: _correctAnswers,
        totalQuestions: _totalQuestions,
        peakStreak: _gameState.peakStreak,
        quizId: widget.quizId,
        newBadges: _newBadges,
        onPlayAgain: _onPlayAgain,
        onBackToMenu: () => Navigator.pop(context),
      );
    }

    final question = _currentQuestion;

    // Compute current camera tilt angle in radians (Req 2.5)
    // (used inside AnimatedBuilder below)

    return Scaffold(
      body: GestureDetector(
        onHorizontalDragEnd: (details) {
          if (_phase != GamePhase.answeringQuestion) return;
          if (details.primaryVelocity == null) return;
          if (details.primaryVelocity! < -200) {
            // Swipe left → gate A (index 0)
            _onPathSelected(0);
          } else if (details.primaryVelocity! > 200) {
            // Swipe right → gate C (index 2)
            _onPathSelected(2);
          }
        },
        onTapUp: (details) {
          // Tap: determine which gate was tapped based on horizontal position
          if (_phase != GamePhase.answeringQuestion) return;
          final screenWidth = MediaQuery.of(context).size.width;
          final dx = details.localPosition.dx;
          // Screen divided into 3 equal zones: left=A, center=B, right=C
          if (dx < screenWidth / 3) {
            _onPathSelected(0); // A
          } else if (dx < screenWidth * 2 / 3) {
            _onPathSelected(1); // B
          } else {
            _onPathSelected(2); // C
          }
        },
        child: Stack(
          children: [
            // ── 1. Slope (full screen) with camera tilt ──
            AnimatedBuilder(
              animation: Listenable.merge([_gateAnim, _tiltAnim]),
              builder: (_, __) {
                final angle = _tiltTarget * _tiltAnim.value * pi / 180.0;
                // Build answer labels from current question
                List<String>? answerLabels;
                if (question != null) {
                  final answer = _getAnswerForCurrentQuestion();
                  if (answer != null) {
                    answerLabels = [
                      answer.optionA,
                      answer.optionB,
                      answer.optionC,
                    ];
                  }
                }
                return Transform.rotate(
                  angle: angle,
                  child: CustomPaint(
                    painter: SlopePainter(
                      slopeOffset: _slopeOffset,
                      phase: _phase,
                      snowboarderLane: _snowboarderLane,
                      particles: _snowParticles,
                      selectedPathIndex: _selectedPathIndex,
                      paths: question?.paths,
                      gateProgress: _gateAnim.value,
                      obstacles: _gameState.obstacles,
                      bonusItems: _gameState.bonusItems,
                      streak: _gameState.streak,
                      difficulty: _gameState.difficulty,
                      characterEmoji: _characterEmoji,
                      showSpeedLines: _gameState.scrollSpeed > 350,
                      answerLabels: answerLabels,
                      isCorrectAnswer: _isCorrectAnswer,
                      correctAnswerIndex: () {
                        // Compute which gate index (0=A,1=B,2=C) holds the correct answer
                        if (question == null) return null;
                        final ans = _getAnswerForCurrentQuestion();
                        if (ans == null) return null;
                        const map = {'A': 0, 'B': 1, 'C': 2};
                        return map[ans.correctOption];
                      }(),
                    ),
                    child: const SizedBox.expand(),
                  ),
                );
              },
            ),

            // ── 2. Question banner (top, visible during descending + answeringQuestion) ──
            if (_phase != GamePhase.gameOver && question != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _QuestionBanner(
                  questionText: question.text,
                  timeRemaining: _timeRemaining,
                  maxTime: _maxTimeRemaining > 0 ? _maxTimeRemaining : 30,
                  questionNumber: _currentQuestionIndex + 1,
                  totalQuestions: _totalQuestions,
                ),
              ),

            // ── 3. HUD Overlay (always visible during gameplay) ──
            HudOverlay(
              gameState: _gameState,
              phase: _phase,
              timeRemaining: _timeRemaining,
              maxTime: _maxTimeRemaining > 0 ? _maxTimeRemaining : 30,
            ),

            // ── 4. Feedback overlay ─────────────
            if (_phase == GamePhase.feedback && _isCorrectAnswer != null)
              Positioned.fill(
                child: FeedbackOverlay(
                  isCorrect: _isCorrectAnswer!,
                  pointsEarned: widget.quizDetails.pointsPerCorrectAnswer,
                  explanation: _feedbackExplanation ?? '',
                ),
              ),

            // ── 5. Submitting spinner ───────────
            if (_isSubmitting)
              Positioned.fill(
                child: Container(
                  color: Colors.black26,
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
              ),

            // ── 6. Descending hint label ─────────
            if (_phase == GamePhase.descending)
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('🏂', style: TextStyle(fontSize: 20)),
                            SizedBox(width: 8),
                            Text(
                              'En descente...',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // ── 7. Fallback tap buttons (req 1.6) ──
            // Shown when gyroscope is unavailable during answeringQuestion
            if (_gyroscopeService != null &&
                !_gyroscopeService!.isAvailable &&
                (_phase == GamePhase.descending ||
                    _phase == GamePhase.answeringQuestion))
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: _FallbackLaneButtons(
                  onLeft: () {
                    if (_phase == GamePhase.answeringQuestion) {
                      _onPathSelected(0);
                      return;
                    }
                    final prevLane = _gameState.currentLane;
                    setState(() {
                      _gameState.currentLane =
                          (_gameState.currentLane - 1).clamp(0, 2);
                      _snowboarderLane = _gameState.currentLane;
                    });
                    if (_gameState.currentLane != prevLane) {
                      _tiltTarget = -8.0;
                      _tiltCtrl.forward(from: 0.0).then((_) {
                        if (mounted) setState(() => _tiltTarget = 0.0);
                      });
                    }
                  },
                  onRight: () {
                    if (_phase == GamePhase.answeringQuestion) {
                      _onPathSelected(2);
                      return;
                    }
                    final prevLane = _gameState.currentLane;
                    setState(() {
                      _gameState.currentLane =
                          (_gameState.currentLane + 1).clamp(0, 2);
                      _snowboarderLane = _gameState.currentLane;
                    });
                    if (_gameState.currentLane != prevLane) {
                      _tiltTarget = 8.0;
                      _tiltCtrl.forward(from: 0.0).then((_) {
                        if (mounted) setState(() => _tiltTarget = 0.0);
                      });
                    }
                  },
                ),
              ),

            // ── 8. Settings button ──────────────
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: IconButton(
                    icon: const Icon(Icons.settings,
                        color: Colors.white70, size: 22),
                    onPressed: () => _showSettingsOverlay(context),
                    tooltip: 'Paramètres',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows the settings overlay with the sensitivity slider (req 1.7).
  void _showSettingsOverlay(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SettingsOverlay(
        sensitivity: _sensitivity,
        isMuted: _isMuted,
        onSensitivityChanged: (value) {
          setState(() {
            _sensitivity = value;
            _gyroscopeService?.sensitivity = value;
          });
          _saveSensitivity(value);
        },
        onMuteToggled: (muted) {
          setState(() => _isMuted = muted);
          _audioService.setMuted(muted);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  FALLBACK LANE BUTTONS  (req 1.6)
//  Shown when the gyroscope sensor is unavailable.
// ─────────────────────────────────────────────
class _FallbackLaneButtons extends StatelessWidget {
  final VoidCallback onLeft;
  final VoidCallback onRight;

  const _FallbackLaneButtons({
    required this.onLeft,
    required this.onRight,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _LaneButton(
            icon: Icons.arrow_back_ios_new_rounded,
            label: 'Gauche',
            onTap: onLeft,
          ),
          _LaneButton(
            icon: Icons.arrow_forward_ios_rounded,
            label: 'Droite',
            onTap: onRight,
          ),
        ],
      ),
    );
  }
}

class _LaneButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _LaneButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white30),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 28),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SETTINGS OVERLAY  (req 1.7, 8.7)
//  Sensitivity slider (10–30°) persisted via SharedPreferences.
//  Mute toggle silences all audio without pausing the game.
// ─────────────────────────────────────────────
class _SettingsOverlay extends StatefulWidget {
  final double sensitivity;
  final bool isMuted;
  final ValueChanged<double> onSensitivityChanged;
  final ValueChanged<bool> onMuteToggled;

  const _SettingsOverlay({
    required this.sensitivity,
    required this.isMuted,
    required this.onSensitivityChanged,
    required this.onMuteToggled,
  });

  @override
  State<_SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<_SettingsOverlay> {
  late double _localSensitivity;
  late bool _localMuted;

  @override
  void initState() {
    super.initState();
    _localSensitivity = widget.sensitivity;
    _localMuted = widget.isMuted;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.7),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '⚙️ Paramètres',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              // Sensitivity slider
              Row(
                children: [
                  const Text(
                    '📐',
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Sensibilité gyroscope',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kTeal.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _kTeal.withOpacity(0.6)),
                    ),
                    child: Text(
                      '${_localSensitivity.round()}°',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text(
                    '10°',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  Expanded(
                    child: Slider(
                      value: _localSensitivity,
                      min: 10.0,
                      max: 30.0,
                      divisions: 20,
                      activeColor: _kTeal,
                      inactiveColor: Colors.white24,
                      onChanged: (value) {
                        setState(() => _localSensitivity = value);
                        widget.onSensitivityChanged(value);
                      },
                    ),
                  ),
                  const Text(
                    '30°',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Inclinez davantage pour une réponse moins sensible, '
                'moins pour une réponse plus réactive.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              // Mute toggle (req 8.7)
              Row(
                children: [
                  const Text(
                    '🔊',
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Son',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() => _localMuted = !_localMuted);
                      widget.onMuteToggled(_localMuted);
                    },
                    icon: Icon(
                      _localMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: _localMuted
                          ? Colors.white38
                          : Colors.white,
                      size: 28,
                    ),
                    tooltip: _localMuted ? 'Activer le son' : 'Couper le son',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
