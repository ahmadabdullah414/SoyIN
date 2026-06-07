import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _cloudinary = CloudinaryService();
  final _picker = ImagePicker();

  String _selectedCountry = 'Guatemala';
  String _participantType = 'new_participant';
  File? _photoFile;
  bool _obscure = true;
  bool _submitting = false;
  bool _googleLoading = false;

  late AnimationController _anim;
  late Animation<double> _fade;

  static const _countries = [
    'Guatemala', 'Mexico', 'Honduras', 'El Salvador', 'Costa Rica',
    'Colombia', 'Argentina', 'United States', 'Spain', 'Other',
  ];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fade = Tween(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked != null) setState(() => _photoFile = File(picked.path));
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final auth = context.read<AppAuthProvider>();
    final ok = await auth.signUpWithEmail(_emailCtrl.text, _passCtrl.text);
    if (!mounted) return;
    if (!ok) {
      setState(() => _submitting = false);
      if (auth.error != null) {
        showAppSnackBar(context, auth.error!, isError: true);
      }
      return;
    }
    final user = auth.firebaseUser;
    if (user == null) {
      setState(() => _submitting = false);
      return;
    }
    try {
      String? photoUrl;
      if (_photoFile != null) {
        photoUrl = await _cloudinary.uploadImage(_photoFile!);
      }
      final ok2 = await auth.completeProfile(
        name: _nameCtrl.text.trim(),
        country: _selectedCountry,
        photoUrl: photoUrl,
        participantType: _participantType,
      );
      if (!mounted) return;
      if (ok2) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else {
        showAppSnackBar(context, auth.error ?? 'Error al guardar el perfil.',
            isError: true);
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          e.toString().replaceAll('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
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
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AuthBackButton(
                          onTap: () => Navigator.pop(context)),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            AuthBrandHeader(scale: scale),
                            SizedBox(height: 8 * scale),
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
                              'Únete al reto y comienza a contar tus pasos.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12 * scale,
                                color: AppColors.authLabel,
                                fontFamily: 'Manrope',
                              ),
                            ),
                            SizedBox(height: 20 * scale),
                            _photoPicker(),
                            SizedBox(height: 20 * scale),
                            AuthLabeledField(
                              scale: scale,
                              label: 'Nombre completo',
                              child: TextFormField(
                                controller: _nameCtrl,
                                textCapitalization: TextCapitalization.words,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Manrope'),
                                cursorColor: AppColors.authLime,
                                decoration: authInputDecoration,
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Ingresa tu nombre.'
                                    : null,
                              ),
                            ),
                            SizedBox(height: 14 * scale),
                            AuthLabeledField(
                              scale: scale,
                              label: 'Correo electrónico',
                              child: TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Manrope'),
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
                            SizedBox(height: 14 * scale),
                            AuthLabeledField(
                              scale: scale,
                              label: 'Contraseña',
                              child: TextFormField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Manrope'),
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
                                  if (v == null || v.length < 6) {
                                    return 'Mínimo 6 caracteres.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            SizedBox(height: 14 * scale),
                            AuthLabeledField(
                              scale: scale,
                              label: 'País',
                              child: DropdownButtonFormField<String>(
                                value: _selectedCountry,
                                dropdownColor: AppColors.authInputBg,
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Manrope'),
                                decoration: authInputDecoration,
                                items: _countries
                                    .map((c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedCountry = v!),
                              ),
                            ),
                            SizedBox(height: 16 * scale),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Tipo de participante',
                                style: TextStyle(
                                  fontSize: 12 * scale,
                                  color: AppColors.authLabel,
                                  fontFamily: 'Manrope',
                                ),
                              ),
                            ),
                            SizedBox(height: 8 * scale),
                            _participantCard(
                              type: 'current_patient',
                              title: 'Paciente actual',
                              subtitle: 'Ya soy paciente de la clínica',
                            ),
                            SizedBox(height: 8 * scale),
                            _participantCard(
                              type: 'new_participant',
                              title: 'Nuevo participante',
                              subtitle: 'Quiero unirme al reto',
                            ),
                            SizedBox(height: 20 * scale),
                            PrimaryButton(
                              label: 'Crear cuenta',
                              isLoading: _submitting || auth.isLoading,
                              onPressed: _submitting ? null : _signup,
                              backgroundColor: AppColors.authLime,
                            ),
                            SizedBox(height: 12 * scale),
                            authDividerText('o regístrate con'),
                            SizedBox(height: 10 * scale),
                            AuthSocialButtonsColumn(
                              googleOnly: true,
                              googleLoading: _googleLoading,
                              onGoogle: auth.isLoading ? null : _googleSignIn,
                            ),
                            SizedBox(height: 8 * scale),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  '¿Ya tienes cuenta? ',
                                  style: TextStyle(
                                    color: AppColors.authLabel,
                                    fontSize: 14,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: const Text(
                                    'Iniciar sesión',
                                    style: TextStyle(
                                      color: AppColors.authLime,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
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

  Widget _photoPicker() {
    return GestureDetector(
      onTap: _pickPhoto,
      child: SizedBox(
        width: 100,
        height: 100,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.bgCard,
                border: Border.all(color: AppColors.authInputBorder, width: 2),
              ),
              child: _photoFile != null
                  ? ClipOval(
                      child: Image.file(_photoFile!, fit: BoxFit.cover))
                  : const Icon(Icons.person_outline_rounded,
                      size: 48, color: AppColors.authLabel),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.authLime,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.authBg, width: 2),
                ),
                child: const Icon(Icons.add, color: AppColors.bgDark, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _participantCard({
    required String type,
    required String title,
    required String subtitle,
  }) {
    final selected = _participantType == type;
    return GestureDetector(
      onTap: () => setState(() => _participantType = type),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.authInputBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.authLime : AppColors.authInputBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? AppColors.authLime : AppColors.textMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.authLabel,
                      fontFamily: 'Manrope',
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
}
