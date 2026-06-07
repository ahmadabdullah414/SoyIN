import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/leaderboard_entry.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mockup_ui.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final fmt = NumberFormat('#,###');

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              const Text(
                'Perfil de administrador',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 24),

              // ── Top 3 Global Users ────────────────────────────
              const Text(
                'TOP 3 USUARIOS GLOBALES',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 1.2,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 10),
              StreamBuilder<List<LeaderboardEntry>>(
                stream: fs.watchStepsLeaderboard(''),
                builder: (context, snap) {
                  final entries = (snap.data ?? []).take(3).toList();
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(color: AppColors.lime),
                      ),
                    );
                  }
                  if (entries.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Aún no hay usuarios clasificados.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: entries
                        .map((e) => _buildTopUserTile(e, fmt))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 20),

              // ── Statistics ────────────────────────────────────
              const Text(
                'ESTADÍSTICAS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                  letterSpacing: 1.2,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 10),
              StreamBuilder(
                stream: fs.watchAllUsers(),
                builder: (context, snap) {
                  final all = snap.data ?? [];
                  final newUsers = all
                      .where((u) => u.participantType == 'new_participant')
                      .length;
                  final existing = all
                      .where((u) => u.participantType != 'new_participant')
                      .length;

                  return Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          label: 'Total de usuarios nuevos',
                          value: '$newUsers',
                          icon: Icons.person_add_rounded,
                          color: AppColors.lime,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          label: 'Total de pacientes',
                          value: '$existing',
                          icon: Icons.people_rounded,
                          color: AppColors.purpleLight,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),

              // ── Cerrar sesión ──────────────────────────────────────
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => _signOut(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Manrope',
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopUserTile(LeaderboardEntry e, NumberFormat fmt) {
    final medalColors = [AppColors.gold, AppColors.silver, AppColors.bronze];
    final color = medalColors[(e.rank - 1).clamp(0, 2)];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: e.rank == 1 ? AppColors.lime : AppColors.border,
          width: e.rank == 1 ? 1.2 : 0.5,
        ),
      ),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#${e.rank}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFamily: 'Manrope',
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.purpleLight,
            backgroundImage: e.photoUrl != null && e.photoUrl!.isNotEmpty
                ? CachedNetworkImageProvider(e.photoUrl!)
                : null,
            child: e.photoUrl == null || e.photoUrl!.isEmpty
                ? Text(
                    _initials(e.name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          // Name + stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.directions_walk_rounded,
                        size: 13, color: AppColors.lime),
                    const SizedBox(width: 3),
                    Text(
                      '${fmt.format(e.totalSteps)} pasos',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Manrope',
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.monitor_weight_outlined,
                        size: 13, color: AppColors.purpleLight),
                    const SizedBox(width: 3),
                    Text(
                      '${e.poundsLost.toStringAsFixed(1)} lb',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return MockupCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFamily: 'Manrope',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              fontFamily: 'Manrope',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Cerrar sesión',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontFamily: 'Manrope',
          ),
        ),
        content: const Text(
          '¿Seguro que quieres cerrar sesión?',
          style: TextStyle(color: AppColors.textSecondary, fontFamily: 'Manrope'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(
                    color: AppColors.textMuted, fontFamily: 'Manrope')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Cerrar sesión',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Manrope')),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<AppAuthProvider>().signOut();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
