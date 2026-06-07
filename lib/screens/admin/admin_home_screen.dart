import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/app_user.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _fs = FirestoreService();
  int _tabIndex = 0; // 0 = Nuevos usuarios, 1 = Pacientes existentes
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Title ─────────────────────────────────────────────
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Panel de administración',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Tab buttons + counts ──────────────────────────────
            StreamBuilder<List<AppUser>>(
              stream: _fs.watchAllUsers(),
              builder: (context, snap) {
                final all = snap.data ?? [];
                final newUsers = all
                    .where((u) => u.participantType == 'new_participant')
                    .toList();
                final existing = all
                    .where((u) => u.participantType != 'new_participant')
                    .toList();
                final tabList = _tabIndex == 0 ? newUsers : existing;

                // Filter by search query
                final filtered = _query.isEmpty
                    ? tabList
                    : tabList.where((u) {
                        final q = _query.toLowerCase();
                        return u.name.toLowerCase().contains(q) ||
                            u.email.toLowerCase().contains(q);
                      }).toList();

                return Expanded(
                  child: Column(
                    children: [
                      // Buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: [
                            _tabBtn(
                              label: 'Nuevos usuarios',
                              count: newUsers.length,
                              selected: _tabIndex == 0,
                              onTap: () => setState(() {
                                _tabIndex = 0;
                                _searchCtrl.clear();
                                _query = '';
                              }),
                            ),
                            const SizedBox(width: 12),
                            _tabBtn(
                              label: 'Pacientes existentes',
                              count: existing.length,
                              selected: _tabIndex == 1,
                              onTap: () => setState(() {
                                _tabIndex = 1;
                                _searchCtrl.clear();
                                _query = '';
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Count label
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _tabIndex == 0
                                ? 'Total de nuevos usuarios: ${newUsers.length}'
                                : 'Total de pacientes existentes: ${existing.length}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Search bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontFamily: 'Manrope',
                          ),
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre o correo…',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontFamily: 'Manrope',
                            ),
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: AppColors.textMuted),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        color: AppColors.textMuted),
                                    onPressed: () => setState(() {
                                      _searchCtrl.clear();
                                      _query = '';
                                    }),
                                  )
                                : null,
                            filled: true,
                            fillColor: AppColors.bgCard,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppColors.lime, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // User list
                      Expanded(
                        child: snap.connectionState == ConnectionState.waiting
                            ? const Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.lime))
                            : filtered.isEmpty
                                ? Center(
                                    child: Text(
                                      _query.isNotEmpty
                                          ? 'Sin resultados para "$_query"'
                                          : _tabIndex == 0
                                              ? 'Aún no hay usuarios nuevos.'
                                              : 'Aún no hay pacientes existentes.',
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontFamily: 'Manrope',
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 0, 20, 16),
                                    itemCount: filtered.length,
                                    itemBuilder: (_, i) =>
                                        _userTile(filtered[i]),
                                  ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBtn({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : AppColors.bgCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.lime : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.bgDark : AppColors.textSecondary,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.bgDark : AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _userTile(AppUser user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.purpleLight,
            backgroundImage:
                user.photoUrl != null && user.photoUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(user.photoUrl!)
                    : null,
            child: user.photoUrl == null || user.photoUrl!.isEmpty
                ? Text(
                    _initials(user.name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name.isNotEmpty ? user.name : '(No name)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontFamily: 'Manrope',
                  ),
                ),
              ],
            ),
          ),
          // Participant type badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: user.participantType == 'new_participant'
                  ? AppColors.lime.withOpacity(0.15)
                  : AppColors.bgCardLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              user.participantType == 'new_participant' ? 'Nuevo' : 'Paciente',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: user.participantType == 'new_participant'
                    ? AppColors.lime
                    : AppColors.textMuted,
                fontFamily: 'Manrope',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
