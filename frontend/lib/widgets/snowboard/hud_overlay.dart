// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:reviseai_live/models/snowboard_game_state.dart';
import 'package:reviseai_live/screens/snowboard_game_screen.dart';

// ─────────────────────────────────────────────
//  HUD OVERLAY
//  Persistent heads-up display rendered on top of the game canvas.
//
//  Layout:
//    Top-left   — current score (animated on change)
//    Top-center — streak counter + multiplier badge
//    Top-right  — active bonus icon + countdown bar
//    Bottom     — question timer bar (visible only during answeringQuestion)
//
//  Requirements: 4.6, 6.7
// ─────────────────────────────────────────────

/// Semi-transparent dark background used for all HUD panels.
const Color _kHudBg = Color(0xCC000000); // black @ 80%
const Color _kNeonTeal = Color(0xFF0D9488);
const Color _kNeonOrange = Color(0xFFFF6B35);
const Color _kNeonYellow = Color(0xFFFDD835);
const Color _kNeonBlue = Color(0xFF42A5F5);

/// Maps a [BonusType] to a display emoji.
String _bonusEmoji(BonusType type) {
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

/// Maps a [BonusType] to a neon accent colour.
Color _bonusColor(BonusType type) {
  switch (type) {
    case BonusType.turbo:
      return _kNeonOrange;
    case BonusType.shield:
      return _kNeonBlue;
    case BonusType.magnet:
      return _kNeonTeal;
    case BonusType.timeSlow:
      return _kNeonYellow;
  }
}

// ─────────────────────────────────────────────
//  PUBLIC WIDGET
// ─────────────────────────────────────────────

/// Full-screen overlay that renders the game HUD.
///
/// Place this inside a [Stack] on top of the game canvas:
///
/// ```dart
/// Stack(
///   children: [
///     GameCanvas(...),
///     HudOverlay(
///       gameState: _gameState,
///       phase: _phase,
///       timeRemaining: _timeRemaining,
///       maxTime: _maxTime,
///     ),
///   ],
/// )
/// ```
class HudOverlay extends StatelessWidget {
  const HudOverlay({
    super.key,
    required this.gameState,
    required this.phase,
    required this.timeRemaining,
    required this.maxTime,
  });

  /// Current game state — score, streak, multiplier, active bonus.
  final SnowboardGameState gameState;

  /// Current game phase — controls bottom timer bar visibility.
  final GamePhase phase;

  /// Seconds remaining on the current question timer.
  final int timeRemaining;

  /// Maximum seconds for the current question timer.
  final int maxTime;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── Top row ──────────────────────────────────────────────────────
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top-left: score
                  _ScorePanel(score: gameState.score),

                  // Top-center: streak + multiplier
                  Expanded(
                    child: Center(
                      child: _StreakPanel(
                        streak: gameState.streak,
                        multiplier: gameState.multiplier,
                      ),
                    ),
                  ),

                  // Top-right: active bonus
                  _BonusPanel(activeBonus: gameState.activeBonus),
                ],
              ),
            ),
          ),
        ),

        // ── Bottom: question timer bar ────────────────────────────────────
        if (phase == GamePhase.answeringQuestion)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _TimerBar(
              timeRemaining: timeRemaining,
              maxTime: maxTime,
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  SCORE PANEL  (top-left)
// ─────────────────────────────────────────────

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return _HudCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SCORE',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          // AnimatedSwitcher gives a quick fade/scale when the score changes.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Text(
              '$score',
              key: ValueKey<int>(score),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  STREAK + MULTIPLIER PANEL  (top-center)
// ─────────────────────────────────────────────

class _StreakPanel extends StatelessWidget {
  const _StreakPanel({required this.streak, required this.multiplier});

  final int streak;
  final int multiplier;

  @override
  Widget build(BuildContext context) {
    // Only show the panel when there is an active streak.
    if (streak == 0) return const SizedBox.shrink();

    final multiplierColor = multiplier >= 3
        ? _kNeonOrange
        : multiplier >= 2
            ? _kNeonYellow
            : Colors.white70;

    return _HudCard(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Streak fire + count
          Text(
            '🔥 x$streak',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          // Multiplier badge
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: Container(
              key: ValueKey<int>(multiplier),
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: multiplierColor.withOpacity(0.25),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: multiplierColor, width: 1.5),
              ),
              child: Text(
                '×$multiplier',
                style: TextStyle(
                  color: multiplierColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  BONUS PANEL  (top-right)
// ─────────────────────────────────────────────

class _BonusPanel extends StatelessWidget {
  const _BonusPanel({required this.activeBonus});

  final ActiveBonus? activeBonus;

  @override
  Widget build(BuildContext context) {
    final bonus = activeBonus;

    // Hide when no bonus is active.
    if (bonus == null || bonus.remainingDuration <= 0) {
      // Reserve the same width as the score panel so the center panel stays
      // truly centred.
      return const SizedBox(width: 72);
    }

    final color = _bonusColor(bonus.type);
    final fraction =
        (bonus.remainingDuration / ScoreEngine.kBonusDuration).clamp(0.0, 1.0);

    return _HudCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Bonus emoji + label
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _bonusEmoji(bonus.type),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 4),
              Text(
                bonus.type.name.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Countdown bar
          SizedBox(
            width: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 5,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TIMER BAR  (bottom — answeringQuestion only)
// ─────────────────────────────────────────────

class _TimerBar extends StatelessWidget {
  const _TimerBar({required this.timeRemaining, required this.maxTime});

  final int timeRemaining;
  final int maxTime;

  @override
  Widget build(BuildContext context) {
    final fraction =
        maxTime > 0 ? (timeRemaining / maxTime).clamp(0.0, 1.0) : 0.0;

    // Colour shifts from teal → yellow → red as time runs out.
    final Color barColor = fraction > 0.5
        ? _kNeonTeal
        : fraction > 0.25
            ? _kNeonYellow
            : _kNeonOrange;

    return Container(
      color: Colors.black54,
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Seconds label
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer, color: Colors.white70, size: 14),
                const SizedBox(width: 4),
                Text(
                  '$timeRemaining s',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          // Full-width progress bar
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SHARED HUD CARD CONTAINER
// ─────────────────────────────────────────────

/// Frosted-glass card used by every HUD panel.
class _HudCard extends StatelessWidget {
  const _HudCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _kHudBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }
}
