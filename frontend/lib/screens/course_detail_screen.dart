import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final courseId = ModalRoute.of(context)?.settings.arguments as int?;
    if (!ApiService.instance.isAuthenticated) {
      return AppShell(active: AppTab.library, child: _CourseEmptyState(onTap: () => Navigator.of(context).pushNamed('/login')));
    }
    return AppShell(
      active: AppTab.library,
      child: FutureBuilder<Course?>(
        future: courseId == null ? _latestCourse() : ApiService.instance.getCourse(courseId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final course = snapshot.data;
          if (course == null) {
            return _CourseEmptyState(onTap: () => Navigator.of(context).pushNamed('/upload-course'));
          }
          return _CourseContent(course: course);
        },
      ),
    );
  }

  Future<Course?> _latestCourse() async {
    final courses = await ApiService.instance.listCourses();
    return courses.isEmpty ? null : courses.first;
  }
}

class _CourseEmptyState extends StatelessWidget {
  const _CourseEmptyState({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.library_books, color: AppColors.secondary, size: 42),
            const SizedBox(height: 12),
            Text(l10n.noDynamicCourse, textAlign: TextAlign.center, style: h3.copyWith(color: AppColors.primary)),
            const SizedBox(height: 8),
            Text(l10n.selectOrAddCourse, textAlign: TextAlign.center, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 16),
            PrimaryButton(text: ApiService.instance.isAuthenticated ? l10n.addCourse : l10n.signIn, onTap: onTap),
          ]),
        ),
      );
  }
}

class _CourseContent extends StatelessWidget {
  const _CourseContent({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overview = course.detailedSummary.isNotEmpty
        ? course.detailedSummary
        : course.shortSummary.isNotEmpty
            ? course.shortSummary
            : course.description;
    final goals = course.keyPoints.take(5).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 104),
      children: [
        TextButton.icon(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.chevron_left), label: const Text('Back to Library'), style: TextButton.styleFrom(alignment: Alignment.centerLeft, foregroundColor: AppColors.secondary)),
        Text(course.title, style: h1.copyWith(color: AppColors.primary)),
        const SizedBox(height: 8),
        Wrap(spacing: 16, runSpacing: 8, children: [_Meta(icon: Icons.check_circle, text: course.status), if (course.originalFilename.isNotEmpty) _Meta(icon: Icons.picture_as_pdf, text: course.originalFilename), if (course.createdAt != null) _Meta(icon: Icons.schedule, text: '${course.createdAt!.day}/${course.createdAt!.month}/${course.createdAt!.year}')]),
        const SizedBox(height: 24),
        _ProgressPanel(progress: course.status == 'ready' ? 1.0 : course.status == 'partial' ? .85 : course.status == 'processing' ? .55 : .15),
        if (course.errorMessage.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ProcessingNotice(status: course.status, message: course.errorMessage),
        ],
        const SizedBox(height: 24),
        _Tabs(items: ['Summary', 'Quiz', 'Flashcards', 'AI Chat']),
        const SizedBox(height: 16),
        _OverviewCard(overview: overview, goals: goals),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _EducatorCard(user: ApiService.instance.currentUser)), const SizedBox(width: 16), Expanded(child: _ResourcesCard(course: course))]),
        const SizedBox(height: 16),
        GradientCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const StatusPill(text: 'Quiz IA'), const SizedBox(height: 16), Text(course.title, style: h2.copyWith(color: Colors.white)), Text(course.keyPoints.isEmpty ? 'Genere un quiz depuis ce cours pour lancer une session live.' : '${course.keyPoints.length} points cles prets pour entrainement.', style: bodyMd.copyWith(color: AppColors.onPrimaryContainer)), const SizedBox(height: 20), PrimaryButton(text: l10n.generateQuiz, onTap: () async {
          try {
            final quiz = await ApiService.instance.generateQuiz(courseId: course.id);
            if (context.mounted) {
              AppFeedback.success(context, 'Quiz genere.');
              Navigator.of(context).pushNamed('/quiz-interface', arguments: quiz.id);
            }
          } on ApiException catch (error) {
            if (context.mounted) AppFeedback.error(context, error.message);
          } catch (error) {
            if (context.mounted) AppFeedback.error(context, 'Impossible de generer le quiz.\n$error');
          }
        })])),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: AppColors.secondary), const SizedBox(width: 4), Text(text, style: caption.copyWith(color: AppColors.onSurfaceVariant))]);
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.progress});
  final double progress;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(24), decoration: cardDecoration(color: AppColors.surfaceContainerLow, radius: 24), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Your Progress', style: labelMd.copyWith(color: AppColors.primary)), Text('${(progress * 100).round()}%', style: labelMd.copyWith(color: AppColors.secondary))]), const SizedBox(height: 12), ProgressBar(value: progress)]));
}

