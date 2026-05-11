// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:reviseai_live/services/snowboard_game_service.dart';

// ─────────────────────────────────────────────
//  PALETTE  (matches snowboard_game_screen.dart)
// ─────────────────────────────────────────────
const Color _kSkyTop = Color(0xFF0D47A1);
const Color _kNeonTeal = Color(0xFF0D9488);
const Color _kNeonOrange = Color(0xFFFF6B35);
const Color _kNeonYellow = Color(0xFFFDD835);
const Color _kPanelBg = Color(0xE6000000); // black @ 90%
const Color _kCardBg = Color(0xFF1A1A2E);
const Color _kCorrectGreen = Color(0xFF00C853);
const Color _kWrongRed = Color(0xFFD50000);

// ─────────────────────────────────────────────
//  QUESTION PANEL
//  Displays the question text, three answer buttons (A, B, C),
//  and a countdown timer.
//
//  Requirements: 3.6, 3.7, 3.8, 6.6
// ─────────────────────────────────────────────

/// A slide-up panel that presents a quiz question with a countdown timer.
///
/// Constructor parameters:
///   [question]         — the current question to display.
///   [timeLimitSeconds] — countdown duration from quiz settings (default 30).
///   [isTimeSlowActive] — when true, pauses the countdown for 5 s at start.
///   [onAnswerSelected] — callback with the selected option ('A', 'B', or 'C').
///   [onTimerExpired]   — called when the countdown reaches 0.
///
/// Validates: Requirements 3.6, 3.7, 3.8, 6.6
class QuestionPanel extends StatefulWidget {
  const QuestionPanel({
    super.key,
    required this.question,
    this.timeLimitSeconds = 30,
    this.isTimeSlowActive = false,
    required this.onAnswerSelected,
    required this.onTimerExpired,
  });

  /// The question to display (must have a non-null [SnowboardAnswerModel]).
  final SnowboardQuestionModel question;

  /// Total seconds allowed to answer — from [SnowboardQuizDetailModel.timeLimitPerQuestion].
  final int timeLimitSeconds;

  /// When true the countdown is paused for 5 s before starting (Req 6.6).
  final bool isTimeSlowActive;

  /// Called with 'A', 'B', or 'C' when the player taps an answer button.
  final void Function(String selectedOption) onAnswerSelected;

  /// Called when the countdown reaches 0 (treated as wrong answer by parent).
  final VoidCallback onTimerExpired;

  @override
  State<QuestionPanel> createState() => _QuestionPanelState();
}

