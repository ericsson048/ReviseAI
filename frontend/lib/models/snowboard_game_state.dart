// ─────────────────────────────────────────────
//  SNOWBOARD GAME STATE MODEL
//  Local (Flutter-side) game state — not persisted mid-game.
// ─────────────────────────────────────────────

// ─────────────────────────────────────────────
//  ENUMS
// ─────────────────────────────────────────────

/// Progressive difficulty levels (Requirements 7.1–7.5).
enum DifficultyLevel {
  easy,
  medium,
  hard,
  extreme,
}

/// All obstacle types that can appear on the slope (Requirement 5.1).
enum ObstacleType {
  tree,
  rock,
  snowball,
  penguin,
  barrier,
  ramp,
  icePatch,
}

/// Collectible power-up types (Requirement 6.1–6.6).
enum BonusType {
  turbo,
  shield,
  magnet,
  timeSlow,
}

// ─────────────────────────────────────────────
//  OBSTACLE MODEL
// ─────────────────────────────────────────────

/// A single obstacle on the slope.
///
/// [lane]      — horizontal lane index (0 = left, 1 = center, 2 = right).
/// [yPosition] — normalised position along the slope (0.0 = top, 1.0 = bottom).
/// [type]      — what kind of obstacle this is.
/// [speed]     — lateral movement speed in px/s (non-zero only at hard/extreme).
class ObstacleModel {
  final int lane;
  final double yPosition;
  final ObstacleType type;
  final double speed;

  const ObstacleModel({
    required this.lane,
    required this.yPosition,
    required this.type,
    this.speed = 0.0,
  });

  ObstacleModel copyWith({
    int? lane,
    double? yPosition,
    ObstacleType? type,
    double? speed,
  }) {
    return ObstacleModel(
      lane: lane ?? this.lane,
      yPosition: yPosition ?? this.yPosition,
      type: type ?? this.type,
      speed: speed ?? this.speed,
    );
  }
}

// ─────────────────────────────────────────────
//  BONUS ITEM MODEL
// ─────────────────────────────────────────────

/// A collectible bonus item on the slope.
///
/// [lane]      — horizontal lane index (0–2).
/// [yPosition] — normalised position along the slope (0.0–1.0).
/// [type]      — which power-up this item grants.
class BonusItemModel {
  final int lane;
  final double yPosition;
  final BonusType type;

  const BonusItemModel({
    required this.lane,
    required this.yPosition,
    required this.type,
  });

  BonusItemModel copyWith({
    int? lane,
    double? yPosition,
    BonusType? type,
  }) {
    return BonusItemModel(
      lane: lane ?? this.lane,
      yPosition: yPosition ?? this.yPosition,
      type: type ?? this.type,
    );
  }
}

// ─────────────────────────────────────────────
//  ACTIVE BONUS
// ─────────────────────────────────────────────

/// Tracks the currently active bonus and how long it has left.
///
/// [type]              — which bonus is active.
/// [remainingDuration] — seconds remaining (counts down via [ScoreEngine.tickBonusDuration]).
class ActiveBonus {
  final BonusType type;
  double remainingDuration;

  ActiveBonus({
    required this.type,
    required this.remainingDuration,
  });

  ActiveBonus copyWith({
    BonusType? type,
    double? remainingDuration,
  }) {
    return ActiveBonus(
      type: type ?? this.type,
      remainingDuration: remainingDuration ?? this.remainingDuration,
    );
  }
}

// ─────────────────────────────────────────────
//  SNOWBOARD GAME STATE
// ─────────────────────────────────────────────

/// All transient game state for one play-through.
///
/// This object is owned by the game screen and mutated by [ScoreEngine].
/// It is NOT persisted to the backend mid-game; only the final score and
/// answer records are synced via the API.
class SnowboardGameState {
  /// Current accumulated score (never negative — clamped to 0).
  int score;

  /// Number of consecutive correct answers.
  int streak;

  /// Active score multiplier derived from [streak]: 1, 2, or 3.
  int multiplier;

  /// Highest streak value reached during this session.
  int peakStreak;

  /// Currently active bonus, or null if none is active.
  ActiveBonus? activeBonus;

  /// Obstacles currently visible on the slope.
  List<ObstacleModel> obstacles;

  /// Bonus items currently visible on the slope.
  List<BonusItemModel> bonusItems;

  /// Current difficulty level (controls speed, obstacle density, etc.).
  DifficultyLevel difficulty;

  /// Snowboarder's current lane (0 = left, 1 = center, 2 = right).
  int currentLane;

  /// Slope scroll speed in pixels per second.
  double scrollSpeed;

  /// Whether an ice-patch steering penalty is currently active.
  bool isIcePatch;

  /// Whether the snowboarder is mid-jump (ramp immunity active).
  bool isJumping;

  /// Whether the shield bonus is active (absorbs next obstacle hit).
  bool hasShield;

  /// Whether the magnet bonus is active (auto-collects nearby items).
  bool hasMagnet;

  /// Whether the time-slow bonus is active (pauses question timer).
  bool hasTimeSlow;

  /// ID of the selected character skin, or null for the default.
  int? selectedCharacterId;

  SnowboardGameState({
    this.score = 0,
    this.streak = 0,
    this.multiplier = 1,
    this.peakStreak = 0,
    this.activeBonus,
    List<ObstacleModel>? obstacles,
    List<BonusItemModel>? bonusItems,
    this.difficulty = DifficultyLevel.easy,
    this.currentLane = 1,
    this.scrollSpeed = 200.0,
    this.isIcePatch = false,
    this.isJumping = false,
    this.hasShield = false,
    this.hasMagnet = false,
    this.hasTimeSlow = false,
    this.selectedCharacterId,
  })  : obstacles = obstacles ?? [],
        bonusItems = bonusItems ?? [];