class _ProcessingNotice extends StatelessWidget {
  const _ProcessingNotice({required this.status, required this.message});

  final String status;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: status == 'failed' ? AppColors.errorContainer : AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(status == 'failed' ? Icons.error_outline : Icons.info_outline, color: status == 'failed' ? AppColors.error : AppColors.secondary),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant))),
        ]),
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.items});
  final List<String> items;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (var i = 0; i < items.length; i++) Padding(padding: const EdgeInsets.only(right: 8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), decoration: ShapeDecoration(shape: const StadiumBorder(), color: i == 0 ? AppColors.primary : AppColors.surfaceContainer), child: Text(items[i], style: labelMd.copyWith(color: i == 0 ? Colors.white : AppColors.onSurfaceVariant))))]));
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.overview,
    required this.goals,
  });

  final String overview;
  final List<String> goals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(padding: const EdgeInsets.all(24), decoration: cardDecoration(radius: 32), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.psychology, color: AppColors.secondary), const SizedBox(width: 8), Text(l10n.courseOverview, style: h3.copyWith(color: AppColors.primary))]), const SizedBox(height: 16), Text(overview.isEmpty ? l10n.courseProcessingPending : overview, style: bodyMd.copyWith(color: AppColors.onSurfaceVariant)), const SizedBox(height: 16), if (goals.isEmpty) Text('Aucun point cle genere pour le moment.', style: bodyMd.copyWith(color: AppColors.onSurfaceVariant)) else for (final goal in goals) ...[_Goal(text: goal), const SizedBox(height: 8)]]));
  }
}

class _Goal extends StatelessWidget {
  const _Goal({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.secondaryFixed.withOpacity(.2), borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.check_circle, color: AppColors.secondary), const SizedBox(width: 12), Expanded(child: Text(text, style: bodyMd.copyWith(color: AppColors.onSecondaryContainer)))]));
}

class _EducatorCard extends StatelessWidget {
  const _EducatorCard({required this.user});
  final User? user;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20), decoration: cardDecoration(radius: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(AppLocalizations.of(context).owner, style: h3.copyWith(color: AppColors.primary)), const SizedBox(height: 16), CircleAvatar(radius: 28, backgroundImage: NetworkImage(user?.avatarUrl.isNotEmpty == true ? user!.avatarUrl : Assets.profile)), const SizedBox(height: 12), Text(user?.displayName ?? 'Utilisateur connecte', style: h3.copyWith(fontSize: 18, color: AppColors.primary)), Text(user?.email.isNotEmpty == true ? user!.email : user?.role ?? '', style: caption.copyWith(color: AppColors.onSurfaceVariant))]));
}

class _ResourcesCard extends StatelessWidget {
  const _ResourcesCard({required this.course});
  final Course course;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20), decoration: cardDecoration(radius: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(AppLocalizations.of(context).resources, style: h3.copyWith(color: AppColors.primary)), const SizedBox(height: 16), _Resource(icon: Icons.picture_as_pdf, title: course.originalFilename.isEmpty ? course.title : course.originalFilename), _Resource(icon: Icons.key, title: '${course.keyPoints.length} points cles'), _Resource(icon: Icons.style, title: '${course.flashcards.length} flashcards')]));
}

class _Resource extends StatelessWidget {
  const _Resource({required this.icon, required this.title});
  final IconData icon;
  final String title;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [Icon(icon, color: AppColors.secondary), const SizedBox(width: 8), Expanded(child: Text(title, style: labelMd)), const Icon(Icons.download, color: AppColors.outlineVariant)]));
}
