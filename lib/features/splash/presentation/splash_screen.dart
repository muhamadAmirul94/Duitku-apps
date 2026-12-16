import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/application/profile_controller.dart';
import '../../security/application/app_lock.dart';
import '../../settings/application/settings_controller.dart';

/// Branded start screen. It loads the saved settings and profile from the
/// local database, then routes to onboarding, profile setup or home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Shortest time the brand animation is shown, so it never flickers.
  static const minimumDisplay = Duration(milliseconds: 1400);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
  );
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
  );

  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    try {
      final results = await (
        ref.read(settingsControllerProvider.future),
        ref.read(profileControllerProvider.future),
        Future<void>.delayed(SplashScreen.minimumDisplay),
        ref.read(appLockProvider.notifier).ready,
      ).wait;
      if (!mounted) return;
      final (settings, profile, _, _) = results;
      if (!settings.onboardingComplete) {
        context.go(Routes.onboarding);
      } else if (profile == null) {
        context.go(Routes.profileSetup);
      } else {
        context.go(Routes.home);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy900,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.3),
              radius: 1.1,
              colors: [AppColors.navy700, AppColors.navy950],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                ScaleTransition(scale: _logoScale, child: const BrandMark(size: 96)),
                const SizedBox(height: 28),
                FadeTransition(
                  opacity: _textFade,
                  child: Column(
                    children: [
                      const Text(
                        'MyBudgetly',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          l10n.tagline,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.navy200, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
                if (_error != null) ...[
                  Text(l10n.loadError, style: const TextStyle(color: Colors.white)),
                  TextButton(onPressed: _start, child: Text(l10n.retry)),
                ] else
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.emerald400),
                  ),
                const Spacer(),
                FadeTransition(
                  opacity: _textFade,
                  child: Text(
                    l10n.byStudio,
                    style: const TextStyle(
                      color: AppColors.navy400,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
