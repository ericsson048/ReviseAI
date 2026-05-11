import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/screens/quiz_interface_screen.dart';
import 'package:reviseai_live/services/api_service.dart';

class LiveQuizScreen extends StatelessWidget {
  const LiveQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (ApiService.instance.isAuthenticated) {
      return FutureBuilder<LiveSession?>(
        future: argument is String
            ? ApiService.instance.getLiveSessionByCode(argument)
            : argument is int
                ? ApiService.instance.getLiveSession(argument)
                : _latestSession(),
        builder: (context, snapshot) {
          return _LiveQuizContent(session: snapshot.data, loading: snapshot.connectionState == ConnectionState.waiting);
        },
      );
    }
    return const _LiveQuizContent();
  }

  Future<LiveSession?> _latestSession() async {
    final sessions = await ApiService.instance.listLiveSessions();
    return sessions.isEmpty ? null : sessions.first;
  }
}

class _LiveQuizContent extends StatelessWidget {
  const _LiveQuizContent({this.session, this.loading = false});

  final LiveSession? session;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final quiz = session?.quiz;
    final questionIndex = session?.currentQuestionIndex ?? 0;
    final questions = quiz?.questions ?? const <QuizQuestion>[];
    final safeQuestionIndex = questions.isEmpty ? 0 : questionIndex.clamp(0, questions.length - 1).toInt();
    final question = questions.isNotEmpty ? questions[safeQuestionIndex] : null;
    final options = question?.options ?? const <AnswerChoice>[];
    final topParticipants = session?.participants.take(3).toList() ?? const <LiveParticipant>[];
    return AppShell(
      active: AppTab.live,
      showBottomNav: false,
      appBar: AppTopBar(
        showClose: true,
        onBack: () => Navigator.maybePop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: TimerPill(text: '${session?.durationSeconds ?? 0}s')),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: ProgressBar(value: questions.isEmpty ? 0.0 : (questionIndex + 1) / questions.length, height: 2),
        ),
      ),
      bottomBar: AppBottomActionBar(
        leading: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(session?.code.isNotEmpty == true ? 'Session ${session!.code}' : 'Your Rank', style: caption.copyWith(color: Colors.blueGrey)),
            Text('${session?.participants.length ?? 0} players', style: h2.copyWith(color: AppColors.primary)),
          ],
        ),
        action: ElevatedButton(
          onPressed: () => Navigator.of(context).pushNamed('/leaderboard', arguments: session?.code),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
          child: const Text('Leaderboard'),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 112),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [StatusPill(text: session?.status ?? 'Live Session'), const SizedBox(height: 6), Text(questions.isEmpty ? 'Aucune question active' : 'Question ${questionIndex + 1} of ${questions.length}', style: labelMd.copyWith(color: AppColors.onSurfaceVariant))]), TimerPill(text: '${session?.durationSeconds ?? 12}s')]),
          const SizedBox(height: 16),
          ProgressBar(value: questions.isEmpty ? 0.0 : (questionIndex + 1) / questions.length),
          const SizedBox(height: 24),
          Container(padding: const EdgeInsets.all(24), decoration: cardDecoration(radius: 32), child: Column(children: [Text(loading ? 'Chargement de la session...' : question?.text ?? 'Aucune session live disponible pour le moment.', textAlign: TextAlign.center, style: h2), const SizedBox(height: 24), ClipRRect(borderRadius: BorderRadius.circular(16), child: const AspectRatio(aspectRatio: 16 / 9, child: NetworkImageBox(Assets.neural)))])),
          const SizedBox(height: 24),
          if (options.isEmpty)
            Text('Les options apparaitront ici quand une session live avec questions sera disponible.', textAlign: TextAlign.center, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant))
          else
            for (var i = 0; i < options.length; i++) AnswerOption(letter: String.fromCharCode(65 + i), text: options[i].text),
          const SizedBox(height: 24),
          GradientCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Current Leaderboard', style: h3.copyWith(color: Colors.white)), const SizedBox(height: 12), if (topParticipants.isEmpty) Text('Aucun participant pour cette session.', style: labelMd.copyWith(color: Colors.white)) else for (var i = 0; i < topParticipants.length; i++) Text('${i + 1}  ${topParticipants[i].displayName}  ${topParticipants[i].score} pts', style: labelMd.copyWith(color: i == 0 ? Colors.white : AppColors.secondaryContainer))])),
        ],
      ),
    );
  }
}
