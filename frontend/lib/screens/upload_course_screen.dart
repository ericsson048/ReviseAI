// ignore_for_file: deprecated_member_use
import 'package:file_picker/file_picker.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';

class UploadCourseScreen extends StatefulWidget {
  const UploadCourseScreen({super.key});

  @override
  State<UploadCourseScreen> createState() => _UploadCourseScreenState();
}

class _UploadCourseScreenState extends State<UploadCourseScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  PlatformFile? _file;
  bool _uploading = false;
  int _uploadStep = 0; // 0=idle 1=uploading 2=analyzing

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _file = result.files.single;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text =
            _file!.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      }
    });
  }

  Future<void> _upload() async {
    final filePath = _file?.path;
    if (filePath == null) {
      AppFeedback.error(
          context, '📎 Sélectionne un fichier avant de continuer.');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      AppFeedback.error(context, '✏️ Donne un titre à ce cours.');
      return;
    }
    if (!ApiService.instance.isAuthenticated) {
      AppFeedback.error(
          context, '🔒 Connecte-toi avant d\'importer un cours.');
      return;
    }

    setState(() {
      _uploading = true;
      _uploadStep = 1;
    });

    try {
      // Simulate step progression
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) setState(() => _uploadStep = 2);

      final course = await ApiService.instance.createCourse(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        filePath: filePath,
      );
      if (!mounted) return;
      AppFeedback.success(
          context, '✅ Cours importé ! L\'IA analyse le contenu...');
      Navigator.of(context)
          .pushReplacementNamed('/ai-summary', arguments: course.id);
    } on ApiException catch (error) {
      if (mounted) AppFeedback.error(context, error.message);
    } catch (error) {
      if (mounted) AppFeedback.error(context, ApiService.connectionHelp);
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadStep = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    return AppShell(
      active: AppTab.library,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 104),
        children: [
          // ── Header ──────────────────────────────
          Text(
            'Importer un cours',
            textAlign: TextAlign.center,
            style: h1,
          ),
          const SizedBox(height: 10),
          Text(
            'Importe ton cours (PDF, DOCX, TXT) et l\'IA génère\nautomatiquement un quiz et un résumé.',
            textAlign: TextAlign.center,
            style: bodyLg.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 28),

          // ── Step indicator ───────────────────────
          _StepIndicator(currentStep: file == null ? 0 : 1),
          const SizedBox(height: 28),

          // ── Title field ──────────────────────────
          _Input(
            label: 'Titre du cours *',
            hint: 'ex: Microéconomie – Chapitre 4',
            controller: _titleController,
            prefixIcon: Icons.title,
          ),
          const SizedBox(height: 16),
          _Input(
            label: 'Description (optionnel)',
            hint: 'Brève description du contenu...',
            controller: _descriptionController,
            maxLines: 3,
            prefixIcon: Icons.notes,
          ),
          const SizedBox(height: 24),

          // ── File picker ──────────────────────────
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _uploading ? null : _pickFile,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 220,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: file == null
                      ? AppColors.outlineVariant
                      : AppColors.secondary,
                  width: file == null ? 2 : 2.5,
                  style: file == null ? BorderStyle.solid : BorderStyle.solid,
                ),
                boxShadow: softShadow(),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: file == null
                          ? AppColors.secondaryFixed
                          : AppColors.secondary.withOpacity(.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      file == null
                          ? Icons.cloud_upload_outlined
                          : Icons.check_circle,
                      color: file == null
                          ? AppColors.onSecondaryContainer
                          : AppColors.secondary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    file?.name ?? 'Appuie pour choisir un fichier',
                    textAlign: TextAlign.center,
                    style: h3.copyWith(
                      color: file == null
                          ? AppColors.onSurface
                          : AppColors.secondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    file == null
                        ? 'Formats acceptés : PDF, DOCX, DOC, TXT'
                        : '${((file.size) / (1024 * 1024)).toStringAsFixed(2)} Mo  •  Prêt à importer',
                    textAlign: TextAlign.center,
                    style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                  if (file == null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: const ShapeDecoration(
                        shape: StadiumBorder(),
                        color: AppColors.secondaryContainer,
                      ),
                      child: Text(
                        'Parcourir les fichiers',
                        style: labelMd.copyWith(
                            color: AppColors.onSecondaryContainer),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Upload progress ──────────────────────
          if (_uploading) ...[
            _UploadProgress(step: _uploadStep),
            const SizedBox(height: 16),
          ],

          // ── Upload button ────────────────────────
          PrimaryButton(
            text: _uploading
                ? (_uploadStep == 1 ? 'Envoi en cours...' : 'Analyse IA...')
                : 'Analyser avec l\'IA ✨',
            icon: _uploading ? null : Icons.auto_awesome,
            onTap: _uploading ? null : _upload,
          ),

          // ── How it works ─────────────────────────
          const SizedBox(height: 40),
          Text(
            'Comment ça marche ?',
            textAlign: TextAlign.center,
            style: labelMd.copyWith(
              color: AppColors.onSurfaceVariant,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: const [
              _NextStep(
                icon: Icons.upload_file,
                step: '1',
                title: 'Tu importes',
                body: 'Ton fichier PDF ou DOCX est envoyé en sécurité.',
              ),
              _NextStep(
                icon: Icons.psychology,
                step: '2',
                title: 'L\'IA analyse',
                body: 'Les concepts clés et définitions sont extraits.',
              ),
              _NextStep(
                icon: Icons.quiz,
                step: '3',
                title: 'Quiz généré',
                body: 'Des questions sont créées automatiquement.',
              ),
              _NextStep(
                icon: Icons.rocket_launch,
                step: '4',
                title: 'Prêt à jouer !',
                body: 'Lance une session en direct avec tes camarades.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Step indicator ─────────────────────────────────
class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep});
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Step(
          number: '1',
          label: 'Fichier',
          active: currentStep >= 0,
          done: currentStep >= 1,
        ),
        Expanded(
          child: Container(
            height: 2,
            color: currentStep >= 1
                ? AppColors.secondary
                : AppColors.outlineVariant,
          ),
        ),
        _Step(
          number: '2',
          label: 'Infos',
          active: currentStep >= 1,
          done: false,
        ),
        Expanded(
          child: Container(
            height: 2,
            color: AppColors.outlineVariant,
          ),
        ),
        _Step(
          number: '3',
          label: 'Analyse',
          active: false,
          done: false,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.label,
    required this.active,
    required this.done,
  });
  final String number;
  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: done || active ? AppColors.secondary : AppColors.outlineVariant,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: done
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : Text(
                    number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: caption.copyWith(
            color: active ? AppColors.secondary : AppColors.outlineVariant,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

// ── Upload progress ────────────────────────────────
class _UploadProgress extends StatelessWidget {
  const _UploadProgress({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withOpacity(.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              step == 1 ? 'Envoi du fichier...' : '🤖 L\'IA analyse ton cours...',
              style: labelMd.copyWith(color: AppColors.secondary),
            ),
          ]),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            backgroundColor: AppColors.outlineVariant.withOpacity(.3),
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppColors.secondary),
          ),
          const SizedBox(height: 8),
          Text(
            step == 1
                ? 'Ton fichier est en cours d\'envoi...'
                : 'Extraction des concepts clés et génération du quiz...',
            style: caption.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ── Input field ────────────────────────────────────
class _Input extends StatelessWidget {
  const _Input({
    required this.label,
    required this.hint,
    required this.controller,
    this.maxLines = 1,
    this.prefixIcon,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final int maxLines;
  final IconData? prefixIcon;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              label,
              style: labelMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: Colors.white,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: AppColors.outline, size: 20)
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.secondary, width: 2),
              ),
            ),
          ),
        ],
      );
}

// ── Next step card ─────────────────────────────────
class _NextStep extends StatelessWidget {
  const _NextStep({
    required this.icon,
    required this.step,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String step;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 160,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                Icon(icon, color: AppColors.secondary, size: 32),
                Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      step,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center, style: labelMd),
            const SizedBox(height: 4),
            Text(
              body,
              textAlign: TextAlign.center,
              style: caption.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ]),
        ),
      );
}
