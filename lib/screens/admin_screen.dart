import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _searchCtrl = TextEditingController();
  final _startCtrl = TextEditingController();
  final _currentCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _formSectionKey = GlobalKey();
  final _scrollCtrl = ScrollController();
  final _fs = FirestoreService();

  List<AppUser> _participants = [];
  bool _loading = false;
  bool _saving = false;
  AppUser? _selectedUser;

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _startCtrl.dispose();
    _currentCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParticipants() async {
    setState(() => _loading = true);
    try {
      final results = await _fs.searchParticipants('');
      if (mounted) setState(() => _participants = results);
    } catch (_) {
      if (mounted) setState(() => _participants = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _search() async {
    final q = _searchCtrl.text.trim();
    setState(() => _loading = true);
    try {
      final results = await _fs.searchParticipants(q);
      if (mounted) setState(() => _participants = results);
    } catch (_) {
      if (mounted) setState(() => _participants = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectUser(AppUser user) {
    setState(() {
      _selectedUser = user;
      _startCtrl.text =
          user.startWeight > 0 ? user.startWeight.toStringAsFixed(1) : '';
      _currentCtrl.text =
          user.currentWeight > 0 ? user.currentWeight.toStringAsFixed(1) : '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_formSectionKey.currentContext != null) {
        Scrollable.ensureVisible(
          _formSectionKey.currentContext!,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  double get _poundsLost {
    final s = double.tryParse(_startCtrl.text) ?? 0;
    final c = double.tryParse(_currentCtrl.text) ?? 0;
    return (s - c).clamp(0.0, 9999.0);
  }

  Future<void> _save() async {
    if (_selectedUser == null) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _fs.updateParticipantWeight(
        uid: _selectedUser!.uid,
        startWeight: double.parse(_startCtrl.text),
        currentWeight: double.parse(_currentCtrl.text),
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Libras actualizadas ✓');
      await _loadParticipants();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        e.toString().replaceAll('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppAuthProvider>().isAdmin;

    if (!isAdmin) {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_rounded,
                          color: AppColors.error, size: 48),
                      SizedBox(height: 16),
                      Text(
                        'Acceso denegado.',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Solo los administradores pueden acceder a este panel.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 14),
              _buildInfoCard(),
              const SizedBox(height: 14),
              _buildSearchBar(),
              const SizedBox(height: 20),
              const Text(
                'PARTICIPANTES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 10),
              _buildParticipantList(),
              const SizedBox(height: 24),
              const Text(
                'REGISTRAR NUEVO PESO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 10),
              _buildWeightForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Actualizar libras',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              Text(
                'Panel del equipo · Check-in',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontFamily: 'Manrope',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13302C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A5A4A)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, color: Color(0xFFF2C84B), size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Solo el equipo autorizado puede registrar',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'Manrope',
                  ),
                ),
                Text(
                  'libras perdidas desde el check-in.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'Manrope',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 14),
            child: Icon(Icons.search_rounded,
                color: AppColors.textMuted, size: 20),
          ),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(
                  color: AppColors.textPrimary, fontFamily: 'Manrope'),
              decoration: const InputDecoration(
                hintText: 'Buscar participante…',
                hintStyle: TextStyle(
                    color: AppColors.textMuted, fontFamily: 'Manrope'),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 12),
              ),
              onSubmitted: (_) => _search(),
              onChanged: (v) {
                if (v.isEmpty) _loadParticipants();
              },
              textInputAction: TextInputAction.search,
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.lime,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildParticipantList() {
    if (_loading && _participants.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child:
              CircularProgressIndicator(color: AppColors.lime, strokeWidth: 2),
        ),
      );
    }
    if (_participants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.person_search_outlined,
                  color: AppColors.textMuted, size: 40),
              const SizedBox(height: 12),
              Text(
                _searchCtrl.text.isEmpty
                    ? 'Aún no hay participantes.'
                    : 'Sin resultados para "${_searchCtrl.text}".',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontFamily: 'Manrope'),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: _participants
          .map(
            (user) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildParticipantRow(user),
            ),
          )
          .toList(),
    );
  }

  Widget _buildParticipantRow(AppUser user) {
    final isSelected = _selectedUser?.uid == user.uid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppColors.lime : AppColors.border,
          width: isSelected ? 1.5 : 0.5,
        ),
      ),
      child: Row(
        children: [
          UserAvatar(photoUrl: user.photoUrl, name: user.name, radius: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? AppColors.lime : AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                Text(
                  '${user.country.isEmpty ? '—' : user.country} · ${user.poundsLost.toStringAsFixed(1)} lb',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontFamily: 'Manrope',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _selectUser(user),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF16331F),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.lime),
              ),
              child: const Text(
                'Actualizar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lime,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightForm() {
    return Container(
      key: _formSectionKey,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: _selectedUser == null
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Selecciona un participante\npara registrar su peso.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    fontFamily: 'Manrope',
                  ),
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Participant header
                  Row(
                    children: [
                      UserAvatar(
                          photoUrl: _selectedUser!.photoUrl,
                          name: _selectedUser!.name,
                          radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedUser!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                fontFamily: 'Manrope',
                              ),
                            ),
                            Text(
                              '${_selectedUser!.country.isEmpty ? '—' : _selectedUser!.country} · ${_selectedUser!.participantType == 'current_patient' ? 'Paciente actual' : 'Nuevo participante'}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Weight fields side by side
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Peso inicial',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontFamily: 'Manrope',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _startCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontFamily: 'Manrope'),
                              decoration: _weightFieldDecoration(active: false),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Obligatorio.';
                                if (double.tryParse(v) == null)
                                  return 'Inválido.';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Peso actual',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontFamily: 'Manrope',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _currentCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              textInputAction: TextInputAction.done,
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontFamily: 'Manrope'),
                              decoration: _weightFieldDecoration(active: true),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Obligatorio.';
                                if (double.tryParse(v) == null)
                                  return 'Inválido.';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Auto-calculated pounds lost
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13251A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.lime),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Libras perdidas (total)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ),
                        Text(
                          '${_poundsLost.toStringAsFixed(1)} lb',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.lime,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Guardar actualización',
                    isLoading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
    );
  }

  InputDecoration _weightFieldDecoration({required bool active}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: active ? AppColors.lime : AppColors.border,
        width: active ? 1.5 : 0.5,
      ),
    );
    return InputDecoration(
      hintText: '0.0 lb',
      hintStyle:
          const TextStyle(color: AppColors.textMuted, fontFamily: 'Manrope'),
      filled: true,
      fillColor: AppColors.bgMid,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lime, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
