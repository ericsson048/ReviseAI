// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';
import 'package:reviseai_live/services/api_service.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key});

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <_TutorMessage>[];
  Course? _course;
  bool _loading = true;
  bool _sending = false;

  // Suggested questions for new users
  static const _suggestions = [
    'Quels sont les points clés de ce cours ?',
    'Explique-moi le concept principal',
    'Donne-moi un exemple concret',
    'Fais-moi un résumé en 3 points',
    'Quelles questions pourraient tomber à l\'examen ?',
  ];

  @override
  void initState() {
    super.initState();
    _loadCourse();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCourse() async {
    if (!ApiService.instance.isAuthenticated) {
      setState(() => _loading = false);
      return;
    }
    try {
      final courses = await ApiService.instance.listCourses();
      if (!mounted) return;
      final course = courses.isEmpty ? null : courses.first;
      setState(() {
        _course = course;
        _loading = false;
        if (course != null) {
          _messages.add(_TutorMessage.ai(
            '👋 Bonjour ! Je suis ton tuteur IA.\n\n'
            'Je suis prêt à répondre à tes questions sur **"${course.title}"**.\n\n'
            'Tu peux me demander des explications, des résumés ou des exemples. '
            'Utilise les suggestions ci-dessous ou pose ta propre question !',
          ));
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() => _loading = false);
        AppFeedback.error(
            context, 'Impossible de charger les cours du tuteur.\n$error');
      }
    }
  }

  Future<void> _send([String? text]) async {
    final message = (text ?? _controller.text).trim();
    final course = _course;
    if (message.isEmpty || course == null || _sending) return;
    setState(() {
      _messages.add(_TutorMessage.user(message));
      _controller.clear();
      _sending = true;
    });
    _scrollToBottom();
    try {
      final answer = await ApiService.instance.chatWithCourse(
        courseId: course.id,
        question: message,
      );
      if (!mounted) return;
      setState(() => _messages.add(_TutorMessage.ai(
            answer.isEmpty
                ? 'Je n\'ai pas encore de réponse pour ce cours. Essaie de reformuler ta question.'
                : answer,
          )));
    } on ApiException catch (error) {
      if (mounted) {
        AppFeedback.error(context, error.message);
        setState(() => _messages.add(_TutorMessage.ai(error.message)));
      }
    } catch (error) {
      if (mounted) {
        AppFeedback.error(
            context, 'Le tuteur IA ne peut pas répondre pour le moment.');
        setState(() => _messages.add(const _TutorMessage.ai(
              '⚠️ Je ne peux pas répondre pour le moment. Vérifie ta connexion et réessaie.',
            )));
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppShell(
      active: AppTab.tutor,
      appBar: AppTopBar(
        title: l10n.aiTutor,
        subtitle: _course?.title ?? 'Tuteur IA',
        showAvatar: true,
        avatarUrl: Assets.tutor,
      ),
      child: Stack(
        children: [
          ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 200),
            children: [
              // ── Date ──────────────────────────────
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatDate(DateTime.now()),
                    style: caption.copyWith(
                        color: AppColors.onSurfaceVariant),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Loading ────────────────────────────
              if (_loading)
                const Center(child: CircularProgressIndicator())

              // ── Not authenticated ──────────────────
              else if (!ApiService.instance.isAuthenticated)
                _TutorEmpty(
                  icon: Icons.lock_open,
                  text: 'Connecte-toi pour discuter avec le tuteur IA sur tes cours.',
                  action: 'Se connecter',
                  onTap: () => Navigator.of(context).pushNamed('/login'),
                )

              // ── No course ──────────────────────────
              else if (_course == null)
                _TutorEmpty(
                  icon: Icons.upload_file,
                  text: 'Importe un cours pour activer le tuteur IA.\nIl pourra répondre à toutes tes questions !',
                  action: 'Importer un cours',
                  onTap: () =>
                      Navigator.of(context).pushNamed('/upload-course'),
                )

              // ── Messages ───────────────────────────
              else ...[
                for (final message in _messages) _ChatBubble(message),

                // Typing indicator
                if (_sending)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xfff1f5f9)),
                        boxShadow: softShadow(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoadingDots(),
                          const SizedBox(width: 8),
                          Text(
                            'Le tuteur réfléchit...',
                            style: caption.copyWith(
                                color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Suggestions (only when no messages from user yet)
                if (_messages.length <= 1 && !_sending) ...[
                  const SizedBox(height: 8),
                  Text(
                    '💡 Suggestions de questions :',
                    style: caption.copyWith(
                        color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _suggestions
                        .map((s) => _SuggestionChip(
                              text: s,
                              onTap: () => _send(s),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ],
          ),

          // ── Input bar ──────────────────────────────
          Positioned(
            left: 20,
            right: 20,
            bottom: 90,
            child: _ChatInput(
              controller: _controller,
              enabled: _course != null && !_sending,
              hint: _course == null
                  ? 'Importe un cours pour commencer...'
                  : 'Pose ta question ici...',
              onSend: _send,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'jun',
      'jul', 'aoû', 'sep', 'oct', 'nov', 'déc'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

// ── Suggestion chip ────────────────────────────────
class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Text(
            text,
            style: caption.copyWith(color: AppColors.secondary),
          ),
        ),
      );
}

// ── Tutor message model ────────────────────────────
class _TutorMessage {
  const _TutorMessage({required this.text, required this.user});
  const _TutorMessage.ai(String text) : this(text: text, user: false);
  const _TutorMessage.user(String text) : this(text: text, user: true);

  final String text;
  final bool user;
}

// ── Empty state ────────────────────────────────────
class _TutorEmpty extends StatelessWidget {
  const _TutorEmpty({
    required this.icon,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: cardDecoration(radius: 20),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.secondary, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            text,
            textAlign: TextAlign.center,
            style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          PrimaryButton(text: action, onTap: onTap),
        ]),
      );
}

// ── Chat bubble ────────────────────────────────────
class _ChatBubble extends StatelessWidget {
  const _ChatBubble(this.message);
  final _TutorMessage message;

  @override
  Widget build(BuildContext context) => Align(
        alignment:
            message.user ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          constraints: const BoxConstraints(maxWidth: 650),
          decoration: BoxDecoration(
            color: message.user
                ? AppColors.primaryContainer
                : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(message.user ? 20 : 4),
              bottomRight: Radius.circular(message.user ? 4 : 20),
            ),
            border: message.user
                ? null
                : Border.all(color: const Color(0xfff1f5f9)),
            boxShadow: softShadow(),
          ),
          child: Text(
            message.text,
            style: bodyMd.copyWith(
              color: message.user
                  ? Colors.white
                  : AppColors.onSurface,
            ),
          ),
        ),
      );
}

// ── Chat input ─────────────────────────────────────
class _ChatInput extends StatelessWidget {
  const _ChatInput({
    required this.controller,
    required this.enabled,
    required this.hint,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final String hint;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: cardDecoration(radius: 16),
            child: TextField(
              controller: controller,
              enabled: enabled,
              onSubmitted: (_) => onSend(),
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: bodyMd.copyWith(
                    color: AppColors.outlineVariant),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: enabled ? onSend : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: enabled
                  ? const LinearGradient(
                      colors: [Colors.teal, Colors.blue])
                  : null,
              color: enabled ? null : AppColors.outlineVariant,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.send, color: Colors.white),
          ),
        ),
      ]);
}
