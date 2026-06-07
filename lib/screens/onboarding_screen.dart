import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _cloudinary = CloudinaryService();
  final _picker = ImagePicker();

  String _selectedCountry = 'Mexico';
  File? _selectedImage;
  bool _uploadingImage = false;
  bool _saving = false;

  late AnimationController _anim;
  late Animation<double> _fade;

  static const _countries = [
    'Mexico',
    'United States',
    'Colombia',
    'Argentina',
    'Spain',
    'Venezuela',
    'Chile',
    'Peru',
    'Ecuador',
    'Guatemala',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = Tween(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();

    // Pre-fill name from Firebase display name
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AppAuthProvider>().firebaseUser;
      if (user?.displayName != null && user!.displayName!.isNotEmpty) {
        _nameCtrl.text = user.displayName!;
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedImage == null) return null;
    setState(() => _uploadingImage = true);
    try {
      final url = await _cloudinary.uploadImage(_selectedImage!);
      return url;
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          e.toString().replaceAll('Exception: ', ''),
          isError: true,
        );
      }
      return null;
    } finally {
      setState(() => _uploadingImage = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      String? photoUrl;
      if (_selectedImage != null) {
        photoUrl = await _uploadImage();
      }

      final auth = context.read<AppAuthProvider>();
      final ok = await auth.completeProfile(
        name: _nameCtrl.text.trim(),
        country: _selectedCountry,
        photoUrl: photoUrl,
      );

      if (!mounted) return;
      if (ok) {
        showAppSnackBar(
            context, 'Perfil creado. ¡Bienvenido al reto!');
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else {
        showAppSnackBar(
          context,
          auth.error ?? 'Error al guardar el perfil.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.4,
            colors: [Color(0xFF14304F), Color(0xFF0A1A2F), Color(0xFF07121F)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'Completa tu perfil',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Cuéntanos sobre ti para comenzar el reto',
                    style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontFamily: 'Manrope'),
                  ),
                  const SizedBox(height: 36),
                  // Photo picker
                  Center(child: _buildPhotoPicker()),
                  const SizedBox(height: 32),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // Name
                        TextFormField(
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope'),
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'El nombre es obligatorio.';
                            }
                            if (v.trim().length < 2) {
                              return 'El nombre es demasiado corto.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // Country
                        DropdownButtonFormField<String>(
                          value: _selectedCountry,
                          dropdownColor: AppColors.bgCard,
                          style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope'),
                          decoration: const InputDecoration(
                            labelText: 'País',
                            prefixIcon: Icon(Icons.flag_outlined),
                          ),
                          items: _countries.map((c) {
                            return DropdownMenuItem(
                                value: c,
                                child: Text(c,
                                    style: const TextStyle(
                                        fontFamily: 'Manrope')));
                          }).toList(),
                          onChanged: (v) =>
                              setState(() => _selectedCountry = v!),
                        ),
                        const SizedBox(height: 32),
                        PrimaryButton(
                          label: 'Comienza tu reto',
                          isLoading: _saving || _uploadingImage,
                          onPressed: _saving || _uploadingImage ? null : _save,
                          icon: Icons.arrow_forward_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.bgCard,
              border: Border.all(color: AppColors.lime, width: 2),
            ),
            child: _selectedImage != null
                ? ClipOval(
                    child: Image.file(_selectedImage!, fit: BoxFit.cover))
                : const Icon(Icons.person_outline,
                    size: 40, color: AppColors.textMuted),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt_rounded,
                  size: 16, color: AppColors.bgDark),
            ),
          ),
          if (_uploadingImage)
            const Positioned.fill(
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppColors.lime),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
