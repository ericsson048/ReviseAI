import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;
    return AppShell(
      active: AppTab.live,
      child: argument is String && ApiService.instance.isAuthenticated
          ? FutureBuilder<LiveSession>(
              future: ApiService.instance.getLiveSessionByCode(argument),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final participants = snapshot.data?.participants.toList() ?? <LiveParticipant>[];
                participants.sort((a, b) => b.score.compareTo(a.score));
                return _LeaderboardContent(
                  entries: [
                    for (final participant in participants)
                      LeaderboardEntry(
                        displayName: participant.displayName,
                        score: participant.score,
                        correctAnswers: participant.correctAnswers,
                      ),
                  ],
                );
              },
            )
          : ApiService.instance.isAuthenticated
          ? FutureBuilder<LiveSession?>(
              future: argument is int
                      ? ApiService.instance.getLiveSession(argument)
                      : _latestSession(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final session = snapshot.data;
                if (session == null) {
                  return const _LeaderboardContent(entries: []);
                }
                return FutureBuilder<List<LeaderboardEntry>>(
                  future: ApiService.instance.leaderboard(session.id),
                  builder: (context, leaderboardSnapshot) {
                    return _LeaderboardContent(
                        entries: leaderboardSnapshot.data ?? const []);
                  },
                );
              },
            )
          : const _LeaderboardContent(entries: []),
    );
  }

  Future<LiveSession?> _latestSession() async {
    final sessions = await ApiService.instance.listLiveSessions();
    return sessions.isEmpty ? null : sessions.first;
  }
}

class _LeaderboardContent extends StatelessWidget {
  const _LeaderboardContent({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final podium = entries.take(3).toList();
    final rows = entries.skip(3).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 112),
      children: [
        Center(child: StatusPill(text: l10n.leaderboard)),
        const SizedBox(height: 32),
        if (podium.isEmpty)
          Text(l10n.noLiveScore,
              textAlign: TextAlign.center,
              style: bodyMd.copyWith(color: AppColors.onSurfaceVariant))
        else
          SizedBox(
            height: 260,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (podium.length > 1)
                  _Podium(
                      name: podium[1].displayName,
                      score: '${podium[1].score}',
                      rank: 2,
                      height: 112,
                      colors: const [Color(0xffe0e0e0), Color(0xffbdbdbd)]),
                if (podium.length > 1) const SizedBox(width: 16),
                _Podium(
                    name: podium.first.displayName,
                    score: '${podium.first.score} pts',
                    rank: 1,
                    height: 152,
                    colors: const [Color(0xffffd700), Color(0xffffa500)]),
                if (podium.length > 2) const SizedBox(width: 16),
                if (podium.length > 2)
                  _Podium(
                      name: podium[2].displayName,
                      score: '${podium[2].score}',
                      rank: 3,
                      height: 96,
                      colors: const [Color(0xffcd7f32), Color(0xffa0522d)]),
              ],
            ),
          ),
        const SizedBox(height: 32),
        for (var i = 0; i < rows.length; i++)
          _RankTile(
              rank: i + 4,
              name: rows[i].displayName,
              score: '${rows[i].score}'),
        const SizedBox(height: 32),
        PrimaryButton(
            text: l10n.refresh,
            onTap: () =>
                Navigator.of(context).pushReplacementNamed('/leaderboard')),
      ],
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium(
      {required this.name,
      required this.score,
      required this.rank,
      required this.height,
      required this.colors});
  final String name;
  final String score;
  final int rank;
  final double height;
  final List<Color> colors;
  @override
  Widget build(BuildContext context) => Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        CircleAvatar(
            radius: rank == 1 ? 40 : 32,
            backgroundColor: AppColors.primaryFixed,
            child: Icon(rank == 1 ? Icons.workspace_premium : Icons.person,
                color: rank == 1 ? Colors.amber : AppColors.primary)),
        const SizedBox(height: 12),
        Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16))),
            child: Column(children: [
              const SizedBox(height: 16),
              Text(name, style: labelMd.copyWith(color: Colors.white)),
              Text(score,
                  style: caption.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800))
            ]))
      ]));
}

class _RankTile extends StatelessWidget {
  const _RankTile(
      {required this.rank,
      required this.name,
      required this.score,
      this.highlighted = false});
  final int rank;
  final String name;
  final String score;
  final bool highlighted;
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration().copyWith(
          border: Border.all(
              color: highlighted
                  ? AppColors.primaryContainer
                  : const Color(0xfff1f5f9),
              width: highlighted ? 2 : 1)),
      child: Row(children: [
        SizedBox(
            width: 32,
            child: Text('$rank',
                textAlign: TextAlign.center,
                style: h3.copyWith(
                    color: highlighted
                        ? AppColors.primaryContainer
                        : Colors.blueGrey.shade300))),
        const SizedBox(width: 12),
        const CircleAvatar(
            backgroundColor: AppColors.primaryFixed,
            child: Icon(Icons.person, color: AppColors.primary)),
        const SizedBox(width: 12),
        Expanded(
            child: Text(name,
                style: highlighted
                    ? h3.copyWith(fontSize: 16, color: AppColors.primary)
                    : labelMd)),
        Text(score,
            style: h3.copyWith(
                fontSize: 16,
                color: highlighted
                    ? AppColors.primaryContainer
                    : AppColors.onSurface))
      ]));
}
