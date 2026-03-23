import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isCreatingAccount = false;
  bool _isLoading = false;
  String? _errorMessage;

  void _showAuthError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    final loc = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      final message = loc.translate('authFieldRequired');
      setState(() => _errorMessage = message);
      _showAuthError(message);
      return;
    }
    if (_isCreatingAccount && password.length < 6) {
      final message = loc.translate('passwordTooShort');
      setState(() => _errorMessage = message);
      _showAuthError(message);
      return;
    }
    setState(() {
      _isLoading = true;
        _errorMessage = null;
    });
    try {
      final authService = ref.read(authServiceProvider);
      final accountExists = await authService.emailAccountExists(email);
      if (_isCreatingAccount) {
        if (accountExists) {
          await authService.signInWithEmail(email, password);
        } else {
          await authService.createUserWithEmail(email, password);
        }
      } else {
        if (accountExists) {
          await authService.signInWithEmail(email, password);
        } else {
          await authService.createUserWithEmail(email, password);
        }
      }
    } on AppException catch (error) {
      final message = switch (error.code) {
        'operation-not-allowed' =>
          'Email/sifre qeydiyyati Firebase-de aktiv deyil. Firebase Console -> Authentication -> Sign-in method -> Email/Password bolmesini aktiv et.',
        'invalid-credential' when !_isCreatingAccount =>
          'Bu email ucun hesab varsa sifre yanlisdir. Hesab yoxdursa eyni melumatla yeni hesab yaradildi veya yaradilir.',
        _ => error.message,
      };
      setState(() {
        _errorMessage = message;
      });
      _showAuthError(message);
    } catch (error) {
      final message = '${loc.translate('errorPrefix')} ${appErrorMessage(error)}';
      setState(() {
        _errorMessage = message;
      });
      _showAuthError(message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } on AppException catch (error) {
      final message = error.message;
      setState(() => _errorMessage = message);
      _showAuthError(message);
    } catch (error) {
      final message = appErrorMessage(
        error,
        fallback: 'Apple girisi mumkun olmadi. Firebase ve Apple ayarlarini yoxlayin.',
      );
      setState(() => _errorMessage = message);
      _showAuthError(message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithApple() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithApple();
    } on AppException catch (error) {
      final message = error.message;
      setState(() => _errorMessage = message);
      _showAuthError(message);
    } catch (error) {
      final message = appErrorMessage(error);
      setState(() => _errorMessage = message);
      _showAuthError(message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleAccountMode() {
    setState(() => _isCreatingAccount = !_isCreatingAccount);
  }

  InputDecoration _authFieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFF181512),
      labelStyle: const TextStyle(
        color: Color(0xFFD1C19B),
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: const TextStyle(
        color: AppDesignSystem.primary,
        fontWeight: FontWeight.w700,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF5E4B29)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppDesignSystem.primary, width: 1.4),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF5E4B29)),
      ),
    );
  }

  Widget _buildSocialButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
    Color? textColor,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isLoading ? null : onPressed,
        icon: Icon(icon, color: textColor),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: textColor,
          side: BorderSide(color: color ?? AppDesignSystem.neutral),
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('loginTitle'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.large,
            AppSpacing.large,
            AppSpacing.large,
            AppSpacing.large + MediaQuery.of(context).viewInsets.bottom,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 420,
              child: Container(
                    decoration: BoxDecoration(
                      color: AppDesignSystem.loginSurface,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(color: AppDesignSystem.loginBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: AppDesignSystem.shadowSoft,
                          blurRadius: 28,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage(
                                'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
                              ),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                AppDesignSystem.overlayStrong,
                                BlendMode.darken,
                              ),
                            ),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(32),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loc.translate('loginTitle'),
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: AppDesignSystem.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                loc.translate('loginSubtitle'),
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                style: const TextStyle(color: Color(0xFFF7EBCB)),
                                cursorColor: AppDesignSystem.primary,
                                decoration: _authFieldDecoration(
                                  loc.translate('emailFieldLabel'),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.medium),
                              TextField(
                                controller: _passwordController,
                                obscureText: true,
                                onSubmitted: (_) {
                                  if (!_isLoading) {
                                    _submitEmail();
                                  }
                                },
                                style: const TextStyle(color: Color(0xFFF7EBCB)),
                                cursorColor: AppDesignSystem.primary,
                                decoration: _authFieldDecoration(
                                  loc.translate('passwordFieldLabel'),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.medium),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _isCreatingAccount
                                      ? AppDesignSystem.primary.withValues(alpha: 0.14)
                                      : AppDesignSystem.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _isCreatingAccount
                                        ? AppDesignSystem.primary
                                        : AppDesignSystem.borderSoft,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppDesignSystem.primary.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.person_add_alt_1_outlined,
                                        color: AppDesignSystem.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            loc.translate('createAccountButton'),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _isCreatingAccount
                                                ? 'Qeydiyyat rejimi aktivdir.'
                                                : 'Yeni istifadəçisinizsə hesab yaratma rejiminə keçin.',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: Colors.white.withValues(
                                                    alpha: 0.72,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _isLoading || _isCreatingAccount
                                            ? null
                                            : _toggleAccountMode,
                                        child: const Text('Hesab yarat'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.large),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _submitEmail,
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(56),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          _isCreatingAccount
                                              ? loc.translate('createAccountButton')
                                              : loc.translate('emailSignInButton'),
                                        ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.small),
                              SizedBox(
                                width: double.infinity,
                                child: TextButton(
                                  onPressed: _isLoading ? null : _toggleAccountMode,
                                  child: Text(
                                    _isCreatingAccount
                                        ? loc.translate('authToggleToSignIn')
                                        : loc.translate('authToggleToSignUp'),
                                  ),
                                ),
                              ),
                              if (_errorMessage != null)
                                Container(
                                  margin: const EdgeInsets.only(top: AppSpacing.small),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.dangerSurface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: AppDesignSystem.dangerBorder),
                                  ),
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      color: AppStatusColors.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.large),
                              Text(
                                loc.translate('loginOrContinue'),
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Google və ya Apple ilə ilk girişdə hesab avtomatik yaradılır.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Colors.white.withValues(alpha: 0.72),
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.small),
                              _buildSocialButton(
                                label: loc.translate('googleSignInButton'),
                                icon: Icons.g_mobiledata,
                                textColor: Colors.redAccent,
                                onPressed: _signInWithGoogle,
                              ),
                              const SizedBox(height: AppSpacing.small),
                              _buildSocialButton(
                                label: loc.translate('appleSignInButton'),
                                icon: Icons.apple,
                                onPressed: _signInWithApple,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
    );
  }
}

