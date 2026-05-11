// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';

/// Écran bibliothèque — liste tous les cours de l'utilisateur
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<Course>> _coursesFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _coursesFuture = ApiService.instance.listCourses();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      active: AppTab.library,
      appBar: AppTopBar(
        title: 'Ma Bibliothèque',
        showAvatar: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.secondary),
            tooltip: 'Actualiser',
            onPressed: _reload,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.of(context).pushNamed('/upload-course');
          _reload(); // Rafraîchir après upload
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouveau cours'),
      ),
      child: FutureBuilder<List<Course>>(
        future: _coursesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!ApiService.instance.isAuthenticated) {
            return _NotAuthState(
              onLogin: () => Navigator.of(context).pushNamed('/login'),
            );
          }

          if (snapshot.hasError) {
            return _ErrorState(
              error: snapshot.error.toString(),
              onRetry: _reload,
            );
          }

          final courses = snapshot.data ?? [];

          if (courses.isEmpty) {
            return _EmptyLibrary(
              onAdd: () async {
                await Navigator.of(context).pushNamed('/upload-course');
                _reload();
              },
            );
          }

          return _CourseList(
            courses: courses,
            onRefresh: _reload,
          );
        },
      ),
    );
  }
}

// ── Liste des cours ────────────────────────────────
class _CourseList extends StatelessWidget {
  const _CourseList({required this.courses, required this.onRefresh});
  final List<Course> courses;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
        itemCount: courses.length,
        itemBuilder: (context, index) {
          return _CourseCard(
            course: courses[index],
            onTap: () => Navigator.of(context).pushNamed(
              '/course-detail',
              arguments: courses[index].id,
            ),
            onSummary: () => Navigator.of(context).pushNamed(
              '/ai-summary',
              arguments: courses[index].id,
            ),
            onQuiz: () async {
              try {
                final quiz = await ApiService.instance.generateQuiz(
                  courseId: courses[index].id,
                );
                if (context.mounted) {
                  AppFeedback.success(context, '✅ Quiz généré !');
                  Navigator.of(context).pushNamed(
                    '/quiz-interface',
                    arguments: quiz.id,
                  );
                }
              } on ApiException catch (e) {
                if (context.mounted) AppFeedback.error(context, e.message);
              } catch (_) {
                if (context.mounted) {
                  AppFeedback.error(context, 'Impossible de générer le quiz.');
                }
              }
            },
          );
        },
      ),
    );
  }
}

