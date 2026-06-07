import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/steps_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_ui.dart';
import '../widgets/common.dart';
import '../widgets/mockup_ui.dart';

class ConectarSaludScreen extends StatefulWidget {
  const ConectarSaludScreen({super.key});

  @override
  State<ConectarSaludScreen> createState() => _ConectarSaludScreenState();
}

class _ConectarSaludScreenState extends State<ConectarSaludScreen>
    with SingleTickerProviderStateMixin {
  bool _connectingApple = false;
  bool _connectingGoogle = false;
  late AnimationController _anim;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = Tween(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final uid = context.read<AppAuthProvider>().appUser?.uid;
    if (uid == null || uid.isEmpty) {
      showAppSnackBar(context, 'Inicia sesión antes de conectar datos de salud.',
          isError: true);
      return;
    }
    setState(() {
      _connectingApple = true;
      _connectingGoogle = true;
    });
    final steps = context.read<StepsProvider>();
    bool granted = false;
    try {
      granted = await steps.requestPermissions(uid);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Error al conectar salud: ${e.toString().replaceAll("Exception: ", "")}',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _connectingApple = false;
          _connectingGoogle = false;
        });
      }
    }
    if (!mounted) return;
    if (granted) {
      showAppSnackBar(context, '¡Salud conectada! Tus pasos se están sincronizando.');
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      showAppSnackBar(
        context,
        'Permisos no concedidos. Actívalos en Configuración.',
        isError: true,
      );
    }
  }

  void _skip() => Navigator.pushReplacementNamed(context, '/home');

  @override
  Widget build(BuildContext context) {
    final steps = context.watch<StepsProvider>();

    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: AppColors.authBg,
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    AuthBackButton(onTap: () => Navigator.maybePop(context)),
                    const SizedBox(height: 24),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F2A1F),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: AppColors.lime.withOpacity(0.3)),
                        ),
                        child: const Icon(Icons.monitor_heart_outlined,
                            color: AppColors.lime, size: 36),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Conecta tu salud',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFamily: 'Manrope',
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Sincroniza tus pasos para rastrearlos automáticamente y ver tu progreso.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.authLabel,
                        height: 1.4,
                        fontFamily: 'Manrope',
                      ),
                    ),
                    const SizedBox(height: 28),
                    _healthCard(
                      icon: Icons.favorite_rounded,
                      iconColor: const Color(0xFFFF6B8A),
                      title: 'Apple Health',
                      subtitle: 'Importa tus pasos.',
                      loading: _connectingApple,
                      onConnect: _connect,
                    ),
                    const SizedBox(height: 12),
                    _healthCard(
                      icon: Icons.favorite_rounded,
                      iconColor: AppColors.info,
                      title: 'Google Fit',
                      subtitle: 'Importa tus pasos.',
                      loading: _connectingGoogle,
                      onConnect: _connect,
                    ),
                    const Spacer(),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline,
                            size: 14, color: AppColors.textMuted),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Tus datos están seguros — solo se usa tu conteo de pasos.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _skip,
                      child: const Text(
                        'Ahora no',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    ),
                    if (steps.hasPermission) ...[
                      const SizedBox(height: 8),
                      PrimaryButton(
                        label: 'Continuar al inicio',
                        onPressed: () =>
                            Navigator.pushReplacementNamed(context, '/home'),
                        backgroundColor: AppColors.authLime,
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _healthCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool loading,
    required VoidCallback onConnect,
  }) {
    return MockupCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.authInputBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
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
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: loading ? null : onConnect,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.authLime,
                foregroundColor: AppColors.bgDark,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.bgDark,
                      ),
                    )
                  : const Text(
                      'Conectar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Manrope',
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
