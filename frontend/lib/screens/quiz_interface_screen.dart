// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

enum AnswerState { normal, correct, incorrect }

class QuizInterfaceScreen extends StatelessWidget {
  const QuizInterfaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quizId = ModalRoute.of(context)?.settings.arguments as int?;
    if (!ApiService.instance.isAuthenticated) {
      return const _QuizScaffold();
    }
    return FutureBuilder<Quiz?>(
      future: quizId == null ? _latestQuiz() : ApiService.instance.getQuiz(quizId),
      builder: (context, snapshot) {
        return _QuizScaffold(
          quiz: snapshot.data,
          loading: snapshot.connectionState == ConnectionState.waiting,
        );
      },
    );
  }

  Future<Quiz?> _latestQuiz() async {
    final quizzes = await ApiService.instance.listQuizzes();
    return quizzes.isEmpty ? null : quizzes.first;
  }
}

class _QuizScaffold extends StatefulWidget {
  const _QuizScaffold({this.quiz, this.loading = false});

  final Quiz? quiz;
  final bool loading;

  @override
  State<_QuizScaffold> createState() => _QuizScaffoldState();
}

class _QuizScaffoldState extends State<_QuizScaffold> {
  int _questionIndex = 0;
  int? _selectedOption;
  int _totalScore = 0;

  @override
  void didUpdateWidget(covariant _QuizScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quiz?.id != widget.quiz?.id) {
      _questionIndex = 0;
      _selectedOption = null;
      _totalScore = 0;
    }
  }

  void _nextQuestion() {
    final count = widget.quiz?.questions.length ?? 0;
    if (count == 0) return;
    // Add points if correct
    final questions = widget.quiz?.questions ?? const <QuizQuestion>[];
    final question = questions.isEmpty
        ? null
        : questions[_questionIndex.clamp(0, questions.length - 1).toInt()];
    final options = question?.options ?? const <AnswerChoice>[];
    if (_selectedOption != null && _selectedOption! < options.length) {
      if (options[_selectedOption!].isCorrect) {
        _totalScore += question?.points ?? 0;
      }
    }
    setState(() {
      _questionIndex = (_questionIndex + 1).clamp(0, count - 1).toInt();
      _selectedOption = null;
    });
  }

  Future<void> _startLiveSession() async {
    final quiz = widget.quiz;
    if (quiz == null || !ApiService.instance.isAuthenticated) return;
    try {
      final session =
          await ApiService.instance.createLiveSession(quizId: quiz.id);
      if (!mounted) return;
      AppFeedback.success(
          context, '🚀 Session créée ! Code : ${session.code}');
      Navigator.of(context).pushNamed('/live-quiz', arguments: session.code);
    } on ApiException catch (error) {
      if (mounted) AppFeedback.error(context, error.message);
    } catch (error) {
      if (mounted) AppFeedback.error(
          context, 'Impossible de créer la session.\n$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quiz = widget.quiz;
    final loading = widget.loading;
    final questions = quiz?.questions ?? const <QuizQuestion>[];
    final question = questions.isEmpty
        ? null
        : questions[_questionIndex.clamp(0, questions.length - 1).toInt()];
    final options = question?.options ?? const <AnswerChoice>[];
    final selected =
        _selectedOption == null ? null : options[_selectedOption!];
    final questionScore =
        selected == null ? 0 : selected.isCorrect ? question?.points ?? 0 : 0;
    final isLastQuestion =
        questions.isNotEmpty && _questionIndex + 1 >= questions.length;
    final hasAnswered = _selectedOption != null;

    return AppShell(
      active: AppTab.live,
      showBottomNav: false,
      appBar: AppTopBar(
        showClose: true,
        onBack: () => Navigator.maybePop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: _ScorePill(score: _totalScore + questionScore),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: ProgressBar(
            value: questions.isEmpty
                ? 0.0
                : (_questionIndex + 1) / questions.length,
            height: 6,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
        children: [
          // ── Question counter ─────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusPill(
                text: quiz == null ? 'Quiz' : quiz.title,
              ),
              if (questions.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: const ShapeDecoration(
                    shape: StadiumBorder(),
                    color: AppColors.surfaceContainerHigh,
                  ),
                  child: Row(children: [
                    const Icon(Icons.quiz, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Question ${_questionIndex + 1} sur ${questions.length}',
                      style: caption.copyWith(color: AppColors.primary),
                    ),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Question card ────────────────────────
          _QuestionCard(
            image: Assets.cell,
            title: loading
                ? 'Chargement du quiz...'
                : question?.text ?? 'Aucun quiz disponible.',
            points: question?.points,
          ),
          const SizedBox(height: 20),

          // ── Empty state ──────────────────────────
          if (options.isEmpty && !loading)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: cardDecoration(),
              child: Column(children: [
                const Icon(Icons.quiz_outlined,
                    color: AppColors.secondary, size: 40),
                const SizedBox(height: 12),
                Text(
                  ApiService.instance.isAuthenticated
                      ? 'Génère un quiz depuis un cours pour voir les questions.'
                      : 'Connecte-toi pour accéder aux quiz.',
                  textAlign: TextAlign.center,
                  style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  text: ApiService.instance.isAuthenticated
                      ? 'Aller à mes cours'
                      : 'Se connecter',
                  onTap: () => Navigator.of(context).pushNamed(
                    ApiService.instance.isAuthenticated
                        ? '/course-detail'
                        : '/login',
                  ),
                ),
              ]),
            )
          else ...[
            // ── Answer options ─────────────────────
            if (!hasAnswered)
              Text(
                '👆 Sélectionne la bonne réponse',
                style: caption.copyWith(color: AppColors.onSurfaceVariant),
              )
            else
              _AnswerFeedback(
                isCorrect: selected?.isCorrect ?? false,
                points: questionScore,
              ),
            const SizedBox(height: 12),
            for (var i = 0; i < options.length; i++)
              GestureDetector(
                onTap: hasAnswered
                    ? null
                    : () => setState(() => _selectedOption = i),
                child: AnswerOption(
                  letter: String.fromCharCode(65 + i),
                  text: options[i].text,
                  state: _selectedOption == null
                      ? AnswerState.normal
                      : options[i].isCorrect
                          ? AnswerState.correct
                          : _selectedOption == i
                              ? AnswerState.incorrect
                              : AnswerState.normal,
                ),
              ),
          ],

          // ── Score summary ────────────────────────
          const SizedBox(height: 20),
          _ScoreSummary(
            userName: ApiService.instance.currentUser?.displayName ?? 'Toi',
            score: _totalScore + questionScore,
          ),
        ],
      ),
      bottomBar: AppBottomActionBar(
        leading: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ton score',
              style: caption.copyWith(color: Colors.blueGrey),
            ),
            Text(
              '${_totalScore + questionScore} pts',
              style: h2.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        action: ElevatedButton(
          onPressed: questions.isEmpty
              ? null
              : (!hasAnswered && options.isNotEmpty)
                  ? null // Must answer before continuing
                  : (isLastQuestion ? _startLiveSession : _nextQuestion),
          style: ElevatedButton.styleFrom(
            backgroundColor: hasAnswered || options.isEmpty
                ? AppColors.secondary
                : AppColors.outlineVariant,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          ),
          child: Text(
            !hasAnswered && options.isNotEmpty
                ? 'Réponds d\'abord'
                : (isLastQuestion
                    ? l10n.startLive
                    : l10n.nextQuestion),
          ),
        ),
      ),
    );
  }
}

// ── Score pill ─────────────────────────────────────
class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('⭐', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            '$score pts',
            style: labelMd.copyWith(color: AppColors.primary),
          ),
        ]),
      );
}

