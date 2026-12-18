import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../transactions/domain/finance_summary.dart';
import '../../../../core/widgets/motion.dart';

class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.balanceSen,
    required this.monthTotals,
    this.hidden = false,
    this.onToggleHidden,
  });

  final int balanceSen;
  final PeriodTotals monthTotals;

  /// Show dots instead of amounts ("Hide balances").
  final bool hidden;
  final VoidCallback? onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: context.finance.cardGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy900.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Decorative emerald glow.
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.emerald400.withValues(alpha: 0.35),
                      AppColors.emerald400.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.totalBalance,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.navy200, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (onToggleHidden != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: IconButton(
                            key: const Key('toggleBalances'),
                            tooltip: hidden ? l10n.showBalances : l10n.hideBalances,
                            onPressed: onToggleHidden,
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(32, 32),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(
                              hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.navy200,
                              size: 20,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          Money.currencyCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _AnimatedAmount(
                      key: const Key('balanceAmount'),
                      sen: balanceSen,
                      hidden: hidden,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.thisMonth,
                    style: const TextStyle(
                      color: AppColors.navy200,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.south_west_rounded,
                          label: l10n.income,
                          sen: monthTotals.incomeSen,
                          hidden: hidden,
                          color: AppColors.emerald300,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.north_east_rounded,
                          label: l10n.expense,
                          sen: monthTotals.expenseSen,
                          hidden: hidden,
                          color: const Color(0xFFFDA4AF),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.sen,
    required this.color,
    required this.hidden,
  });

  final IconData icon;
  final String label;
  final int sen;
  final bool hidden;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.18), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: AppColors.navy200, fontSize: 11)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hidden ? Money.hidden : Money.format(sen),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Counts up to [sen]. Interpolates integers only, so every frame shows an
/// exact sen value.
class _AnimatedAmount extends StatelessWidget {
  const _AnimatedAmount({super.key, required this.sen, required this.style, required this.hidden});

  final int sen;
  final TextStyle style;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (hidden) return Text(Money.hidden, style: style);
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: sen),
      duration: context.motion(const Duration(milliseconds: 900)),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Text(Money.format(value), style: style),
    );
  }
}
