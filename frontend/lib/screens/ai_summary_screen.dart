import 'dart:async';

import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

class AiSummaryScreen extends StatelessWidget {
  const AiSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final courseId = ModalRoute.of(context)?.settings.arguments as int?;
    final authenticated = ApiService.instance.isAuthenticated;
    return AppShell(
      active: AppTab.library,
      appBar: AppTopBar(showBack: true, onBack: () => Navigator.maybePop(context)),
      child: authenticated
          ? _SummaryLoader(courseId: courseId)
          : _SummaryEmpty(onTap: () => Navigator.of(context).pushNamed('/login')),
    );
  }
}

class _SummaryLoader extends StatefulWidget {
  const _SummaryLoader({required this.courseId});

  final int? courseId;

  @override
  State<_SummaryLoader> createState() => _SummaryLoaderState();
}

class _SummaryLoaderState extends State<_SummaryLoader> {
  Course? _course;
  bool _loading = true;
  bool _regenerating = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _SummaryLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseId != widget.courseId) {
      _timer?.cancel();
      _loading = true;
      _course = null;
      _load();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<Course?> _latestCourse() async {
    final courses = await ApiService.instance.listCourses();
    return courses.isEmpty ? null : courses.first;
  }

  Future<void> _load() async {
    try {
      final course = widget.courseId == null
          ? await _latestCourse()
          : await ApiService.instance.getCourse(widget.courseId!);
      if (!mounted) return;
      setState(() {
        _course = course;
        _loading = false;
      });
      if (course != null &&
          (course.status == 'uploaded' || course.status == 'processing')) {
        _timer ??= Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
      } else {
        _timer?.cancel();
        _timer = null;
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        AppFeedback.error(context, 'Impossible de charger le resume du cours.');
      }
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    await _load();
  }

  /// Régénère le résumé IA et rafraîchit l'écran
  Future<void> _regenerate() async {
    final id = widget.courseId ?? _course?.id;
    if (id == null) return;
    setState(() => _regenerating = true);
    try {
      final updated = await ApiService.instance.generateCourseSummary(id);
      if (!mounted) return;
      setState(() {
        _course = updated;
        _regenerating = false;
      });
      AppFeedback.success(context, '✅ Résumé IA régénéré avec succès !');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _regenerating = false);
        AppFeedback.error(context, e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _regenerating = false);
        AppFeedback.error(context, 'Erreur lors de la régénération.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final course = _course;
    if (course == null) {
      return _SummaryEmpty(onTap: () => Navigator.of(context).pushNamed('/upload-course'));
    }
    return Stack(
      children: [
        _SummaryContent(
          course: course,
          onRegenerate: _regenerate,
          regenerating: _regenerating,
        ),
        if (_regenerating)
          Container(
            color: Colors.black.withOpacity(0.3),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    '🤖 L\'IA analyse le cours...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({
    required this.course,
    required this.onRegenerate,
    required this.regenerating,
  });

  final Course course;
  final VoidCallback onRegenerate;
  final bool regenerating;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = course.shortSummary.isNotEmpty ? course.shortSummary : course.detailedSummary;
    final keyPoints = course.keyPoints.take(5).toList();
    final definitions = course.flashcards.take(4).toList();
    final hasContent = summary.isNotEmpty || keyPoints.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 116),
      children: [
        // ── Status header ──────────────────────────────────────────
        Row(
          children: [
            StatusPill(text: _statusLabel(course.status)),
            const Spacer(),
            // Bouton régénérer
            TextButton.icon(
              onPressed: regenerating ? null : onRegenerate,
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: Text(regenerating ? 'Génération...' : 'Régénérer l\'IA'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(course.title, style: h1),
        const SizedBox(height: 4),
        Text(
          _statusDescription(course.status),
          style: caption.copyWith(color: AppColors.outline),
        ),

        // ── Erreur ────────────────────────────────────────────────
        if (course.errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, color: AppColors.secondary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  course.errorMessage,
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
              ),
            ]),
          ),
        ],

        // ── Pas de contenu → invite à régénérer ───────────────────
        if (!hasContent) ...[
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: cardDecoration(),
            child: Column(children: [
              const Icon(Icons.auto_awesome, color: AppColors.secondary, size: 48),
              const SizedBox(height: 16),
              Text(
                'Résumé IA non disponible',
                style: h3.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Text(
                'Appuie sur "Régénérer l\'IA" pour analyser ce cours et générer le résumé, les points clés et les flashcards.',
                textAlign: TextAlign.center,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                text: regenerating ? 'Génération en cours...' : '✨ Générer le résumé IA',
                icon: regenerating ? null : Icons.auto_awesome,
                onTap: regenerating ? null : onRegenerate,
              ),
            ]),
          ),
        ],

        // ── Résumé ────────────────────────────────────────────────
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 24),
          GradientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.auto_awesome, color: AppColors.secondaryContainer),
                  const SizedBox(width: 8),
                  Text('Résumé IA', style: h3.copyWith(color: Colors.white)),
                ]),
                const SizedBox(height: 12),
                Text(
                  summary,
                  style: bodyMd.copyWith(color: Colors.white.withOpacity(.9)),
                ),
              ],
            ),
          ),
        ],

        // ── Points clés ───────────────────────────────────────────
        if (keyPoints.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionTitle(
            title: l10n.keyPoints,
            icon: Icons.key,
            action: '${keyPoints.length}',
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < keyPoints.length; i++)
            _KeyPoint(index: i + 1, title: 'Point ${i + 1}', body: keyPoints[i]),
        ],

        // ── Flashcards ────────────────────────────────────────────
        if (definitions.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionTitle(
            title: l10n.definitions,
            icon: Icons.menu_book,
            action: '${definitions.length} flashcards',
          ),
          const SizedBox(height: 16),
          for (final card in definitions)
            _Definition(
              tag: (card['tag'] ?? card['category'] ?? 'Flashcard').toString(),
              title: (card['front'] ?? card['question'] ?? 'Question').toString(),
              body: (card['back'] ?? card['answer'] ?? '').toString(),
            ),
        ],

        // ── Générer un quiz ───────────────────────────────────────
        if (hasContent) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              const CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white,
                child: Icon(Icons.quiz, color: AppColors.primary, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                'Prêt à tester tes connaissances ?',
                textAlign: TextAlign.center,
                style: h3.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(
                'Le quiz sera généré depuis le contenu réel de ce cours.',
                textAlign: TextAlign.center,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                text: l10n.startFlashQuiz,
                onTap: () async {
                  try {
                    final quiz = await ApiService.instance.generateQuiz(
                      courseId: course.id,
                      count: keyPoints.isEmpty ? 5 : keyPoints.length.clamp(3, 10),
                    );
                    if (context.mounted) {
                      AppFeedback.success(context, '✅ Quiz généré !');
                      Navigator.of(context).pushNamed('/quiz-interface', arguments: quiz.id);
                    }
                  } on ApiException catch (error) {
                    if (context.mounted) AppFeedback.error(context, error.message);
                  } catch (error) {
                    if (context.mounted) {
                      AppFeedback.error(context, 'Impossible de générer le quiz.');
                    }
                  }
                },
              ),
            ]),
          ),
        ],
      ],
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ready':
        return '✅ Prêt';
      case 'partial':
        return '⚠️ Partiel';
      case 'processing':
        return '⏳ En cours...';
      case 'failed':
        return '❌ Échec';
      default:
        return status;
    }
  }

  String _statusDescription(String status) {
    switch (status) {
      case 'ready':
        return 'Cours entièrement analysé par l\'IA';
      case 'partial':
        return 'Analyse partielle — certains éléments peuvent manquer';
      case 'processing':
        return 'L\'IA analyse le cours, veuillez patienter...';
      case 'failed':
        return 'L\'analyse a échoué — essayez de régénérer';
      default:
        return 'Statut: $status';
    }
  }
}