// ── Answer feedback ────────────────────────────────
class _AnswerFeedback extends StatelessWidget {
  const _AnswerFeedback({required this.isCorrect, required this.points});
  final bool isCorrect;
  final int points;

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isCorrect
              ? const Color(0xFFECFDF5)
              : const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCorrect
                ? AppColors.onTertiaryContainer
                : AppColors.error,
            width: 1.5,
          ),
        ),
        child: Row(children: [
          Text(
            isCorrect ? '✅' : '❌',
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isCorrect
                  ? 'Bonne réponse ! +$points points'
                  : 'Mauvaise réponse. La bonne réponse est en vert.',
              style: labelMd.copyWith(
                color: isCorrect
                    ? AppColors.tertiaryContainer
                    : AppColors.error,
              ),
            ),
          ),
        ]),
      );
}

// ── Question card ──────────────────────────────────
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.image,
    required this.title,
    this.points,
  });
  final String image;
  final String title;
  final int? points;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: cardDecoration(radius: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (points != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: const ShapeDecoration(
                  shape: StadiumBorder(),
                  color: Color(0x1400677f),
                ),
                child: Text(
                  '⭐ $points points',
                  style: caption.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(title, style: h1),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: NetworkImageBox(image),
              ),
            ),
          ],
        ),
      );
}

// ── Answer option ──────────────────────────────────
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    this.state = AnswerState.normal,
  });
  final String letter;
  final String text;
  final AnswerState state;

  @override
  Widget build(BuildContext context) {
    final correct = state == AnswerState.correct;
    final incorrect = state == AnswerState.incorrect;
    final color = correct
        ? AppColors.onTertiaryContainer
        : incorrect
            ? AppColors.error
            : AppColors.secondary;
    final bg = correct
        ? const Color(0xffecfdf5)
        : incorrect
            ? const Color(0xfffff1f2)
            : Colors.white;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(state == AnswerState.normal ? .12 : .4),
          width: state == AnswerState.normal ? 1.5 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryContainer.withOpacity(.08),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: state == AnswerState.normal
                ? const Color(0xfff8fafc)
                : color,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            letter,
            style: h3.copyWith(
              color: state == AnswerState.normal
                  ? Colors.blueGrey.shade400
                  : Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: h3.copyWith(
              color: correct
                  ? AppColors.tertiaryContainer
                  : incorrect
                      ? AppColors.error
                      : AppColors.onSurfaceVariant,
            ),
          ),
        ),
        Icon(
          correct
              ? Icons.check_circle
              : incorrect
                  ? Icons.cancel
                  : Icons.radio_button_unchecked,
          color: state == AnswerState.normal
              ? Colors.blueGrey.shade100
              : color,
        ),
      ]),
    );
  }
}

// ── Score summary ──────────────────────────────────
class _ScoreSummary extends StatelessWidget {
  const _ScoreSummary({required this.userName, required this.score});
  final String userName;
  final int score;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(20),
          boxShadow: softShadow(blur: 16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TON SCORE ACTUEL',
              style: labelMd.copyWith(
                color: Colors.white70,
                fontSize: 11,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white.withOpacity(.2),
                child: const Text(
                  '1',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  userName,
                  style: labelMd.copyWith(color: Colors.white),
                ),
              ),
              Text(
                '+$score pts',
                style: labelMd.copyWith(color: AppColors.secondaryFixed),
              ),
            ]),
          ],
        ),
      );
}
