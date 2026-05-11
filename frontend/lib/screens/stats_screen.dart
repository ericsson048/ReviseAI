// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart' hide LeaderboardEntry;
import 'package:reviseai_live/services/gamification_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({Key? key}) : super(key: key);

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late GamificationService _service;

  late Future<List<GameSession>> _historyFuture;
  late Future<List<LeaderboardEntry>> _leaderboardFuture;
  late Future<BadgesResult> _badgesFuture;
  late Future<LevelInfo> _levelFuture;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _service = GamificationService(apiService: ApiService.instance);
    _reload();
  }

  void _reload() {
    setState(() {
      _historyFuture = _service.getMyHistory();
      _leaderboardFuture = _service.getLeaderboard();
      _badgesFuture = _service.getMyBadges();
      _levelFuture = _service.getMyLevel();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Container(
            height: 220,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF003034), Color(0xFF00677F)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          '📊 Mes Stats',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                // Level card
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: FutureBuilder<LevelInfo>(
                    future: _levelFuture,
                    builder: (context, snap) {
                      if (!snap.hasData) return const SizedBox.shrink();
                      return _LevelCard(level: snap.data!);
                    },
                  ),
                ),
                const SizedBox(height: 8),
                // Tabs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabs,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: AppColors.primary,
                      unselectedLabelColor: Colors.white,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      tabs: const [
                        Tab(text: '🕹️ Historique'),
                        Tab(text: '🏆 Classement'),
                        Tab(text: '🏅 Badges'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _HistoryTab(future: _historyFuture),
                        _LeaderboardTab(future: _leaderboardFuture),
                        _BadgesTab(future: _badgesFuture),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  LEVEL CARD
// ─────────────────────────────────────────────
class _LevelCard extends StatelessWidget {
  final LevelInfo level;
  const _LevelCard({required this.level});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          // Level badge
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.amber,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.amber.withOpacity(0.4), blurRadius: 10),
              ],
            ),
            child: Center(
              child: Text(
                '${level.level}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Niveau ${level.level}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${level.xpPoints} XP',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: level.levelProgress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${level.xpToNextLevel} XP pour le niveau ${level.level + 1}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              const Icon(Icons.local_fire_department, color: Colors.orange, size: 18),
              Text(
                '${level.streakDays}j',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TAB: HISTORIQUE
// ─────────────────────────────────────────────
class _HistoryTab extends StatelessWidget {
  final Future<List<GameSession>> future;
  const _HistoryTab({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<GameSession>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.secondary));
        }
        if (snap.hasError) {
          return _ErrorMsg(snap.error.toString());
        }
        final sessions = snap.data ?? [];
        if (sessions.isEmpty) {
          return const _Empty(emoji: '🎿', message: 'Aucune partie jouée pour l\'instant.\nLance ton premier quiz Snowboard!');
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: sessions.length,
          itemBuilder: (_, i) => _SessionTile(session: sessions[i]),
        );
      },
    );
  }
}

class _SessionTile extends StatelessWidget {
  final GameSession session;
  const _SessionTile({required this.session});

  Color get _diffColor {
    switch (session.difficulty) {
      case 'easy': return const Color(0xFF2E7D32);
      case 'hard': return const Color(0xFFC62828);
      default: return const Color(0xFFE65100);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = session.totalPossible > 0
        ? session.score / session.totalPossible
        : 0.0;
    final color = pct >= 0.8
        ? const Color(0xFF0D9488)
        : pct >= 0.5
            ? Colors.orange
            : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: softShadow(blur: 8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🏂', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.quizTitle,
                      style: labelMd.copyWith(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (session.courseTitle.isNotEmpty)
                      Text(
                        session.courseTitle,
                        style: caption.copyWith(color: AppColors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              // Score
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${session.score}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  Text(
                    'pts',
                    style: caption.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.outlineVariant.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Chip('✅ ${session.correctAnswers}/${session.questionsAnswered}', color),
              const SizedBox(width: 8),
              _Chip('${session.accuracy.toStringAsFixed(0)}%', color),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _diffColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  session.difficulty,
                  style: TextStyle(color: _diffColor, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              if (session.completedAt != null)
                Text(
                  _formatDate(session.completedAt!),
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'Aujourd\'hui';
    if (diff.inDays == 1) return 'Hier';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays}j';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

Widget _Chip(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );

// ─────────────────────────────────────────────
//  TAB: LEADERBOARD
// ─────────────────────────────────────────────
class _LeaderboardTab extends StatelessWidget {
  final Future<List<LeaderboardEntry>> future;
  const _LeaderboardTab({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LeaderboardEntry>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.secondary));
        }
        if (snap.hasError) return _ErrorMsg(snap.error.toString());
        final entries = snap.data ?? [];
        if (entries.isEmpty) {
          return const _Empty(emoji: '🏆', message: 'Aucun score enregistré.\nJoue pour apparaître dans le classement!');
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: entries.length,
          itemBuilder: (_, i) => _LeaderboardTile(entry: entries[i]),
        );
      },
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  const _LeaderboardTile({required this.entry});

  Color get _rankColor {
    switch (entry.rank) {
      case 1: return Colors.amber;
      case 2: return Colors.grey.shade400;
      case 3: return const Color(0xFFCD7F32);
      default: return AppColors.onSurfaceVariant;
    }
  }

  String get _rankEmoji {
    switch (entry.rank) {
      case 1: return '🥇';
      case 2: return '🥈';
      case 3: return '🥉';
      default: return '#${entry.rank}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: entry.isMe
            ? AppColors.secondary.withOpacity(0.08)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: entry.isMe ? AppColors.secondary : AppColors.outlineVariant,
          width: entry.isMe ? 2 : 1,
        ),
        boxShadow: softShadow(blur: 8),
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 36,
            child: entry.rank <= 3
                ? Text(_rankEmoji, style: const TextStyle(fontSize: 22), textAlign: TextAlign.center)
                : Text(
                    '#${entry.rank}',
                    style: TextStyle(
                      color: _rankColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
          ),
          const SizedBox(width: 10),
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.surfaceContainer,
            backgroundImage: entry.avatarUrl.isNotEmpty ? NetworkImage(entry.avatarUrl) : null,
            child: entry.avatarUrl.isEmpty
                ? Text(
                    entry.displayName.isNotEmpty ? entry.displayName[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.displayName,
                      style: labelMd.copyWith(fontSize: 14),
                    ),
                    if (entry.isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('Toi', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${entry.gamesPlayed} partie${entry.gamesPlayed > 1 ? 's' : ''}',
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.bestScore}',
                style: TextStyle(
                  color: _rankColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text('pts max', style: caption.copyWith(color: AppColors.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TAB: BADGES
// ─────────────────────────────────────────────
class _BadgesTab extends StatelessWidget {
  final Future<BadgesResult> future;
  const _BadgesTab({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BadgesResult>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.secondary));
        }
        if (snap.hasError) return _ErrorMsg(snap.error.toString());
        final result = snap.data;
        if (result == null) return const SizedBox.shrink();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Progress header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF003034), Color(0xFF00677F)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Text('🏅', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${result.totalEarned} / ${result.totalBadges} badges obtenus',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: result.totalBadges > 0
                                ? result.totalEarned / result.totalBadges
                                : 0,
                            minHeight: 6,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (result.earned.isNotEmpty) ...[
              Text('✅ Obtenus (${result.earned.length})', style: h3.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemCount: result.earned.length,
                itemBuilder: (_, i) => _BadgeTile(
                  badge: result.earned[i].badge,
                  earnedAt: result.earned[i].earnedAt,
                  earned: true,
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (result.locked.isNotEmpty) ...[
              Text('🔒 À débloquer (${result.locked.length})', style: h3.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemCount: result.locked.length,
                itemBuilder: (_, i) => _BadgeTile(
                  badge: result.locked[i],
                  earned: false,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final GamificationBadge badge;
  final bool earned;
  final DateTime? earnedAt;

  const _BadgeTile({required this.badge, required this.earned, this.earnedAt});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: earned ? Colors.white : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: earned ? AppColors.secondary.withOpacity(0.3) : AppColors.outlineVariant,
          ),
          boxShadow: earned ? softShadow(blur: 8) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              badge.emoji,
              style: TextStyle(
                fontSize: 32,
                color: earned ? null : Colors.grey,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              badge.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: earned ? AppColors.onSurface : AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (badge.xpReward > 0) ...[
              const SizedBox(height: 4),
              Text(
                '+${badge.xpReward} XP',
                style: TextStyle(
                  fontSize: 10,
                  color: earned ? Colors.amber.shade700 : AppColors.outlineVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(badge.emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(badge.name, style: h3),
            const SizedBox(height: 8),
            Text(
              badge.description,
              style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (badge.xpReward > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+${badge.xpReward} XP',
                  style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            if (earned && earnedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Obtenu le ${earnedAt!.day}/${earnedAt!.month}/${earnedAt!.year}',
                style: caption.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
            if (!earned) ...[
              const SizedBox(height: 8),
              Text(
                '🔒 Pas encore débloqué',
                style: caption.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SHARED
// ─────────────────────────────────────────────
class _Empty extends StatelessWidget {
  final String emoji;
  final String message;
  const _Empty({required this.emoji, required this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              Text(
                message,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}

class _ErrorMsg extends StatelessWidget {
  final String error;
  const _ErrorMsg(this.error);

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            error,
            style: bodyMd.copyWith(color: AppColors.error),
            textAlign: TextAlign.center,
          ),
        ),
      );
}