class _QuestionPanelState extends State<QuestionPanel>
    with TickerProviderStateMixin {
  // ── Slide-in animation ────────────────────────────────────────────────────
  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;

  // ── Shake animation (wrong answer) ───────────────────────────────────────
  late final AnimationController _shakeCtrl;
  late final Animation<double> _shakeAnim;

  // ── Timer state ───────────────────────────────────────────────────────────
  late int _secondsLeft;
  Timer? _countdownTimer;

  /// When [isTimeSlowActive] is true we pause for this many seconds first.
  static const int _kTimeSlowPauseSecs = 5;
  bool _timeSlowPaused = false;
  int _timeSlowPauseLeft = 0;
  Timer? _timeSlowTimer;

  // ── Answer feedback state ─────────────────────────────────────────────────
  /// Which option the player tapped, or null if none yet.
  String? _selectedOption;

  /// Whether the selected answer was correct.
  bool _wasCorrect = false;

  /// Whether buttons are locked (after tap or timer expiry).
  bool _buttonsLocked = false;

  @override
  void initState() {
    super.initState();

    _secondsLeft = widget.timeLimitSeconds;

    // Slide-up animation
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();

    // Shake animation (reusable)
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeCtrl);

    // Start timer (with optional timeSlow pause)
    if (widget.isTimeSlowActive) {
      _startTimeSlowPause();
    } else {
      _startCountdown();
    }
  }

  // ── timeSlow pause (Req 6.6) ──────────────────────────────────────────────

  void _startTimeSlowPause() {
    setState(() {
      _timeSlowPaused = true;
      _timeSlowPauseLeft = _kTimeSlowPauseSecs;
    });

    _timeSlowTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _timeSlowPauseLeft--);
      if (_timeSlowPauseLeft <= 0) {
        t.cancel();
        setState(() => _timeSlowPaused = false);
        _startCountdown();
      }
    });
  }

  // ── Countdown ─────────────────────────────────────────────────────────────

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        t.cancel();
        _onTimerExpired();
      }
    });
  }

  void _onTimerExpired() {
    if (_buttonsLocked) return;
    setState(() {
      _buttonsLocked = true;
      _selectedOption = null; // no selection — timer expired
    });
    // Shake to signal wrong
    _shakeCtrl.forward(from: 0);
    // Notify parent after feedback delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) widget.onTimerExpired();
    });
  }

  // ── Answer selection ──────────────────────────────────────────────────────

  void _onOptionTapped(String option) {
    if (_buttonsLocked) return;

    final answer = widget.question.paths
        .expand((p) => p.answer != null ? [p.answer!] : <SnowboardAnswerModel>[])
        .firstOrNull;

    final correct = answer?.correctOption.toUpperCase() ?? '';
    final isCorrect = option.toUpperCase() == correct;

    setState(() {
      _buttonsLocked = true;
      _selectedOption = option;
      _wasCorrect = isCorrect;
    });

    // Cancel timers immediately
    _countdownTimer?.cancel();
    _timeSlowTimer?.cancel();

    if (!isCorrect) {
      _shakeCtrl.forward(from: 0);
    }

    // Notify parent after visual feedback delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) widget.onAnswerSelected(option);
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Returns the [SnowboardAnswerModel] from the first path that has one.
  SnowboardAnswerModel? get _answer {
    for (final path in widget.question.paths) {
      if (path.answer != null) return path.answer;
    }
    return null;
  }

  String _optionText(String option) {
    final a = _answer;
    if (a == null) return '';
    switch (option.toUpperCase()) {
      case 'A':
        return a.optionA;
      case 'B':
        return a.optionB;
      case 'C':
        return a.optionC;
      default:
        return '';
    }
  }

  String get _correctOption =>
      (_answer?.correctOption ?? '').toUpperCase();

  // ── Timer bar colour ──────────────────────────────────────────────────────

  Color get _timerBarColor {
    final fraction = widget.timeLimitSeconds > 0
        ? _secondsLeft / widget.timeLimitSeconds
        : 0.0;
    if (fraction > 0.5) return _kNeonTeal;
    if (fraction > 0.25) return _kNeonYellow;
    return _kNeonOrange;
  }

  double get _timerFraction {
    if (widget.timeLimitSeconds <= 0) return 0.0;
    return (_secondsLeft / widget.timeLimitSeconds).clamp(0.0, 1.0);
  }

  // ── Dispose ───────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _slideCtrl.dispose();
    _shakeCtrl.dispose();
    _countdownTimer?.cancel();
    _timeSlowTimer?.cancel();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnim,
      child: _buildPanel(context),
    );
  }

  Widget _buildPanel(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kPanelBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: _kSkyTop.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Timer bar at top of panel ──────────────────────────────────
          _buildTimerBar(),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── timeSlow pause indicator ───────────────────────────
                if (_timeSlowPaused) _buildTimeSlowBadge(),

                // ── Question text ──────────────────────────────────────
                _buildQuestionCard(),

                const SizedBox(height: 14),

                // ── Answer buttons ─────────────────────────────────────
                _buildAnswerButtons(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Timer bar ─────────────────────────────────────────────────────────────

  Widget _buildTimerBar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Drag handle
        Container(
          margin: const EdgeInsets.only(top: 10, bottom: 6),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        // Timer row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.timer, color: _timerBarColor, size: 16),
              const SizedBox(width: 6),
              Text(
                _timeSlowPaused
                    ? '⏳ +${_timeSlowPauseLeft}s'
                    : '$_secondsLeft s',
                style: TextStyle(
                  color: _timeSlowPaused ? _kNeonYellow : _timerBarColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: LinearProgressIndicator(
                      value: _timeSlowPaused ? 1.0 : _timerFraction,
                      minHeight: 7,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _timeSlowPaused ? _kNeonYellow : _timerBarColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // ── timeSlow badge ────────────────────────────────────────────────────────

  Widget _buildTimeSlowBadge() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: _kNeonYellow.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kNeonYellow.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('⏳', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            'Temps ralenti — $_timeSlowPauseLeft s',
            style: const TextStyle(
              color: _kNeonYellow,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Question card ─────────────────────────────────────────────────────────

  Widget _buildQuestionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        widget.question.text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ── Answer buttons ────────────────────────────────────────────────────────

  Widget _buildAnswerButtons() {
    return AnimatedBuilder(
      animation: _shakeAnim,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnim.value, 0),
          child: child,
        );
      },
      child: Column(
        children: ['A', 'B', 'C'].map((opt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildAnswerButton(opt),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAnswerButton(String option) {
    final isSelected = _selectedOption == option;
    final isCorrect = option == _correctOption;
    final timerExpired = _buttonsLocked && _selectedOption == null;

    // Determine button state colour
    Color bgColor;
    Color borderColor;
    Color textColor = Colors.white;
    Widget? trailingIcon;

    if (!_buttonsLocked) {
      // Normal state
      bgColor = Colors.white.withOpacity(0.08);
      borderColor = Colors.white24;
    } else if (timerExpired) {
      // Timer expired — reveal correct answer in green, others dim
      if (isCorrect) {
        bgColor = _kCorrectGreen.withOpacity(0.25);
        borderColor = _kCorrectGreen;
        trailingIcon = const Icon(Icons.check_circle, color: _kCorrectGreen, size: 20);
      } else {
        bgColor = Colors.white.withOpacity(0.04);
        borderColor = Colors.white12;
        textColor = Colors.white38;
      }
    } else if (isSelected) {
      if (_wasCorrect) {
        // Correct selection — green glow
        bgColor = _kCorrectGreen.withOpacity(0.25);
        borderColor = _kCorrectGreen;
        trailingIcon = const Icon(Icons.check_circle, color: _kCorrectGreen, size: 20);
      } else {
        // Wrong selection — red
        bgColor = _kWrongRed.withOpacity(0.25);
        borderColor = _kWrongRed;
        trailingIcon = const Icon(Icons.cancel, color: _kWrongRed, size: 20);
      }
    } else if (_buttonsLocked && !_wasCorrect && isCorrect) {
      // Reveal correct answer after wrong selection
      bgColor = _kCorrectGreen.withOpacity(0.15);
      borderColor = _kCorrectGreen.withOpacity(0.6);
      trailingIcon = const Icon(Icons.check_circle_outline, color: _kCorrectGreen, size: 20);
    } else {
      // Other buttons after selection — dim
      bgColor = Colors.white.withOpacity(0.04);
      borderColor = Colors.white12;
      textColor = Colors.white38;
    }

    // Green glow box shadow for correct answer
    List<BoxShadow> shadows = [];
    if (_buttonsLocked && isCorrect) {
      shadows = [
        BoxShadow(
          color: _kCorrectGreen.withOpacity(0.35),
          blurRadius: 12,
          spreadRadius: 1,
        ),
      ];
    } else if (isSelected && !_wasCorrect) {
      shadows = [
        BoxShadow(
          color: _kWrongRed.withOpacity(0.35),
          blurRadius: 12,
          spreadRadius: 1,
        ),
      ];
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _buttonsLocked ? null : () => _onOptionTapped(option),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Option label badge
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _optionBadgeColor(option),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      option,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Answer text
                Expanded(
                  child: Text(
                    _optionText(option),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  trailingIcon,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Badge colour for each option label (A = teal, B = orange, C = blue).
  Color _optionBadgeColor(String option) {
    if (_buttonsLocked) {
      if (option == _correctOption) return _kCorrectGreen;
      if (option == _selectedOption && !_wasCorrect) return _kWrongRed;
      return Colors.white24;
    }
    switch (option) {
      case 'A':
        return _kNeonTeal;
      case 'B':
        return _kNeonOrange;
      case 'C':
        return const Color(0xFF1E88E5);
      default:
        return Colors.white24;
    }
  }
}