class _SummaryEmpty extends StatelessWidget {
  const _SummaryEmpty({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.auto_awesome, color: AppColors.secondary, size: 42),
            const SizedBox(height: 12),
            Text(l10n.noDynamicSummary, textAlign: TextAlign.center, style: h3.copyWith(color: AppColors.primary)),
            const SizedBox(height: 8),
            Text(l10n.selectOrAddCourseForSummary, textAlign: TextAlign.center, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 16),
            PrimaryButton(text: ApiService.instance.isAuthenticated ? l10n.addCourse : l10n.signIn, onTap: onTap),
          ]),
        ),
      );
  }
}

class _KeyPoint extends StatelessWidget {
  const _KeyPoint({required this.index, required this.title, required this.body});
  final int index;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16), decoration: cardDecoration().copyWith(border: const Border(bottom: BorderSide(color: AppColors.surfaceContainer, width: 4))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [CircleAvatar(backgroundColor: AppColors.primaryFixed, child: Text('$index', style: labelMd.copyWith(color: AppColors.primary))), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: labelMd), Text(body, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant))]))]));
}

class _Definition extends StatelessWidget {
  const _Definition({required this.tag, required this.title, required this.body});
  final String tag;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(top: 16), padding: const EdgeInsets.all(16), decoration: cardDecoration().copyWith(border: Border.all(color: AppColors.surfaceContainer, width: 2)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tag.toUpperCase(), style: caption.copyWith(color: AppColors.secondary, fontWeight: FontWeight.w800)), Text(title, style: h3.copyWith(color: AppColors.primary)), Text(body, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant))]));
}
