// ignore_for_file: deprecated_member_use
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reviseai_live/services/gamification_service.dart';
import 'package:reviseai_live/widgets/snowboard/leaderboard_panel.dart';

// ─────────────────────────────────────────────
//  PALETTE  (matches snowboard_game_screen.dart)
// ─────────────────────────────────────────────
const Color _kNeonTeal = Color(0xFF0D9488);
const Color _kNeonOrange = Color(0xFFFF6B35);
const Color _kNeonYellow = Color(0xFFFDD835);
const Color _kCardBg = Color(0xFF1A1A2E);

// ─────────────────────────────────────────────
//  CONFETTI PARTICLE
// ─────────────────────────────────────────────

class _ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double rotation;
  double rotationSpeed;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.rotationSpeed,
  });
}

// ─────────────────────────────────────────────
//  CONFETTI PAINTER
// ─────────────────────────────────────────────

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;

  _ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      paint.color = p.color;
      canvas.save();
      canvas.translate(p.x * size.width, p.y * size.height);
      canvas.rotate(p.rotation);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => true;
}

// ─────────────────────────────────────────────
//  GAME OVER SCREEN
//  Displays final stats, badge unlocks, personal best, and action buttons.
//
//  Requirements: 10.1, 10.2, 10.3, 10.5, 12.1, 12.2, 12.3, 12.4, 12.5
// ─────────────────────────────────────────────

