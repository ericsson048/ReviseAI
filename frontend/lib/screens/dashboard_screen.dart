// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = ApiService.instance.currentUser;
    return AppShell(
      active: AppTab.home,
      appBar: AppTopBar(
        showAvatar: true,
        avatarUrl: user?.avatarUrl.isNotEmpty == true ? user!.avatarUrl : Assets.profile,
        subtitle: user == null ? null : user.role,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.of(context).pushNamed('/upload-course'),
        icon: const Icon(Icons.upload_file),
        label: const Text('Ajouter un cours'),
        tooltip: 'Importer un nouveau cours PDF ou DOCX',
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: [
          // ── Greeting ──────────────────────────────
          Text(
            'Bonjour, ${user?.displayName ?? 'Étudiant'} 👋',
            style: h1,
          ),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
              child: Text(
                'Prêt à réviser aujourd\'hui ?',
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ),
            const StatusPill(text: 'En direct'),
          ]),

          // ── Stats bar ─────────────────────────────
          if (user != null) ...[
            const SizedBox(height: 20),
            _StatsBar(user: user),
          ],

          // ── Quick guide for new users ─────────────
          if (user != null && user.xpPoints == 0) ...[
            const SizedBox(height: 24),
            _WelcomeBanner(),
          ],

          // ── Profile card ──────────────────────────
          if (user != null) ...[
            const SizedBox(height: 24),
            _ProfileCard(user: user),
          ],

          // ── Main actions ──────────────────────────
          const SizedBox(height: 32),
          _HeroAction(
            onTap: () => Navigator.of(context).pushNamed('/join-quiz'),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _SmallAction(
                icon: Icons.downhill_skiing,
                title: 'Jeu Snowboard',
                subtitle: 'Réponds en descendant la piste',
                badge: 'NOUVEAU',
                onTap: () => Navigator.of(context).pushNamed('/snowboard-quizzes'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _SmallAction(
                icon: Icons.library_books,
                title: 'Mes Cours',
                subtitle: 'Accéder à mes documents',
                onTap: () => Navigator.of(context).pushNamed('/library'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _SmallAction(
                icon: Icons.quiz,
                title: 'Créer un Quiz',
                subtitle: 'Générer depuis un cours',
                onTap: () => Navigator.of(context).pushNamed('/upload-course'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _SmallAction(
                icon: Icons.smart_toy,
                title: 'Tuteur IA',
                subtitle: 'Poser une question',
                onTap: () => Navigator.of(context).pushNamed('/ai-chat-tutor'),
              ),
            ),
          ]),

          // ── Recent courses ────────────────────────
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed('/library'),
            child: const SectionTitle(
              title: 'Cours récents',
              action: 'Voir tout →',
              icon: Icons.menu_book,
            ),
          ),
          const SizedBox(height: 16),
          const _RecentCourses(),
        ],
      ),
    );
  }
}

// ── Welcome banner for new users ──────────────────
class _WelcomeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🎉 Bienvenue sur ReviseAI Live !',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pour commencer :\n'
            '1️⃣  Importe un cours (PDF, DOCX)\n'
            '2️⃣  L\'IA génère un quiz automatiquement\n'
            '3️⃣  Joue en direct ou en solo !',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed('/upload-course'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Commencer maintenant →',
                style: TextStyle(
                  color: Color(0xFF0D9488),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats bar ──────────────────────────────────────
class _StatsBar extends StatelessWidget {
  const _StatsBar({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Stat(
            icon: Icons.local_fire_department,
            label: 'Jours consécutifs',
            value: '${user.streakDays}',
            color: Colors.orange,
          ),
          Container(width: 1, height: 40, color: Colors.white24),
          _Stat(
            icon: Icons.stars,
            label: 'Points XP',
            value: '${user.xpPoints}',
            color: Colors.amber,
          ),
          Container(width: 1, height: 40, color: Colors.white24),
          _Stat(
            icon: Icons.badge,
            label: 'Rôle',
            value: user.role.isEmpty ? 'Étudiant' : user.role,
            color: Colors.tealAccent,
          ),
        ],
      ),
    );
  }
}

