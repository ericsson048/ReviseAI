// ignore_for_file: deprecated_member_use
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/services/api_service.dart';

// ─────────────────────────────────────────────────
//  LOGIN SCREEN
// ─────────────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _showPassword = false;
  String? _usernameError;
  String? _passwordError;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validate() {
    bool ok = true;
    setState(() {
      _usernameError = _usernameController.text.trim().isEmpty
          ? 'Entrez votre nom d\'utilisateur'
          : null;
      _passwordError = _passwordController.text.isEmpty
          ? 'Entrez votre mot de passe'
          : null;
    });
    if (_usernameError != null || _passwordError != null) ok = false;
    return ok;
  }

  Future<void> _login() async {
    if (!_validate()) return;
    setState(() => _loading = true);
    try {
      await ApiService.instance.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      AppFeedback.success(context, '✅ Connexion réussie. Bienvenue !');
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } on ApiException catch (error) {
      if (mounted) {
        AppFeedback.error(context, error.message);
        setState(() {
          _passwordError = 'Identifiants incorrects. Vérifiez votre mot de passe.';
        });
      }
    } catch (error) {
      if (mounted) AppFeedback.error(context, ApiService.connectionHelp);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(showLanguage: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  // Hero image
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const NetworkImageBox(Assets.loginHero),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  AppColors.primaryContainer.withOpacity(.75),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bon retour ! 👋',
                                  style: h2.copyWith(color: Colors.white),
                                ),
                                Text(
                                  'Connecte-toi pour accéder à tes cours',
                                  style: bodyMd.copyWith(
                                      color: Colors.white.withOpacity(.9)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Username field
                  _Field(
                    label: 'Nom d\'utilisateur',
                    hint: 'ex: jean.dupont',
                    controller: _usernameController,
                    errorText: _usernameError,
                    prefixIcon: Icons.person_outline,
                    onChanged: (_) {
                      if (_usernameError != null) {
                        setState(() => _usernameError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 20),

                  // Password field
                  _Field(
                    label: 'Mot de passe',
                    hint: '••••••••',
                    controller: _passwordController,
                    errorText: _passwordError,
                    prefixIcon: Icons.lock_outline,
                    obscure: !_showPassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: AppColors.outline,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                    onChanged: (_) {
                      if (_passwordError != null) {
                        setState(() => _passwordError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 8),

                  // Forgot password hint
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Contacte ton administrateur pour réinitialiser ton mot de passe.'),
                          ),
                        );
                      },
                      child: Text(
                        'Mot de passe oublié ?',
                        style: caption.copyWith(color: AppColors.secondary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Login button
                  PrimaryButton(
                    text: _loading ? 'Connexion en cours...' : 'Se connecter',
                    icon: _loading ? null : Icons.arrow_forward,
                    onTap: _loading ? null : _login,
                  ),
                  const SizedBox(height: 24),

                  // Divider
                  Row(children: [
                    const Expanded(
                        child: Divider(color: AppColors.outlineVariant)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'OU',
                        style: caption.copyWith(color: AppColors.outline),
                      ),
                    ),
                    const Expanded(
                        child: Divider(color: AppColors.outlineVariant)),
                  ]),
                  const SizedBox(height: 24),

                  // Register link
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/register'),
                    child: Text(
                      'Pas encore de compte ? Créer un compte →',
                      style: bodyMd.copyWith(color: AppColors.secondary),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'En continuant, vous acceptez les Conditions d\'utilisation\net la Politique de confidentialité de RéviseAI Live.',
                    textAlign: TextAlign.center,
                    style: caption.copyWith(color: AppColors.outline),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  REGISTER SCREEN
// ─────────────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _role = 'student';
  bool _loading = false;
  bool _showPassword = false;
  bool _showConfirm = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_usernameController.text.trim().isEmpty) {
      AppFeedback.error(context, 'Le nom d\'utilisateur est obligatoire.');
      return;
    }
    if (_passwordController.text.length < 6) {
      AppFeedback.error(
          context, 'Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      AppFeedback.error(context, 'Les mots de passe ne correspondent pas.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiService.instance.register(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        role: _role,
      );
      if (!mounted) return;
      AppFeedback.success(context, '🎉 Compte créé avec succès. Bienvenue !');
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } on ApiException catch (error) {
      if (mounted) AppFeedback.error(context, error.message);
    } catch (error) {
      if (mounted) AppFeedback.error(context, ApiService.connectionHelp);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: 'Créer un compte',
        showBack: true,
        onBack: () => Navigator.maybePop(context),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Rejoins ReviseAI Live',
                    textAlign: TextAlign.center,
                    style: h1.copyWith(color: AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Crée ton compte pour accéder aux quiz en direct et à l\'IA.',
                    textAlign: TextAlign.center,
                    style: bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),

                  // Role selection
                  Text(
                    'Je suis...',
                    style: labelMd.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: _RoleButton(
                        icon: Icons.school,
                        label: 'Étudiant',
                        description: 'Je veux réviser',
                        selected: _role == 'student',
                        onTap: () => setState(() => _role = 'student'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _RoleButton(
                        icon: Icons.cast_for_education,
                        label: 'Professeur',
                        description: 'Je crée des quiz',
                        selected: _role == 'teacher',
                        onTap: () => setState(() => _role = 'teacher'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  _Field(
                    label: 'Nom d\'utilisateur *',
                    hint: 'ex: jean.dupont',
                    controller: _usernameController,
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  _Field(
                    label: 'Email (optionnel)',
                    hint: 'jean@universite.fr',
                    controller: _emailController,
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: _Field(
                        label: 'Prénom',
                        hint: 'Jean',
                        controller: _firstNameController,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Field(
                        label: 'Nom',
                        hint: 'Dupont',
                        controller: _lastNameController,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _Field(
                    label: 'Mot de passe * (min. 6 caractères)',
                    hint: '••••••••',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline,
                    obscure: !_showPassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: AppColors.outline,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Field(
                    label: 'Confirmer le mot de passe *',
                    hint: '••••••••',
                    controller: _confirmPasswordController,
                    prefixIcon: Icons.lock_outline,
                    obscure: !_showConfirm,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showConfirm
                            ? Icons.visibility
                            : Icons.visibility_off,
                        color: AppColors.outline,
                      ),
                      onPressed: () =>
                          setState(() => _showConfirm = !_showConfirm),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: _loading ? 'Création du compte...' : 'Créer mon compte',
                    icon: _loading ? null : Icons.person_add,
                    onTap: _loading ? null : _register,
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: Text(
                      'Déjà un compte ? Se connecter',
                      style: bodyMd.copyWith(color: AppColors.secondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
//  SHARED WIDGETS
// ─────────────────────────────────────────────────
class _RoleButton extends StatelessWidget {
  const _RoleButton({
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected ? softShadow(blur: 8) : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? Colors.white : AppColors.secondary,
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: labelMd.copyWith(
                color: selected ? Colors.white : AppColors.onSurface,
              ),
            ),
            Text(
              description,
              style: caption.copyWith(
                color: selected
                    ? Colors.white.withOpacity(.75)
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.obscure = false,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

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
            obscureText: obscure,
            keyboardType: keyboardType,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              filled: true,
              fillColor: Colors.white,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: AppColors.outline, size: 20)
                  : null,
              suffixIcon: suffixIcon,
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
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.error, width: 1.5),
              ),
            ),
          ),
        ],
      );
}
