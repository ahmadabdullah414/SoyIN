import 'package:flutter/material.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

InputDecoration get authInputDecoration => const InputDecoration(
      filled: true,
      fillColor: AppColors.authInputBg,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.authInputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.authInputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.authLime, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );

class AuthBrandHeader extends StatelessWidget {
  final double scale;
  const AuthBrandHeader({super.key, required this.scale});

  @override
  Widget build(BuildContext context) {
    final logoSize = 100.0 * scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/logo_circle.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
        ),
        SizedBox(height: 10 * scale),
        Text(
          'SoyIN',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24 * scale,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
            fontFamily: 'Manrope',
          ),
        ),
      ],
    );
  }
}

class AuthScreenBody extends StatelessWidget {
  final bool showBack;
  final VoidCallback? onBack;
  final Widget header;
  final Widget form;
  final Widget footer;

  const AuthScreenBody({
    super.key,
    this.showBack = false,
    this.onBack,
    required this.header,
    required this.form,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final availableHeight =
        mq.size.height - mq.padding.top - mq.padding.bottom;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: availableHeight - 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            if (showBack) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: AuthBackButton(onTap: onBack),
              ),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 8),
            header,
            const SizedBox(height: 20),
            form,
            const SizedBox(height: 12),
            Align(alignment: Alignment.center, child: footer),
          ],
        ),
      ),
    );
  }
}

class AuthBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const AuthBackButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.maybePop(context),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.authInputBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.authInputBorder),
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppColors.textPrimary,
          size: 18,
        ),
      ),
    );
  }
}

class AuthLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  final double scale;

  const AuthLabeledField({
    super.key,
    required this.label,
    required this.child,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12 * scale,
            fontWeight: FontWeight.w500,
            color: AppColors.authLabel,
            fontFamily: 'Manrope',
          ),
        ),
        SizedBox(height: 6 * scale),
        child,
      ],
    );
  }
}

Widget authDividerText(String text) {
  return Row(
    children: [
      const Expanded(child: Divider(color: AppColors.authInputBorder)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.authLabel,
            fontSize: 12,
            fontFamily: 'Manrope',
          ),
        ),
      ),
      const Expanded(child: Divider(color: AppColors.authInputBorder)),
    ],
  );
}

class AuthSocialButtonsColumn extends StatelessWidget {
  final bool appleLoading;
  final bool googleLoading;
  final VoidCallback? onApple;
  final VoidCallback? onGoogle;
  final bool googleOnly;

  const AuthSocialButtonsColumn({
    super.key,
    this.appleLoading = false,
    this.googleLoading = false,
    this.onApple,
    this.onGoogle,
    this.googleOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!googleOnly)
          _SocialBtn(
            label: 'Continuar con Apple',
            isLoading: appleLoading,
            onPressed: onApple,
            icon: const Icon(Icons.apple, color: AppColors.textPrimary, size: 22),
          ),
        if (!googleOnly) const SizedBox(height: 10),
        _SocialBtn(
          label: 'Continuar con Google',
          isLoading: googleLoading,
          onPressed: onGoogle,
          icon: const Text(
            'G',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFamily: 'Manrope',
            ),
          ),
        ),
      ],
    );
  }
}

class _SocialBtn extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const _SocialBtn({
    required this.label,
    required this.icon,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.authInputBg,
          side: const BorderSide(color: AppColors.authInputBorder),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          foregroundColor: AppColors.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.textPrimary),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Manrope')),
                ],
              ),
      ),
    );
  }
}

Future<void> navigateAfterAuth(
    BuildContext context, AppAuthProvider auth) async {
  for (var i = 0; i < 40; i++) {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!context.mounted) return;
    switch (auth.status) {
      case AuthStatus.authenticated:
        final dest = auth.isAdmin ? '/admin-shell' : '/home';
        Navigator.pushNamedAndRemoveUntil(context, dest, (_) => false);
        return;
      case AuthStatus.needsOnboarding:
        // Safety: if somehow admin lands here, redirect to admin panel.
        if (auth.isAdmin) {
          Navigator.pushNamedAndRemoveUntil(
              context, '/admin-shell', (_) => false);
          return;
        }
        final fbUser = auth.firebaseUser;
        await auth.completeProfile(
          name: fbUser?.displayName ??
              fbUser?.email?.split('@').first ??
              'Participante',
          country: '',
          photoUrl: fbUser?.photoURL,
        );
        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
        return;
      case AuthStatus.unauthenticated:
      case AuthStatus.unknown:
        break;
    }
  }
}

double authLayoutScale(BuildContext context) {
  final h = MediaQuery.sizeOf(context).height;
  final kb = MediaQuery.viewInsetsOf(context).bottom;
  final base = (h / 800).clamp(0.72, 1.0);
  return kb > 0 ? base * 0.9 : base;
}