// ── Hero action ────────────────────────────────────
class _HeroAction extends StatelessWidget {
  const _HeroAction({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 160,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.secondary, AppColors.primaryContainer],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: softShadow(blur: 16),
          ),
          child: Stack(children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bolt, color: Colors.white, size: 40),
                const Spacer(),
                Text(
                  'Rejoindre un Quiz en direct',
                  style: h3.copyWith(color: Colors.white),
                ),
                Text(
                  'Entre le code donné par ton professeur',
                  style: bodyMd.copyWith(color: Colors.white.withOpacity(.8)),
                ),
              ],
            ),
            Positioned(
              right: -18,
              bottom: -42,
              child: Icon(
                Icons.sensors,
                color: Colors.white.withOpacity(.10),
                size: 120,
              ),
            ),
          ]),
        ),
      );
}

// ── Profile card ───────────────────────────────────
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(radius: 20),
        child: Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: NetworkImage(
              user.avatarUrl.isNotEmpty ? user.avatarUrl : Assets.profile,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName,
                  style: h3.copyWith(color: AppColors.primary),
                ),
                Text(
                  user.email.isEmpty ? user.username : user.email,
                  style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusPill(text: user.role.isEmpty ? 'Étudiant' : user.role),
        ]),
      );
}

// ── Recent courses ─────────────────────────────────
class _RecentCourses extends StatelessWidget {
  const _RecentCourses();

  @override
  Widget build(BuildContext context) {
    if (!ApiService.instance.isAuthenticated) {
      return _EmptyState(
        icon: Icons.lock_open,
        title: 'Connexion requise',
        text: 'Connecte-toi pour voir tes cours et commencer à réviser.',
        action: 'Se connecter',
        onTap: () => Navigator.of(context).pushNamed('/login'),
      );
    }
    return FutureBuilder<List<Course>>(
      future: ApiService.instance.listCourses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final courses = snapshot.data ?? const [];
        if (courses.isEmpty) {
          return _EmptyState(
            icon: Icons.upload_file,
            title: 'Aucun cours pour l\'instant',
            text: 'Importe ton premier cours (PDF, DOCX) pour que l\'IA génère un quiz.',
            action: 'Importer un cours',
            onTap: () => Navigator.of(context).pushNamed('/upload-course'),
          );
        }
        return Column(
          children: [
            for (final course in courses.take(3)) ...[
              CourseProgressTile(
                image: Assets.quantum,
                title: course.title,
                progress: course.status == 'ready' ? 1.0 : .35,
                onTap: () => Navigator.of(context).pushNamed(
                  '/course-detail',
                  arguments: course.id,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (courses.length > 3)
              GestureDetector(
                onTap: () => Navigator.of(context).pushNamed('/library'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Voir les ${courses.length - 3} autres cours',
                        style: labelMd.copyWith(color: AppColors.secondary),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward,
                          size: 16, color: AppColors.secondary),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Empty state ────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: cardDecoration(),
        child: Column(children: [
          Icon(icon, color: AppColors.secondary, size: 40),
          const SizedBox(height: 12),
          Text(title, style: h3.copyWith(color: AppColors.primary)),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          PrimaryButton(text: action, onTap: onTap),
        ]),
      );
}

// ── Small action card ──────────────────────────────
class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.secondary, size: 34),
                  if (badge != null) ...[
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(title, style: labelMd),
              Text(
                subtitle,
                style: caption.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
}

// ── Stat widget ────────────────────────────────────
class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(
          label.toUpperCase(),
          style: caption.copyWith(color: Colors.white70, fontSize: 9),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 4),
          Text(value, style: h2.copyWith(color: Colors.white)),
        ]),
      ]);
}
