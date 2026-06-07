import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'admin_home_screen.dart';
import 'admin_ranking_screen.dart';
import 'admin_announcements_screen.dart';
import 'admin_profile_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  static const _tabs = [
    _TabInfo(label: 'Inicio',          icon: Icons.home_outlined,         activeIcon: Icons.home_rounded),
    _TabInfo(label: 'Clasificación',       icon: Icons.leaderboard_outlined,  activeIcon: Icons.leaderboard_rounded),
    _TabInfo(label: 'Anuncios', icon: Icons.campaign_outlined,     activeIcon: Icons.campaign_rounded),
    _TabInfo(label: 'Perfil',       icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded),
  ];

  final _screens = const [
    AdminHomeScreen(),
    AdminRankingScreen(),
    AdminAnnouncementsScreen(),
    AdminProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.bgCard,
          border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_tabs.length, (i) {
              final t = _tabs[i];
              final selected = i == _currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _currentIndex = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? t.activeIcon : t.icon,
                          color: selected ? AppColors.lime : AppColors.textMuted,
                          size: 24,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          t.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: selected
                                ? AppColors.lime
                                : AppColors.textMuted,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ],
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
  const _TabInfo({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
