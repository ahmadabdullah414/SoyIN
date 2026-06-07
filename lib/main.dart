import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'config/firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/steps_provider.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/step_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/home_shell.dart';
import 'screens/conectar_salud_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/admin/admin_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Transparent status bar
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const InuWorldCupApp());
}

class InuWorldCupApp extends StatelessWidget {
  const InuWorldCupApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();
    final stepService = StepService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppAuthProvider>(
          create: (_) => AppAuthProvider(
            authService: authService,
            firestoreService: firestoreService,
          ),
        ),
        ChangeNotifierProvider<StepsProvider>(
          create: (_) => StepsProvider(
            stepService: stepService,
            firestoreService: firestoreService,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'SoyIN — Reto Mundialista',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/login': (_) => const LoginScreen(),
          '/signup': (_) => const SignupScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/home': (_) => const HomeShell(),
          '/conectar-salud': (_) => const ConectarSaludScreen(),
          '/admin': (_) => const AdminScreen(),
          '/admin-shell': (_) => const AdminShell(),
        },
        // Page transitions
        onGenerateRoute: (settings) {
          final builder = {
            '/': (_) => const SplashScreen(),
            '/login': (_) => const LoginScreen(),
            '/signup': (_) => const SignupScreen(),
            '/onboarding': (_) => const OnboardingScreen(),
            '/home': (_) => const HomeShell(),
            '/conectar-salud': (_) => const ConectarSaludScreen(),
            '/admin': (_) => const AdminScreen(),
            '/admin-shell': (_) => const AdminShell(),
          }[settings.name];

          if (builder == null) return null;

          final isAuthRoute =
              settings.name == '/login' || settings.name == '/signup';

          return PageRouteBuilder(
            settings: settings,
            pageBuilder: (ctx, _, __) => builder(ctx),
            transitionsBuilder: (ctx, animation, _, child) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              if (isAuthRoute) {
                return FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.12, 0),
                      end: Offset.zero,
                    ).animate(curved),
                    child: child,
                  ),
                );
              }
              return FadeTransition(opacity: curved, child: child);
            },
            transitionDuration: Duration(
              milliseconds: isAuthRoute ? 400 : 300,
            ),
          );
        },
      ),
    );
  }
}
