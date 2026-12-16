import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The MyBudgetly logo mark: an emerald tile with a bold "M" and a coin dot.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.emeraldGradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald500.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            'M',
            style: TextStyle(
              fontSize: size * 0.47,
              height: 1,
              fontWeight: FontWeight.w800,
              color: AppColors.navy900,
            ),
          ),
          Positioned(
            right: size * 0.13,
            top: size * 0.13,
            child: Container(
              width: size * 0.14,
              height: size * 0.14,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }
}
