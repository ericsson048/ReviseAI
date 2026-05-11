// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:reviseai_live/services/api_service.dart' hide LeaderboardEntry;
import 'package:reviseai_live/services/gamification_service.dart';

// ─────────────────────────────────────────────
//  PALETTE  (matches snowboard game aesthetic)
// ─────────────────────────────────────────────
const Color _kNeonTeal = Color(0xFF0D9488);
const Color _kNeonYellow = Color(0xFFFDD835);
const Color _kCardBg = Color(0xFF1A1A2E);
const Color _kSheetBg = Color(0xFF0D1B3E);
const Color _kGold = Color(0xFFFFD700);

// ─────────────────────────────────────────────
//  LEADERBOARD PANEL
//
//  A StatefulWidget designed to be shown as a modal bottom sheet.
//  Fetches the top 20 leaderboard entries for a given quiz and
//  displays them in a scrollable list with rank, avatar, display
//  name, best score, and games played.
//
//  The current player's row (isMe == true) is highlighted with a
//  gold border and a slightly elevated background.
//
//  Requirements: 10.2, 10.3
// ─────────────────────────────────────────────

/// Bottom-sheet leaderboard for a snowboard quiz.
///
/// Constructor parameters:
///   [quizId] — used to fetch quiz-specific leaderboard entries.
///
/// Validates: Requirements 10.2, 10.3
class LeaderboardPanel extends StatefulWidget {
  const LeaderboardPanel({super.key, required this.quizId});

  /// The quiz whose leaderboard should be displayed.
  final int quizId;

  @override
  State<LeaderboardPanel> createState() => _LeaderboardPanelState();
}

class _LeaderboardPanelState extends State<LeaderboardPanel> {
  // ── State ─────────────────────────────────────────────────────────────────
  List<LeaderboardEntry>? _entries;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  // ── Data fetching ─────────────────────────────────────────────────────────

  Future<void> _fetchLeaderboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await GamificationService(apiService: ApiService.instance)
          .getLeaderboard(quizId: widget.quizId);
      if (mounted) {
        setState(() {
          _entries = entries;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      // Constrain to 85% of screen height so it feels like a proper sheet
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: _kSheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDragHandle(),
          _buildHeader(),
          const Divider(color: Colors.white12, height: 1),
          Flexible(child: _buildBody()),
          _buildCloseButton(),
        ],
      ),
    );
  }

  // ── Drag handle ───────────────────────────────────────────────────────────

  Widget _buildDragHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 8),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          // Trophy icon with glow
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _kNeonYellow.withOpacity(0.35),
                  blurRadius: 16,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Text('🏆', style: TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          // Title
          const Expanded(
            child: Text(
              'Classement',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          // Top 20 chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _kNeonTeal.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kNeonTeal.withOpacity(0.6)),
            ),
            child: const Text(
              'Top 20',
              style: TextStyle(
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

  // ── Body (loading / error / list) ─────────────────────────────────────────

  Widget _buildBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(
            color: _kNeonTeal,
            strokeWidth: 2.5,
          ),
        ),
      );
    }

    if (_error != null) {
      return _buildError();
    }

    final entries = _entries ?? [];
    if (entries.isEmpty) {
      return _buildEmpty();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: entries.length,
      itemBuilder: (context, index) => _LeaderboardRow(entry: entries[index]),
    );
  }

  // ── Error state ───────────────────────────────────────────────────────────

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('😕', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(
            'Impossible de charger le classement',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            _error!,
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 20),
          // Retry button
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _fetchLeaderboard,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kNeonTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🏂', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'Aucune entrée pour l\'instant',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sois le premier à jouer !',
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ── Close button ──────────────────────────────────────────────────────────

  Widget _buildCloseButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            backgroundColor: Colors.white.withOpacity(0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text(
            'Fermer',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  LEADERBOARD ROW
//  Displays a single leaderboard entry.
//  Current player row (isMe) gets a gold border + highlight.
// ─────────────────────────────────────────────

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.entry});

  final LeaderboardEntry entry;

  // ── Rank display ──────────────────────────────────────────────────────────

  String get _rankLabel {
    switch (entry.rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '#${entry.rank}';
    }
  }

  Color get _rankColor {
    switch (entry.rank) {
      case 1:
        return _kGold;
      case 2:
        return const Color(0xFFC0C0C0); // silver
      case 3:
        return const Color(0xFFCD7F32); // bronze
      default:
        return Colors.white54;
    }
  }

  // ── Score colour by rank ──────────────────────────────────────────────────

  Color get _scoreColor {
    switch (entry.rank) {
      case 1:
        return _kGold;
      case 2:
        return const Color(0xFFC0C0C0);
      case 3:
        return const Color(0xFFCD7F32);
      default:
        return _kNeonTeal;
    }
  }

  // ── Avatar ────────────────────────────────────────────────────────────────

  Widget _buildAvatar() {
    final initial = entry.displayName.isNotEmpty
        ? entry.displayName[0].toUpperCase()
        : '?';

    final hasAvatar = entry.avatarUrl.isNotEmpty;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: entry.isMe
            ? _kGold.withOpacity(0.25)
            : _kNeonTeal.withOpacity(0.2),
        border: Border.all(
          color: entry.isMe ? _kGold : _kNeonTeal.withOpacity(0.5),
          width: entry.isMe ? 2 : 1,
        ),
        image: hasAvatar
            ? DecorationImage(
                image: NetworkImage(entry.avatarUrl),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: hasAvatar
          ? null
          : Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: entry.isMe ? _kGold : _kNeonTeal,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isMe
            ? _kGold.withOpacity(0.08)
            : _kCardBg.withOpacity(0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isMe ? _kGold : Colors.white.withOpacity(0.07),
          width: entry.isMe ? 1.5 : 1,
        ),
        boxShadow: entry.isMe
            ? [
                BoxShadow(
                  color: _kGold.withOpacity(0.15),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // ── Rank ──────────────────────────────────────────────────────
          SizedBox(
            width: 36,
            child: entry.rank <= 3
                ? Text(
                    _rankLabel,
                    style: const TextStyle(fontSize: 22),
                    textAlign: TextAlign.center,
                  )
                : Text(
                    _rankLabel,
                    style: TextStyle(
                      color: _rankColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
          ),
          const SizedBox(width: 10),

          // ── Avatar ────────────────────────────────────────────────────
          _buildAvatar(),
          const SizedBox(width: 12),

          // ── Name + games played ───────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.displayName,
                        style: TextStyle(
                          color: entry.isMe ? _kGold : Colors.white,
                          fontSize: 14,
                          fontWeight: entry.isMe
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (entry.isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _kGold.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: _kGold.withOpacity(0.6), width: 1),
                        ),
                        child: const Text(
                          'Vous',
                          style: TextStyle(
                            color: _kGold,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.gamesPlayed} partie${entry.gamesPlayed != 1 ? 's' : ''}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // ── Best score ────────────────────────────────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${entry.bestScore}',
                style: TextStyle(
                  color: _scoreColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'pts',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
