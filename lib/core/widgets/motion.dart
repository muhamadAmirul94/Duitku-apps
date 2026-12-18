import 'package:material_ui/material_ui.dart';

/// Respects the system "Remove animations" setting (Android accessibility): decorative animations
/// finish at once instead of fading, sliding or counting.
extension MotionContext on BuildContext {
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// [duration], or zero when the user asked for reduced motion.
  Duration motion(Duration duration) => reduceMotion ? Duration.zero : duration;
}
