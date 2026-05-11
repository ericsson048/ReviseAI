// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

class JoinQuizScreen extends StatefulWidget {
  const JoinQuizScreen({super.key});

  @override
  State<JoinQuizScreen> createState() => _JoinQuizScreenState();
}

class _JoinQuizScreenState extends State<JoinQuizScreen> {
  final _codeController = TextEditingController();
  bool _joining = false;
  String? _codeError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = _codeController.text.replaceAll(' ', '').trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _codeError = 'Entre le code fourni par ton professeur');
      return;
    }
    if (code.length < 4) {
      setState(() => _codeError = 'Le code doit contenir au moins 4 caractères');
      return;
    }
    if (!ApiService.instance.isAuthenticated) {
      Navigator.of(context).pushNamed('/login');
      return;
    }
    setState(() {
      _joining = true;
      _codeError = null;
    });
    try {
      await ApiService.instance.joinLiveSession(
        code: code,
        displayName:
            ApiService.instance.currentUser?.displayName ?? 'Étudiant',
      );
      if (!mounted) return;
      AppFeedback.success(context, '✅ Session rejointe avec succès !');
      Navigator.of(context).pushNamed('/live-quiz', arguments: code);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _codeError = 'Code invalide ou session terminée. Vérifie le code.');
        AppFeedback.error(context, error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _codeError = 'Impossible de rejoindre. Vérifie ta connexion internet.');
        AppFeedback.error(context, 'Impossible de rejoindre cette session.');
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      active: AppTab.live,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 112),
        children: [
          // ── Header ──────────────────────────────
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.secondary, AppColors.primaryContainer],
                ),
                shape: BoxShape.circle,
                boxShadow: softShadow(blur: 16),
              ),
              child: const Icon(Icons.sensors, color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Rejoindre un Quiz en direct',
            textAlign: TextAlign.center,
            style: h1.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 10),
          Text(
            'Ton professeur t\'a donné un code de session.\nEntre-le ci-dessous pour rejoindre.',
            textAlign: TextAlign.center,
            style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 32),

          // ── Code input ───────────────────────────
          Container(
            padding: const EdgeInsets.all(24),
            decoration: cardDecoration(radius: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.vpn_key, color: AppColors.secondary, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Code de session',
                    style: labelMd.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ]),
                const SizedBox(height: 12),
                TextField(
                  controller: _codeController,
                  maxLength: 8,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  style: h1.copyWith(fontSize: 36, letterSpacing: 8),
                  onChanged: (_) {
                    if (_codeError != null) {
                      setState(() => _codeError = null);
                    }
                  },
                  onSubmitted: (_) => _join(),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'ABC123',
                    hintStyle: h1.copyWith(
                      fontSize: 36,
                      letterSpacing: 8,
                      color: AppColors.outlineVariant,
                    ),
                    errorText: _codeError,
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: AppColors.secondary, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.error, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '💡 Le code est fourni par ton professeur (ex: ABC123)',
                  style: caption.copyWith(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Join button ──────────────────────────
          PrimaryButton(
            text: _joining ? 'Connexion en cours...' : '🚀 Rejoindre la session',
            icon: _joining ? null : Icons.rocket_launch,
            onTap: _joining ? null : _join,
          ),

          // ── Not logged in hint ───────────────────
          if (!ApiService.instance.isAuthenticated) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    color: AppColors.secondary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tu dois être connecté pour rejoindre une session.',
                    style: caption.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed('/login'),
                  child: const Text('Se connecter'),
                ),
              ]),
            ),
          ],

          // ── Recent sessions ──────────────────────
          const SizedBox(height: 40),
          Row(children: [
            const Icon(Icons.history, color: AppColors.secondary, size: 18),
            const SizedBox(width: 8),
            Text(
              'Sessions récentes',
              style: h3.copyWith(color: AppColors.primary),
            ),
          ]),
          const SizedBox(height: 16),
          const _RecentLiveSessions(),
        ],
      ),
    );
  }
}

class _RecentLiveSessions extends StatelessWidget {
  const _RecentLiveSessions();

  @override
  Widget build(BuildContext context) {
    if (!ApiService.instance.isAuthenticated) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: cardDecoration(),
        child: Column(children: [
          const Icon(Icons.lock_open, color: AppColors.secondary, size: 32),
          const SizedBox(height: 10),
          Text(
            'Connecte-toi pour voir tes sessions récentes',
            textAlign: TextAlign.center,
            style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ]),
      );
    }
    return FutureBuilder<List<LiveSession>>(
      future: ApiService.instance.listLiveSessions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final sessions = snapshot.data ?? const [];
        if (sessions.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: cardDecoration(),
            child: Column(children: [
              const Icon(Icons.event_busy,
                  color: AppColors.outlineVariant, size: 36),
              const SizedBox(height: 10),
              Text(
                'Aucune session récente',
                style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                'Les sessions auxquelles tu participes apparaîtront ici.',
                textAlign: TextAlign.center,
                style: caption.copyWith(color: AppColors.outlineVariant),
              ),
            ]),
          );
        }
        return Column(
          children: [
            for (final session in sessions.take(3))
              GestureDetector(
                onTap: () => Navigator.of(context)
                    .pushNamed('/live-quiz', arguments: session.code),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SimpleListTile(
                    icon: Icons.sensors,
                    title: session.quiz?.title ?? 'Session en direct',
                    subtitle:
                        'Code : ${session.code}  •  Statut : ${_statusLabel(session.status)}',
                    trailing: Icons.chevron_right,
                    trailingColor: AppColors.secondary,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'active':
        return '🟢 En cours';
      case 'waiting':
        return '🟡 En attente';
      case 'ended':
        return '🔴 Terminée';
      default:
        return status;
    }
  }
}
