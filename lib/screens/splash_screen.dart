import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<double> _scale;
  late Animation<double> _logoFade;

  bool _minTimePassed = false;
  AuthStatus? _pendingStatus;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _logoFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.5, curve: Curves.easeOut)),
    );
    _scale = Tween(begin: 0.80, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.0, 0.55, curve: Curves.elasticOut)),
    );
    _fadeIn = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.3, 0.8, curve: Curves.easeOut)),
    );
    _controller.forward();

    // Minimum 2.5 s so the splash is actually visible
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      _minTimePassed = true;
      _tryNavigate(_pendingStatus);
    });
  }

  void _tryNavigate(AuthStatus? status) {
    if (!_minTimePassed || status == null || status == AuthStatus.unknown)
      return;
    if (!mounted) return;
    if (status == AuthStatus.authenticated) {
      final isAdmin =
          context.read<AppAuthProvider>().isAdmin;
      Navigator.pushReplacementNamed(
        context,
        isAdmin ? '/admin-shell' : '/home',
      );
    } else if (status == AuthStatus.needsOnboarding) {
      Navigator.pushReplacementNamed(context, '/onboarding');
    } else if (status == AuthStatus.unauthenticated) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppAuthProvider>(
      builder: (context, auth, _) {
        // Store the latest status; navigate only after min time has passed
        if (auth.status != AuthStatus.unknown) {
          _pendingStatus = auth.status;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _tryNavigate(auth.status);
          });
        }

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, __) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),

                    // ── Circle logo with concentric blue rings ────
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _scale,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer light-blue ring
                            Container(
                              width: 201,
                              height: 201,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    const Color(0xFF2C77B5).withOpacity(0.16),
                              ),
                            ),
                            // Middle blue ring
                            Container(
                              width: 163,
                              height: 163,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    const Color(0xFF1F5F97).withOpacity(0.22),
                              ),
                            ),
                            // Inner solid dark-blue circle
                            Container(
                              width: 122,
                              height: 122,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF163B5E),
                              ),
                            ),
                            // Logo on top
                            Image.asset(
                              'assets/images/logo_circle.png',
                              width: 110,
                              height: 110,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ── "SoyIN" wordmark — FREE, not inside container ──
                    FadeTransition(
                      opacity: _fadeIn,
                      child: Column(
                        children: [
                          const Text(
                            'SoyIN',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textDark,
                              letterSpacing: -1.5,
                              fontFamily: 'Manrope',
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.lime.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: const Text(
                              'Reto Mundialista IN ⚽',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.limeDark,
                                letterSpacing: 0.2,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Muévete, compite y transforma tu vida.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textDarkSecondary,
                              fontFamily: 'Manrope',
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // ── Loading indicator ─────────────────────────
                    FadeTransition(
                      opacity: _fadeIn,
                      child: const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(AppColors.lime),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── "Innovación Nutricional" full logo at bottom ──
                    FadeTransition(
                      opacity: _fadeIn,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // "DE" label — matches SVG design
                            const Text(
                              'DE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF8194A8),
                                letterSpacing: 2,
                                fontFamily: 'Sora',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Image.asset(
                              'assets/images/logo_full.png',
                              height: 130,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
