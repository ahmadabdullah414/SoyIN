import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/cloudinary_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mockup_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _cloudinary = CloudinaryService();
  final _fs = FirestoreService();
  final _picker = ImagePicker();

  String _selectedCountry = 'Mexico';
  File? _newImage;
  bool _editing = false;
  bool _saving = false;
  bool _uploadingImage = false;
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
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _startEdit(dynamic user) {
    _nameCtrl.text = user.name;
    _selectedCountry =
        _countries.contains(user.country) ? user.country : 'Mexico';
    setState(() => _editing = true);
  }

  void _cancelEdit() {
    _newImage = null;
    setState(() => _editing = false);
  }

  Future<void> _saveProfile([StateSetter? setSheetState]) async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AppAuthProvider>();
    final uid = auth.appUser?.uid;
    if (uid == null) return;

    void setAll(VoidCallback fn) {
      setState(fn);
      setSheetState?.call(fn);
    }

    setAll(() => _saving = true);
    try {
      String? photoUrl = auth.appUser?.photoUrl;

      if (_newImage != null) {
        setAll(() => _uploadingImage = true);
        photoUrl = await _cloudinary.uploadImage(_newImage!);
        setAll(() => _uploadingImage = false);
      }

      await _fs.updateUser(uid, {
        'name': _nameCtrl.text.trim(),
        'country': _selectedCountry,
        if (photoUrl != null) 'photoUrl': photoUrl,
      });

      if (!mounted) return;
      showAppSnackBar(context, 'Perfil actualizado correctamente.');
      if (Navigator.canPop(context)) Navigator.pop(context);
      setState(() {
        _editing = false;
        _newImage = null;
      });
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        e.toString().replaceAll('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted)
        setAll(() {
          _saving = false;
          _uploadingImage = false;
        });
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cerrar sesión',
            style:
                TextStyle(color: AppColors.textPrimary, fontFamily: 'Manrope')),
        content: const Text('¿Seguro que quieres cerrar sesión?',
            style: TextStyle(
                color: AppColors.textSecondary, fontFamily: 'Manrope')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await context.read<AppAuthProvider>().signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    final fs = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: user == null
          ? _buildLoadingOrRetry(auth)
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildAvatar(user),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.name,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                        fontFamily: 'Manrope',
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user.country.isEmpty ? '—' : user.country,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                        fontFamily: 'Manrope',
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        border:
                                            Border.all(color: AppColors.lime),
                                      ),
                                      child: Text(
                                        user.participantType == 'current_patient'
                                            ? 'Paciente actual'
                                            : 'Nuevo participante',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.lime,
                                          fontFamily: 'Manrope',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              ProfileQuickStat(
                                emoji: '🏆',
                                value: '${user.points}',
                                label: 'Puntos',
                              ),
                              const SizedBox(width: 8),
                              StreamBuilder(
                                stream: fs.watchStepsLeaderboard(user.uid),
                                builder: (context, snap) {
                                  final entries = snap.data ?? [];
                                  final idx = entries
                                      .indexWhere((e) => e.isCurrentUser);
                                  return ProfileQuickStat(
                                    emoji: '📈',
                                    value: idx >= 0 ? '#${idx + 1}' : '—',
                                    label: 'Clasificación',
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              ProfileQuickStat(
                                emoji: '🚶',
                                value: _formatK(user.totalSteps),
                                label: 'Pasos',
                              ),
                              const SizedBox(width: 8),
                              ProfileQuickStat(
                                emoji: '🔥',
                                value: '${user.dayStreak}',
                                label: 'Racha',
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          MockupCard(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0F2A1F), Color(0xFF14304F)],
                            ),
                            border: Border.all(
                                color: AppColors.lime.withOpacity(0.25)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Libras perdidas en el reto',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                          fontFamily: 'Manrope',
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${user.poundsLost.toStringAsFixed(1)} lb',
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          fontFamily: 'Manrope',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StreamBuilder(
                                  stream: fs.watchPoundsLeaderboard(user.uid),
                                  builder: (context, snap) {
                                    final entries = snap.data ?? [];
                                    final idx = entries
                                        .indexWhere((e) => e.isCurrentUser);
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        const Text(
                                          'Clasificación de peso',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                            fontFamily: 'Manrope',
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          idx >= 0 ? '#${idx + 1}' : '—',
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.lime,
                                            fontFamily: 'Manrope',
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'CUENTA',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                                letterSpacing: 1.2,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          AccountMenuTile(
                            title: 'Información personal',
                            onTap: () => _openEditSheet(user),
                          ),
                          const SizedBox(height: 16),
                          if (auth.isAdmin)
                            TextButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/admin'),
                              child: const Text(
                                'Panel del equipo',
                                style: TextStyle(
                                  color: AppColors.purpleLight,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Manrope',
                                ),
                              ),
                            ),
                          TextButton(
                            onPressed: _logout,
                            child: const Text(
                              'Cerrar sesión',
                              style: TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildLoadingOrRetry(AppAuthProvider auth) {
    if (auth.isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.lime));
    }
    // appUser is null but not loading — offer a retry
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_outline,
              color: AppColors.textMuted, size: 48),
          const SizedBox(height: 16),
          const Text(
            'No se pudo cargar el perfil.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              fontFamily: 'Manrope',
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => auth.reloadUser(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.lime,
              foregroundColor: AppColors.bgDark,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Reintentar',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontFamily: 'Manrope')),
          ),
        ],
      ),
    );
  }


  String _formatK(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
    return '$n';
  }

  void _openEditSheet(dynamic user) {
    _startEdit(user);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Información personal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 16),
              _buildEditForm(setSheetState),
            ],
          ),
        ),
      ),
    ).whenComplete(_cancelEdit);
  }

  Future<void> _pickAndSaveImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingImage = true);
    try {
      final uid = context.read<AppAuthProvider>().appUser?.uid;
      final photoUrl = await _cloudinary.uploadImage(File(picked.path));
      if (uid == null || !mounted) return;
      await _fs.updateUser(uid, {'photoUrl': photoUrl});
      if (!mounted) return;
      showAppSnackBar(context, 'Foto de perfil actualizada.');
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString().replaceAll('Exception: ', ''),
          isError: true);
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Widget _buildAvatar(dynamic user) {
    return GestureDetector(
      onTap: _uploadingImage ? null : _pickAndSaveImage,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.lime, width: 3),
            ),
            child: _newImage != null
                ? CircleAvatar(
                    radius: 50,
                    backgroundImage: FileImage(_newImage!),
                  )
                : UserAvatar(
                    photoUrl: user.photoUrl,
                    name: user.name,
                    radius: 50,
                  ),
          ),
          if (!_editing)
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bgDark, width: 2),
                ),
              ),
            ),
          if (_editing)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt_rounded,
                  size: 18, color: AppColors.bgDark),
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

  Widget _buildEditForm(StateSetter setSheetState) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(
                color: AppColors.textPrimary, fontFamily: 'Manrope'),
            decoration: const InputDecoration(
              labelText: 'Nombre completo',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'El nombre es obligatorio.' : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _selectedCountry,
            dropdownColor: AppColors.bgCard,
            style: const TextStyle(
                color: AppColors.textPrimary, fontFamily: 'Manrope'),
            decoration: const InputDecoration(
              labelText: 'País',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: _countries
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c,
                          style: const TextStyle(fontFamily: 'Manrope')),
                    ))
                .toList(),
            onChanged: (v) => setSheetState(() => _selectedCountry = v!),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Guardar cambios',
            isLoading: _saving,
            onPressed: _saving ? null : () => _saveProfile(setSheetState),
          ),
        ],
      ),
    );
  }
}