  /// Returns the base scroll speed for the given difficulty level.
  static double baseScrollSpeed(DifficultyLevel level) {
    switch (level) {
      case DifficultyLevel.easy:
        return 200.0;
      case DifficultyLevel.medium:
        return 350.0;
      case DifficultyLevel.hard:
        return 500.0;
      case DifficultyLevel.extreme:
        return 700.0;
    }
  }

  /// Returns the maximum number of simultaneous obstacles for the given level.
  static int maxObstacles(DifficultyLevel level) {
    switch (level) {
      case DifficultyLevel.easy:
        return 2;
      case DifficultyLevel.medium:
        return 4;
      case DifficultyLevel.hard:
        return 4;
      case DifficultyLevel.extreme:
        return 6;
    }
  }

  /// Whether obstacles can move laterally at this difficulty level.
  static bool hasMovingObstacles(DifficultyLevel level) {
    return level == DifficultyLevel.hard || level == DifficultyLevel.extreme;
  }
}

// ─────────────────────────────────────────────
//  SCORE ENGINE
// ─────────────────────────────────────────────

/// Encapsulates all score and streak mutation logic.
///
/// Holds a reference to [SnowboardGameState] and mutates it directly.
///
/// Multiplier rules (Requirements 4.2, 4.3):
///   streak < 2  → multiplier = 1
///   2 ≤ streak < 4 → multiplier = 2
///   streak ≥ 4  → multiplier = 3
///
/// Score floor (Requirement 5.5):
///   score = max(0, score + delta)
class ScoreEngine {
  final SnowboardGameState state;

  /// Default bonus duration in seconds (used for all bonus types).
  static const double kBonusDuration = 5.0;

  ScoreEngine(this.state);

  // ── Internal helpers ──────────────────────────────────────────────────────

  /// Recomputes [SnowboardGameState.multiplier] from the current streak.
  void _updateMultiplier() {
    if (state.streak >= 4) {
      state.multiplier = 3;
    } else if (state.streak >= 2) {
      state.multiplier = 2;
    } else {
      state.multiplier = 1;
    }
  }

  /// Applies a score delta, clamping the result to a minimum of 0.
  void _applyDelta(int delta) {
    state.score = (state.score + delta).clamp(0, 0x7FFFFFFF);
  }

  // ── Public API ────────────────────────────────────────────────────────────

  /// Called when the player selects the correct answer.
  ///
  /// Awards 50 × multiplier points, increments the streak, updates the
  /// multiplier, and updates [SnowboardGameState.peakStreak].
  ///
  /// Validates: Requirements 4.1, 4.2, 4.3, 3.7
  void applyCorrectAnswer() {
    final points = 50 * state.multiplier;
    _applyDelta(points);
    state.streak += 1;
    _updateMultiplier();
    if (state.streak > state.peakStreak) {
      state.peakStreak = state.streak;
    }
  }

  /// Called when the player selects a wrong answer or the timer expires.
  ///
  /// Deducts 10 points (clamped to 0), resets streak to 0, and sets
  /// multiplier back to 1.
  ///
  /// Validates: Requirements 4.4, 3.8, 5.5
  void applyWrongAnswer() {
    _applyDelta(-10);
    state.streak = 0;
    state.multiplier = 1;
  }

  /// Called when the snowboarder collides with an obstacle.
  ///
  /// Deducts 10 points (clamped to 0) and reduces [scrollSpeed] by 30%.
  ///
  /// Validates: Requirements 5.2, 5.5
  void applyObstacleHit() {
    _applyDelta(-10);
    state.scrollSpeed = state.scrollSpeed * 0.7;
  }

  /// Called when the snowboarder collects a bonus item.
  ///
  /// Activates the corresponding bonus in [SnowboardGameState] with a
  /// duration of [kBonusDuration] seconds.
  ///
  /// Validates: Requirements 6.2, 6.3, 6.4, 6.5, 6.6
  void applyBonusCollect(BonusType bonusType) {
    state.activeBonus = ActiveBonus(
      type: bonusType,
      remainingDuration: kBonusDuration,
    );

    switch (bonusType) {
      case BonusType.turbo:
        // Increase scroll speed by 50% above current difficulty base speed.
        state.scrollSpeed =
            SnowboardGameState.baseScrollSpeed(state.difficulty) * 1.5;
        break;
      case BonusType.shield:
        state.hasShield = true;
        break;
      case BonusType.magnet:
        state.hasMagnet = true;
        break;
      case BonusType.timeSlow:
        state.hasTimeSlow = true;
        break;
    }
  }

  /// Called every game tick to decrement the active bonus duration.
  ///
  /// When the remaining duration reaches 0 or below, the bonus is
  /// deactivated and the corresponding state flags are cleared.
  ///
  /// [dt] — elapsed time in seconds since the last tick.
  ///
  /// Validates: Requirements 6.3, 6.4, 6.5, 6.6
  void tickBonusDuration(double dt) {
    final bonus = state.activeBonus;
    if (bonus == null) return;

    bonus.remainingDuration -= dt;

    if (bonus.remainingDuration <= 0) {
      _deactivateBonus(bonus.type);
      state.activeBonus = null;
    }
  }

  /// Clears the state flags associated with the given bonus type.
  void _deactivateBonus(BonusType bonusType) {
    switch (bonusType) {
      case BonusType.turbo:
        // Restore base scroll speed for the current difficulty.
        state.scrollSpeed =
            SnowboardGameState.baseScrollSpeed(state.difficulty);
        break;
      case BonusType.shield:
        state.hasShield = false;
        break;
      case BonusType.magnet:
        state.hasMagnet = false;
        break;
      case BonusType.timeSlow:
        state.hasTimeSlow = false;
        break;
    }
  }
}
