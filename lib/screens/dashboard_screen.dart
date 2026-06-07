import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/steps_provider.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mockup_ui.dart';
import '../config/app_config.dart';
import 'home_shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _fmt = NumberFormat('#,###');
  final _fs = FirestoreService();
  bool _hasUnreadNotification = true; // red dot visible until opened

  Future<void> _refresh() async {
    final uid = context.read<AppAuthProvider>().appUser?.uid;
    if (uid != null) {
      await context.read<StepsProvider>().syncSteps(uid);
      await context.read<StepsProvider>().loadWeeklySteps(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final steps = context.watch<StepsProvider>();
    final user = auth.appUser;
    final uid = user?.uid ?? '';
    final firstName = user?.name.isNotEmpty == true
        ? user!.name.split(' ').first
        : 'Participante';
    final pct = (steps.todayProgress * 100).round();
    final weekly = steps.weeklySteps;
    const weekGoal = AppConfig.weeklyStepGoal;
    final weekTotal =
        weekly.fold<int>(0, (s, d) => s + (d['steps'] as int));
    final weekPct =
        weekGoal > 0 ? ((weekTotal / weekGoal) * 100).round() : 0;
    final maxWeek = weekly.isEmpty
        ? 1
        : weekly
            .map((d) => d['steps'] as int)
            .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.lime,
              backgroundColor: AppColors.bgCard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context, firstName, user?.photoUrl,
                          user?.name ?? ''),
                      const SizedBox(height: 16),
                      _buildStepsCard(steps, pct),
                      const SizedBox(height: 12),
                      StreamBuilder(
                        stream: uid.isEmpty
                            ? null
                            : _fs.watchStepsLeaderboard(uid),
                        builder: (context, snap) {
                          final entries = snap.data ?? [];
                          final rank =
                              entries.indexWhere((e) => e.isCurrentUser);
                          final rankText =
                              rank >= 0 ? '#${rank + 1}' : '—';
                          return Row(
                            children: [
                              DashboardMiniStat(
                                emoji: '⭐',
                                value: _fmt.format(user?.points ?? 0),
                                label: 'Puntos',
                              ),
                              const SizedBox(width: 8),
                              DashboardMiniStat(
                                emoji: '🏆',
                                value: rankText,
                                label: 'Clasificación',
                              ),
                              const SizedBox(width: 8),
                              DashboardMiniStat(
                                emoji: '🔥',
                                value: '${user?.dayStreak ?? 0}',
                                label: 'Racha',
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Progreso semanal',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              fontFamily: 'Manrope',
                            ),
                          ),
                          Text(
                            '$weekPct%',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.lime,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildWeekChart(weekly, maxWeek),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openNotifications() {
    setState(() => _hasUnreadNotification = false);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (ctx, scrollCtrl) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Notificaciones',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.lime.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Del administrador',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.lime,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder(
                stream: _fs.watchAnnouncementsDesc(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.lime),
                    );
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none_rounded,
                              color: AppColors.textMuted, size: 48),
                          SizedBox(height: 12),
                          Text(
                            'Aún no hay anuncios',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontFamily: 'Manrope',
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final data =
                          docs[i].data() as Map<String, dynamic>;
                      final text = data['text'] as String? ?? '';
                      final link = data['link'] as String? ?? '';
                      final isImportant =
                          data['isImportant'] as bool? ?? false;
                      final ts =
                          data['createdAt'] as Timestamp?;
                      final timeStr = ts != null
                          ? _fmtTs(ts.toDate())
                          : '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isImportant
                              ? AppColors.lime.withOpacity(0.08)
                              : AppColors.bgDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isImportant
                                ? AppColors.lime
                                : AppColors.border,
                            width: isImportant ? 1.2 : 0.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isImportant) ...[
                              const Row(
                                children: [
                                  Icon(Icons.priority_high_rounded,
                                      color: AppColors.lime, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'IMPORTANTE',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.lime,
                                      letterSpacing: 0.5,
                                      fontFamily: 'Manrope',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              text,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                fontFamily: 'Manrope',
                                height: 1.4,
                              ),
                            ),
                            if (link.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () async {
                                  final uri = Uri.tryParse(link);
                                  if (uri != null &&
                                      await canLaunchUrl(uri)) {
                                    await launchUrl(uri,
                                        mode: LaunchMode.externalApplication);
                                  }
                                },
                                child: Text(
                                  link,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.lime,
                                    decoration: TextDecoration.underline,
                                    fontFamily: 'Manrope',
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              timeStr,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtTs(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return 'Hoy · ${_pad(dt.hour)}:${_pad(dt.minute)}';
    } else if (diff.inDays == 1) {
      return 'Ayer · ${_pad(dt.hour)}:${_pad(dt.minute)}';
    }
    return '${dt.day}/${dt.month}/${dt.year} · ${_pad(dt.hour)}:${_pad(dt.minute)}';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  Widget _buildHeader(
      BuildContext context, String firstName, String? photoUrl, String name) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $firstName',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFamily: 'Manrope',
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Reto activo',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontFamily: 'Manrope',
                ),
              ),
            ],
          ),
        ),
        // Notification bell
        GestureDetector(
          onTap: _openNotifications,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_outlined,
                    color: AppColors.textPrimary, size: 22),
                if (_hasUnreadNotification)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Profile avatar — taps to profile tab
        GestureDetector(
          onTap: () => HomeShell.tabNotifier.value = 3,
          child: UserAvatar(photoUrl: photoUrl, name: name, radius: 20),
        ),
      ],
    );
  }

  Widget _buildStepsCard(StepsProvider steps, int pct) {
    return MockupCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pasos de hoy',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontFamily: 'Manrope',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _fmt.format(steps.todaySteps),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFamily: 'Manrope',
                  ),
                ),
                const Text(
                  '/ 10,000 pasos',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontFamily: 'Manrope',
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: steps.todayProgress,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.lime),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ProgressRing(
            progress: steps.todayProgress,
            size: 88,
            strokeWidth: 9,
            child: Text(
              '$pct%',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'Manrope',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekChart(
      List<Map<String, dynamic>> weekly, int maxSteps) {
    final labels = weekDayLabelsEs();
    final todayIdx = DateTime.now().weekday - 1;

    return MockupCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: SizedBox(
        height: 120,
        child: weekly.isEmpty
            ? const Center(
                child: Text('Sin datos',
                    style: TextStyle(color: AppColors.textMuted)))
            : BarChart(
                BarChartData(
                  maxY:
                      (maxSteps * 1.2).toDouble().clamp(1000, 999999),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i >= 0 && i < labels.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                labels[i],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: i == todayIdx
                                      ? AppColors.lime
                                      : AppColors.textMuted,
                                  fontFamily: 'Manrope',
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(weekly.length, (i) {
                    final steps = weekly[i]['steps'] as int;
                    final isToday = i == todayIdx;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: steps.toDouble(),
                          width: 14,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6)),
                          color: isToday
                              ? AppColors.lime
                              : AppColors.bgCardLight,
                        ),
                      ],
                    );
                  }),
                ),
              ),
      ),
    );
  }
}
