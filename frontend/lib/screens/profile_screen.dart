// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = ApiService.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline,
                      size: 40, color: AppColors.secondary),
                ),
                const SizedBox(height: 20),
                Text('Connecte-toi pour voir ton profil', style: h2),
                const SizedBox(height: 8),
                Text(
                  'Accède à tes statistiques, ton historique et tes paramètres.',
                  textAlign: TextAlign.center,
                  style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 28),
                PrimaryButton(
                  text: 'Se connecter',
                  icon: Icons.login,
                  onTap: () => Navigator.of(context).pushNamed('/login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppShell(
      active: AppTab.profile,
      appBar: const AppTopBar(
        title: 'Mon Profil',
        showAvatar: true,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: [
          // ── Hero header ──────────────────────────
          _ProfileHero(user: user),
          const SizedBox(height: 24),

          // ── Stats ────────────────────────────────
          _StatsCard(user: user),
          const SizedBox(height: 24),

          // ── Personal info ─────────────────────────
          _SectionHeader(
            icon: Icons.person_outline,
            title: 'Informations personnelles',
          ),
          const SizedBox(height: 12),
          _InfoTile(
            icon: Icons.person,
            label: 'Nom d\'utilisateur',
            value: user.username,
          ),
          const SizedBox(height: 10),
          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Adresse email',
            value: user.email.isEmpty ? 'Non renseigné' : user.email,
          ),
          const SizedBox(height: 10),
          _InfoTile(
            icon: Icons.badge_outlined,
            label: 'Rôle',
            value: user.role.isEmpty ? 'Étudiant' : _roleLabel(user.role),
          ),
          const SizedBox(height: 28),

          // ── Quick actions ─────────────────────────
          _SectionHeader(
            icon: Icons.settings_outlined,
            title: 'Actions rapides',
          ),
          const SizedBox(height: 12),
          _ActionTile(
            icon: Icons.bar_chart,
            title: 'Mes Stats & Badges',
            subtitle: 'Historique, classement et achievements',
            color: Colors.amber.shade700,
            onTap: () => Navigator.of(context).pushNamed('/stats'),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.people_outline,
            title: 'Mes Amis',
            subtitle: 'Gérer tes amis et envoyer des demandes',
            color: const Color(0xFF7C3AED),
            onTap: () => Navigator.of(context).pushNamed('/friends'),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.downhill_skiing,
            title: 'Jeu Snowboard Quiz',
            subtitle: 'Jouer et apprendre en s\'amusant',
            color: const Color(0xFF1E88E5),
            onTap: () =>
                Navigator.of(context).pushNamed('/snowboard-quizzes'),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.upload_file,
            title: 'Importer un cours',
            subtitle: 'Ajouter un nouveau document',
            color: AppColors.secondary,
            onTap: () => Navigator.of(context).pushNamed('/upload-course'),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.library_books,
            title: 'Ma Bibliothèque',
            subtitle: 'Voir tous mes cours',
            color: const Color(0xFF1E88E5),
            onTap: () => Navigator.of(context).pushNamed('/library'),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.smart_toy_outlined,
            title: 'Tuteur IA',
            subtitle: 'Poser une question sur mes cours',
            color: const Color(0xFF7C3AED),
            onTap: () =>
                Navigator.of(context).pushNamed('/ai-chat-tutor'),
          ),
          const SizedBox(height: 28),

          // ── Logout ────────────────────────────────
          OutlinedButton.icon(
            onPressed: () => _showLogoutDialog(context),
            icon: const Icon(Icons.logout, color: AppColors.error),
            label: const Text(
              'Se déconnecter',
              style: TextStyle(color: AppColors.error),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: AppColors.error, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Version 1.0.0  •  ReviseAI Live',
            textAlign: TextAlign.center,
            style: caption.copyWith(color: AppColors.outlineVariant),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'teacher':
        return '👨‍🏫 Professeur';
      case 'student':
        return '🎓 Étudiant';
      case 'admin':
        return '⚙️ Administrateur';
      default:
        return role;
    }
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(children: [
          Icon(Icons.logout, color: AppColors.error),
          SizedBox(width: 10),
          Text('Se déconnecter ?'),
        ]),
        content: const Text(
          'Tu vas être déconnecté de ton compte. Tu pourras te reconnecter à tout moment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              ApiService.instance.logout();
              Navigator.of(context)
                ..pop()
                ..pushReplacementNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

// ── Profile hero ───────────────────────────────────
class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryContainer, AppColors.tertiaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundImage: NetworkImage(
                  user.avatarUrl.isNotEmpty ? user.avatarUrl : Assets.profile,
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.edit, color: Colors.white, size: 14),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            user.displayName,
            style: h2.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            user.email.isEmpty ? '@${user.username}' : user.email,
            style: bodyMd.copyWith(color: Colors.white.withOpacity(.8)),
          ),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white30),
            ),
            child: Text(
              user.role.isEmpty ? '🎓 Étudiant' : user.role,
              style: labelMd.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats card ─────────────────────────────────────
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.local_fire_department,
            value: '${user.streakDays}',
            label: 'Jours\nconsécutifs',
            color: Colors.orange,
          ),
          Container(width: 1, height: 48, color: AppColors.outlineVariant),
          _StatItem(
            icon: Icons.stars,
            value: '${user.xpPoints}',
            label: 'Points\nXP',
            color: Colors.amber,
          ),
          Container(width: 1, height: 48, color: AppColors.outlineVariant),
          _StatItem(
            icon: Icons.emoji_events,
            value: user.xpPoints >= 1000
                ? '🥇'
                : user.xpPoints >= 500
                    ? '🥈'
                    : '🥉',
            label: 'Niveau',
            color: AppColors.secondary,
            isEmoji: true,
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.isEmoji = false,
  });
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool isEmoji;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          isEmoji
              ? Text(value, style: const TextStyle(fontSize: 28))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    value,
                    style: h2.copyWith(color: AppColors.onSurface),
                  ),
                ]),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: caption.copyWith(
              color: AppColors.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      );
}

// ── Section header ─────────────────────────────────
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: AppColors.secondary, size: 18),
        const SizedBox(width: 8),
        Text(title, style: h3.copyWith(color: AppColors.primary)),
      ]);
}

// ── Info tile ──────────────────────────────────────
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 3),
                Text(value, style: bodyMd),
              ],
            ),
          ),
        ]),
      );
}

// ── Action tile ────────────────────────────────────
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: labelMd),
                  Text(
                    subtitle,
                    style: caption.copyWith(
                        color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: AppColors.outlineVariant),
          ]),
        ),
      );
}