/// Full-screen game-over overlay shown when the quiz ends.
///
/// Constructor parameters:
///   [finalScore]      — the final score achieved.
///   [correctAnswers]  — number of correct answers.
///   [totalQuestions]  — total questions in the quiz.
///   [peakStreak]      — highest streak achieved during the session.
///   [quizId]          — used for leaderboard and personal best key.
///   [newBadges]       — badges earned this session (may be empty).
///   [onPlayAgain]     — called when "Rejouer" is tapped.
///   [onBackToMenu]    — called when "Menu" is tapped.
///
/// Validates: Requirements 10.1, 10.2, 10.3, 10.5, 12.1, 12.2, 12.3, 12.4, 12.5
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({
    super.key,
    required this.finalScore,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.peakStreak,
    required this.quizId,
    required this.newBadges,
    required this.onPlayAgain,
    required this.onBackToMenu,
  });

  /// The final score achieved this session.
  final int finalScore;

  /// Number of correct answers.
  final int correctAnswers;

  /// Total questions in the quiz.
  final int totalQuestions;

  /// Highest streak reached during the session.
  final int peakStreak;

  /// Quiz ID — used for leaderboard and SharedPreferences key.
  final int quizId;

  /// Badges newly earned this session (may be empty).
  final List<GamificationBadge> newBadges;

  /// Called when the player taps "Rejouer" (Play Again).
  final VoidCallback onPlayAgain;

  /// Called when the player taps "Menu" (Back to Menu).
  final VoidCallback onBackToMenu;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with TickerProviderStateMixin {
  // ── Entry animation ───────────────────────────────────────────────────────
  late final AnimationController _entryCtrl;
  late final Animation<double> _entryFade;
  late final Animation<Offset> _entrySlide;

  // ── Badge slide-in animations (one per badge) ─────────────────────────────
  final List<AnimationController> _badgeCtrlList = [];
  final List<Animation<Offset>> _badgeSlideList = [];

  // ── Confetti ──────────────────────────────────────────────────────────────
  late final AnimationController _confettiCtrl;
  final List<_ConfettiParticle> _confettiParticles = [];
  final Random _rng = Random();

  // ── Personal best ─────────────────────────────────────────────────────────
  bool _isPersonalBest = false;
  bool _personalBestChecked = false;

  // ── Confetti colours ──────────────────────────────────────────────────────
  static const List<Color> _kConfettiColors = [
    Color(0xFFFF6B35),
    Color(0xFFFDD835),
    Color(0xFF0D9488),
    Color(0xFF42A5F5),
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();

    // ── Entry animation ──────────────────────────────────────────────────
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _entryFade = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _entrySlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _entryCtrl.forward();

    // ── Badge animations (staggered 300 ms per badge) ────────────────────
    for (int i = 0; i < widget.newBadges.length; i++) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      );
      final slide = Tween<Offset>(
        begin: const Offset(-1.2, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOutBack));
      _badgeCtrlList.add(ctrl);
      _badgeSlideList.add(slide);

      // Stagger: start each badge 300 ms after the previous one
      Future.delayed(Duration(milliseconds: 600 + i * 300), () {
        if (mounted) ctrl.forward();
      });
    }

    // ── Confetti animation ───────────────────────────────────────────────
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addListener(_updateConfetti);

    // ── Check personal best ──────────────────────────────────────────────
    _checkPersonalBest();
  }

  Future<void> _checkPersonalBest() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'snowboard_best_score_${widget.quizId}';
    final stored = prefs.getInt(key) ?? 0;
    final isNew = widget.finalScore > stored;

    if (isNew) {
      await prefs.setInt(key, widget.finalScore);
    }

    if (mounted) {
      setState(() {
        _isPersonalBest = isNew;
        _personalBestChecked = true;
      });

      if (isNew) {
        _spawnConfetti();
        _confettiCtrl.forward();
      }
    }
  }

  void _spawnConfetti() {
    _confettiParticles.clear();
    for (int i = 0; i < 80; i++) {
      _confettiParticles.add(_ConfettiParticle(
        x: _rng.nextDouble(),
        y: -0.05 - _rng.nextDouble() * 0.2,
        vx: (_rng.nextDouble() - 0.5) * 0.004,
        vy: 0.003 + _rng.nextDouble() * 0.005,
        size: 6 + _rng.nextDouble() * 8,
        color: _kConfettiColors[_rng.nextInt(_kConfettiColors.length)],
        rotation: _rng.nextDouble() * pi * 2,
        rotationSpeed: (_rng.nextDouble() - 0.5) * 0.15,
      ));
    }
  }

  void _updateConfetti() {
    if (!mounted) return;
    setState(() {
      for (final p in _confettiParticles) {
        p.x += p.vx;
        p.y += p.vy;
        p.rotation += p.rotationSpeed;
        // Gravity
        p.vy += 0.00008;
      }
      // Remove particles that have fallen off screen
      _confettiParticles.removeWhere((p) => p.y > 1.1);
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    for (final c in _badgeCtrlList) {
      c.dispose();
    }
    _confettiCtrl.dispose();
    super.dispose();
  }

  // ── Computed stats ────────────────────────────────────────────────────────

  double get _accuracy {
    if (widget.totalQuestions == 0) return 0.0;
    return (widget.correctAnswers / widget.totalQuestions) * 100.0;
  }

  // ── Leaderboard bottom sheet ──────────────────────────────────────────────

  void _showLeaderboard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LeaderboardPanel(quizId: widget.quizId),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // ── Dark gradient background ──────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A0A1A),
                  Color(0xFF0D1B3E),
                  Color(0xFF0A0A1A),
                ],
              ),
            ),
          ),

          // ── Confetti layer ────────────────────────────────────────────
          if (_confettiParticles.isNotEmpty)
            Positioned.fill(
              child: CustomPaint(
                painter: _ConfettiPainter(_confettiParticles),
              ),
            ),

          // ── Main content ──────────────────────────────────────────────
          SafeArea(
            child: FadeTransition(
              opacity: _entryFade,
              child: SlideTransition(
                position: _entrySlide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(
                    children: [
                      // ── Trophy + title ────────────────────────────────
                      _buildHeader(),

                      const SizedBox(height: 24),

                      // ── Personal best banner ──────────────────────────
                      if (_personalBestChecked && _isPersonalBest)
                        _buildPersonalBestBanner(),

                      if (_personalBestChecked && _isPersonalBest)
                        const SizedBox(height: 16),

                      // ── Stats row ─────────────────────────────────────
                      _buildStatsRow(),

                      const SizedBox(height: 24),

                      // ── Badge section ─────────────────────────────────
                      if (widget.newBadges.isNotEmpty) ...[
                        _buildBadgeSection(),
                        const SizedBox(height: 24),
                      ],

                      // ── Action buttons ────────────────────────────────
                      _buildActionButtons(),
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

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Column(
      children: [
        // Trophy emoji with glow
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _kNeonYellow.withOpacity(0.4),
                blurRadius: 32,
                spreadRadius: 8,
              ),
            ],
          ),
          child: const Text('🏆', style: TextStyle(fontSize: 72)),
        ),
        const SizedBox(height: 12),
        // "GAME OVER" title with glow effect
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [_kNeonOrange, _kNeonYellow, _kNeonOrange],
          ).createShader(bounds),
          child: const Text(
            'GAME OVER',
            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Partie terminée !',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  // ── Personal best banner ──────────────────────────────────────────────────

  Widget _buildPersonalBestBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _kNeonYellow.withOpacity(0.2),
            _kNeonOrange.withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kNeonYellow.withOpacity(0.7), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kNeonYellow.withOpacity(0.2),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('🏆', style: TextStyle(fontSize: 22)),
          SizedBox(width: 10),
          Text(
            'Personal Best !',
            style: TextStyle(
              color: _kNeonYellow,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          SizedBox(width: 10),
          Text('🏆', style: TextStyle(fontSize: 22)),
        ],
      ),
    );
  }

  // ── Stats row ─────────────────────────────────────────────────────────────

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            emoji: '⭐',
            label: 'Score',
            value: '${widget.finalScore}',
            color: _kNeonYellow,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            emoji: '🎯',
            label: 'Précision',
            value: '${_accuracy.toStringAsFixed(0)}%',
            color: _kNeonTeal,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            emoji: '🔥',
            label: 'Streak max',
            value: '${widget.peakStreak}',
            color: _kNeonOrange,
          ),
        ),
      ],
    );
  }

  // ── Badge section ─────────────────────────────────────────────────────────

  Widget _buildBadgeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            const Text('🏅', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            const Text(
              'Nouveaux badges !',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Animated badge cards
        ...List.generate(widget.newBadges.length, (i) {
          final badge = widget.newBadges[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SlideTransition(
              position: _badgeSlideList[i],
              child: _BadgeCard(badge: badge),
            ),
          );
        }),
      ],
    );
  }

  // ── Action buttons ────────────────────────────────────────────────────────

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Correct / total summary
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            '${widget.correctAnswers} / ${widget.totalQuestions} bonnes réponses',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Play Again button
        _ActionButton(
          emoji: '🔄',
          label: 'Rejouer',
          color: _kNeonTeal,
          onTap: widget.onPlayAgain,
        ),
        const SizedBox(height: 12),

        // Leaderboard button
        _ActionButton(
          emoji: '🏆',
          label: 'Classement',
          color: _kNeonYellow,
          onTap: _showLeaderboard,
        ),
        const SizedBox(height: 12),

        // Back to menu button
        _ActionButton(
          emoji: '🏠',
          label: 'Menu',
          color: _kNeonOrange,
          onTap: widget.onBackToMenu,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  STAT CARD
// ─────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });

  final String emoji;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.55),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  BADGE CARD
// ─────────────────────────────────────────────

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final GamificationBadge badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kNeonYellow.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kNeonYellow.withOpacity(0.15),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          // Badge emoji in a glowing circle
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _kNeonYellow.withOpacity(0.15),
              border: Border.all(color: _kNeonYellow.withOpacity(0.6), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: _kNeonYellow.withOpacity(0.25),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Center(
              child: Text(badge.emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
          const SizedBox(width: 14),
          // Badge info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (badge.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    badge.description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          // XP reward chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _kNeonTeal.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kNeonTeal.withOpacity(0.6)),
            ),
            child: Text(
              '+${badge.xpReward} XP',
              style: const TextStyle(
                color: _kNeonTeal,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ACTION BUTTON
// ─────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(
            colors: [color, color.withOpacity(0.75)],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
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

// _LeaderboardPlaceholder removed — replaced by LeaderboardPanel (Task 16).
