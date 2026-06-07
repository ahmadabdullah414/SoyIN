import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/steps_provider.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'leaderboard_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  // Any screen can write to this to switch tabs
  static final tabNotifier = ValueNotifier<int>(0);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  bool _stepsInitialized = false;

  static const _tabs = [
    _TabInfo(label: 'Inicio',       icon: Icons.home_outlined,         activeIcon: Icons.home_rounded),
    _TabInfo(label: 'Clasificación', icon: Icons.leaderboard_outlined,  activeIcon: Icons.leaderboard_rounded),
    _TabInfo(label: 'Progreso',     icon: Icons.show_chart_outlined,   activeIcon: Icons.show_chart_rounded),
    _TabInfo(label: 'Perfil',       icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _initSteps();
      await _askStepPermissionOnce();
    });
    HomeShell.tabNotifier.addListener(_onTabNotifier);
  }

  Future<void> _askStepPermissionOnce() async {
    final prefs = await SharedPreferences.getInstance();
    final asked = prefs.getBool('step_permission_asked') ?? false;
    if (asked || !mounted) return;

    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.directions_walk_rounded, color: AppColors.lime, size: 28),
            SizedBox(width: 10),
            Text(
              'Seguimiento de pasos',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontFamily: 'Manrope',
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: const Text(
          'Permite que SoyIN cuente tus pasos diarios automáticamente. '
          'Así tu clasificación y progreso se mantienen actualizados.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontFamily: 'Manrope',
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Ahora no',
              style: TextStyle(color: AppColors.textMuted, fontFamily: 'Manrope'),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.lime,
              foregroundColor: AppColors.bgDark,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text(
              'Permitir',
              style: TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Manrope'),
            ),
          ),
        ],
      ),
    );

    await prefs.setBool('step_permission_asked', true);

    if (allow == true && mounted) {
      final uid = context.read<AppAuthProvider>().appUser?.uid;
      if (uid != null) {
        await context.read<StepsProvider>().requestPermissions(uid);
      }
    }
  }

  void _onTabNotifier() {
    if (mounted) setState(() => _currentIndex = HomeShell.tabNotifier.value);
  }

  @override
  void dispose() {
    HomeShell.tabNotifier.removeListener(_onTabNotifier);
    super.dispose();
  }

  void _initSteps() {
    if (_stepsInitialized) return;
    final uid = context.read<AppAuthProvider>().appUser?.uid;
    if (uid != null) {
      context.read<StepsProvider>().init(uid);
      _stepsInitialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    if (auth.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(context, '/admin-shell', (_) => false);
        }
      });
    }
    final uid = auth.appUser?.uid;
    if (uid != null && !_stepsInitialized) {
      _initSteps();
    }

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          DashboardScreen(),
          LeaderboardScreen(),
          ProgressScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildNavBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgMid,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_tabs.length, (i) {
              final tab = _tabs[i];
              final active = i == _currentIndex;
              return Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HomeShell.tabNotifier.value = i;
                    },
                    borderRadius: BorderRadius.circular(12),
                    splashColor: AppColors.lime.withOpacity(0.15),
                    highlightColor: AppColors.lime.withOpacity(0.08),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.lime.withOpacity(0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              active ? tab.activeIcon : tab.icon,
                              color: active
                                  ? AppColors.lime
                                  : AppColors.textMuted,
                              size: 24,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tab.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: active
                                    ? AppColors.lime
                                    : AppColors.textMuted,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabInfo {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _TabInfo(
      {required this.label, required this.icon, required this.activeIcon});
}
