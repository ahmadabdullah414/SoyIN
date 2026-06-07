import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _googleLoading = false;

  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fade = Tween(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _slide = Tween(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
    context.read<AppAuthProvider>().addListener(_onAuthStatusChanged);
  }

  @override
  void dispose() {
    context.read<AppAuthProvider>().removeListener(_onAuthStatusChanged);
    _anim.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _onAuthStatusChanged() {
    if (!mounted) return;
    final auth = context.read<AppAuthProvider>();
    if (auth.isLoading) return;
    if (auth.status == AuthStatus.authenticated) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    } else if (auth.status == AuthStatus.needsOnboarding) {
      Navigator.pushNamedAndRemoveUntil(context, '/onboarding', (_) => false);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AppAuthProvider>();
    final ok = await auth.signInWithEmail(_emailCtrl.text, _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      await navigateAfterAuth(context, auth);
      _onAuthStatusChanged();
    } else if (auth.error != null) {
      showAppSnackBar(context, auth.error!, isError: true);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      showAppSnackBar(context, 'Ingresa tu correo primero.', isError: true);
      return;
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      showAppSnackBar(context, 'Formato de correo inválido.', isError: true);
      return;
    }
    final auth = context.read<AppAuthProvider>();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      showAppSnackBar(context, 'Correo de restablecimiento enviado.');
    } else {
      showAppSnackBar(context, auth.error ?? 'Error al enviar el correo.',
          isError: true);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _googleLoading = true);
    final auth = context.read<AppAuthProvider>();
    final ok = await auth.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (ok) {
      await navigateAfterAuth(context, auth);
    } else if (auth.error != null) {
      showAppSnackBar(context, auth.error!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final scale = authLayoutScale(context);

    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: AppColors.authBg,
        resizeToAvoidBottomInset: true,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.authBgTop, AppColors.authBg],
            ),
          ),
          child: SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: AuthScreenBody(
                  showBack: Navigator.canPop(context),
                  header: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AuthBrandHeader(scale: scale),
                      SizedBox(height: 12 * scale),
                      Text(
                        'Reto Mundialista IN',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20 * scale,
                          fontWeight: FontWeight.w800,
                          color: AppColors.authLime,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Text(
                        'Muévete, compite y transforma tu vida.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12 * scale,
                          color: AppColors.authLabel,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    ],
                  ),
                  form: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthLabeledField(
                          scale: scale,
                          label: 'Correo electrónico',
                          child: TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope',
                            ),
                            cursorColor: AppColors.authLime,
                            decoration: authInputDecoration,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Ingresa tu correo.';
                              }
                              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                  .hasMatch(v.trim())) {
                                return 'Correo inválido.';
                              }
                              return null;
                            },
                          ),
                        ),
                        AuthLabeledField(
                          scale: scale,
                          label: 'Contraseña',
                          child: TextFormField(
                            controller: _passCtrl,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _login(),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope',
                            ),
                            cursorColor: AppColors.authLime,
                            decoration: authInputDecoration.copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.authLabel,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Ingresa tu contraseña.';
                              }
                              return null;
                            },
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: auth.isLoading ? null : _forgotPassword,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.authLime,
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              '¿Olvidaste tu contraseña?',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        PrimaryButton(
                          label: 'Iniciar sesión',
                          onPressed: auth.isLoading ? null : _login,
                          isLoading: auth.isLoading,
                          backgroundColor: AppColors.authLime,
                        ),
                        authDividerText('o continúa con'),
                        AuthSocialButtonsColumn(
                          googleOnly: true,
                          googleLoading: _googleLoading,
                          onGoogle: auth.isLoading ? null : _googleSignIn,
                        ),
                      ],
                    ),
                  ),
                  footer: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '¿No tienes cuenta? ',
                        style: TextStyle(
                          color: AppColors.authLabel,
                          fontSize: 14,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, '/signup'),
                        child: const Text(
                          'Crear cuenta',
                          style: TextStyle(
                            color: AppColors.authLime,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