// ── Carte d'un cours ───────────────────────────────
class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.onTap,
    required this.onSummary,
    required this.onQuiz,
  });

  final Course course;
  final VoidCallback onTap;
  final VoidCallback onSummary;
  final VoidCallback onQuiz;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(course.status);
    final statusIcon = _statusIcon(course.status);
    final progress = _progress(course.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: softShadow(blur: 10),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icône type fichier
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _fileIcon(course.originalFilename),
                      color: statusColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.title,
                          style: labelMd.copyWith(fontSize: 15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (course.originalFilename.isNotEmpty)
                          Text(
                            course.originalFilename,
                            style: caption.copyWith(
                                color: AppColors.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Badge statut
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: statusColor.withOpacity(.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 12, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          _statusLabel(course.status),
                          style: caption.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Barre de progression ─────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _progressLabel(course),
                        style: caption.copyWith(
                            color: AppColors.onSurfaceVariant),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: caption.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.outlineVariant.withOpacity(.3),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                ],
              ),
            ),

            // ── Résumé court ─────────────────────────
            if (course.shortSummary.isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  course.shortSummary,
                  style: caption.copyWith(
                      color: AppColors.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],

            // ── Stats ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  _StatChip(
                    icon: Icons.key,
                    label: '${course.keyPoints.length} points',
                  ),
                  const SizedBox(width: 8),
                  _StatChip(
                    icon: Icons.style,
                    label: '${course.flashcards.length} flashcards',
                  ),
                  if (course.createdAt != null) ...[
                    const SizedBox(width: 8),
                    _StatChip(
                      icon: Icons.calendar_today,
                      label:
                          '${course.createdAt!.day}/${course.createdAt!.month}',
                    ),
                  ],
                ],
              ),
            ),

            // ── Actions ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                children: [
                  // Voir le détail
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.visibility_outlined,
                      label: 'Détail',
                      onTap: onTap,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Résumé IA
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.auto_awesome,
                      label: 'Résumé IA',
                      onTap: onSummary,
                      color: const Color(0xFF7C3AED),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Générer quiz
                  Expanded(
                    child: _ActionBtn(
                      icon: Icons.quiz,
                      label: 'Quiz',
                      onTap: onQuiz,
                      color: const Color(0xFF0D9488),
                      filled: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ready':
        return const Color(0xFF0D9488);
      case 'partial':
        return Colors.orange;
      case 'processing':
        return AppColors.secondary;
      case 'failed':
        return AppColors.error;
      default:
        return AppColors.outlineVariant;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'ready':
        return Icons.check_circle;
      case 'partial':
        return Icons.warning_amber;
      case 'processing':
        return Icons.hourglass_top;
      case 'failed':
        return Icons.error_outline;
      default:
        return Icons.upload_file;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ready':
        return 'Prêt';
      case 'partial':
        return 'Partiel';
      case 'processing':
        return 'En cours';
      case 'failed':
        return 'Échec';
      default:
        return 'Importé';
    }
  }

  double _progress(String status) {
    switch (status) {
      case 'ready':
        return 1.0;
      case 'partial':
        return 0.75;
      case 'processing':
        return 0.45;
      case 'failed':
        return 0.1;
      default:
        return 0.05;
    }
  }

  String _progressLabel(Course course) {
    if (course.keyPoints.isNotEmpty) {
      return '${course.keyPoints.length} points clés extraits';
    }
    switch (course.status) {
      case 'ready':
        return 'Analyse complète';
      case 'partial':
        return 'Analyse partielle';
      case 'processing':
        return 'Analyse en cours...';
      case 'failed':
        return 'Analyse échouée';
      default:
        return 'En attente d\'analyse';
    }
  }

  IconData _fileIcon(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }
}

// ── Chip stat ──────────────────────────────────────
class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: caption.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
}

// ── Bouton action ──────────────────────────────────
class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    this.filled = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: filled ? color : color.withOpacity(.08),
            borderRadius: BorderRadius.circular(12),
            border: filled
                ? null
                : Border.all(color: color.withOpacity(.25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: filled ? Colors.white : color),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: filled ? Colors.white : color,
                ),
              ),
            ],
          ),
        ),
      );
}

// ── États vides / erreur ───────────────────────────
class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.library_books,
                    size: 48, color: AppColors.secondary),
              ),
              const SizedBox(height: 20),
              Text('Bibliothèque vide', style: h2),
              const SizedBox(height: 8),
              Text(
                'Importe ton premier cours (PDF, DOCX, TXT)\npour que l\'IA génère un résumé et un quiz.',
                textAlign: TextAlign.center,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                text: 'Importer un cours',
                icon: Icons.upload_file,
                onTap: onAdd,
              ),
            ],
          ),
        ),
      );
}

class _NotAuthState extends StatelessWidget {
  const _NotAuthState({required this.onLogin});
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_open,
                  size: 56, color: AppColors.secondary),
              const SizedBox(height: 16),
              Text('Connexion requise', style: h2),
              const SizedBox(height: 8),
              Text(
                'Connecte-toi pour accéder à ta bibliothèque.',
                textAlign: TextAlign.center,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Se connecter',
                icon: Icons.login,
                onTap: onLogin,
              ),
            ],
          ),
        ),
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline,
                  size: 56, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Erreur de chargement', style: h2),
              const SizedBox(height: 8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                text: 'Réessayer',
                icon: Icons.refresh,
                onTap: onRetry,
              ),
            ],
          ),
        ),
      );
}
