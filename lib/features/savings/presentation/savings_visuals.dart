import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/region/country.dart';
import '../../../core/utils/date_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/goal.dart';
import '../domain/savings_account.dart';

extension GoalKindVisuals on GoalKind {
  IconData get icon => switch (this) {
    GoalKind.emergency => Icons.health_and_safety_rounded,
    GoalKind.hariRaya => Region.hariRaya ? Icons.nightlight_round : Icons.celebration_rounded,
    GoalKind.wedding => Icons.favorite_rounded,
    GoalKind.hajj => Icons.mosque_rounded,
    GoalKind.house => Icons.home_rounded,
    GoalKind.education => Icons.school_rounded,
    GoalKind.travel => Icons.flight_takeoff_rounded,
    GoalKind.vehicle => Icons.directions_car_rounded,
    GoalKind.gadget => Icons.devices_rounded,
    GoalKind.other => Icons.savings_rounded,
  };

  Color get color => switch (this) {
    GoalKind.emergency => const Color(0xFFF59E0B),
    GoalKind.hariRaya => const Color(0xFF10B981),
    GoalKind.wedding => const Color(0xFFEC4899),
    GoalKind.hajj => const Color(0xFF0D9488),
    GoalKind.house => const Color(0xFF3B82F6),
    GoalKind.education => const Color(0xFF6366F1),
    GoalKind.travel => const Color(0xFF0EA5E9),
    GoalKind.vehicle => const Color(0xFFF97316),
    GoalKind.gadget => const Color(0xFF8B5CF6),
    GoalKind.other => const Color(0xFF64748B),
  };

  String label(AppLocalizations l10n) => switch (this) {
    GoalKind.emergency => l10n.goalKindEmergency,
    GoalKind.hariRaya => Region.hariRaya ? l10n.goalKindHariRaya : l10n.goalKindFestive,
    GoalKind.wedding => l10n.goalKindWedding,
    GoalKind.hajj => l10n.goalKindHajj,
    GoalKind.house => l10n.goalKindHouse,
    GoalKind.education => l10n.goalKindEducation,
    GoalKind.travel => l10n.goalKindTravel,
    GoalKind.vehicle => l10n.goalKindVehicle,
    GoalKind.gadget => l10n.goalKindGadget,
    GoalKind.other => l10n.goalKindOther,
  };
}

extension SavingsAccountKindVisuals on SavingsAccountKind {
  IconData get icon => switch (this) {
    SavingsAccountKind.asb => Icons.trending_up_rounded,
    SavingsAccountKind.tabungHaji => Icons.mosque_rounded,
    SavingsAccountKind.epf => Icons.elderly_rounded,
    SavingsAccountKind.sspn => Icons.school_rounded,
    SavingsAccountKind.prs => Icons.beach_access_rounded,
    SavingsAccountKind.retirement => Icons.chair_rounded,
    SavingsAccountKind.investment => Icons.show_chart_rounded,
    SavingsAccountKind.fixedDeposit => Icons.lock_clock_rounded,
    SavingsAccountKind.education => Icons.menu_book_rounded,
    SavingsAccountKind.other => Icons.account_balance_rounded,
  };

  Color get color => switch (this) {
    SavingsAccountKind.asb => const Color(0xFFCA8A04),
    SavingsAccountKind.tabungHaji => const Color(0xFF059669),
    SavingsAccountKind.epf => const Color(0xFF2563EB),
    SavingsAccountKind.sspn => const Color(0xFF7C3AED),
    SavingsAccountKind.prs => const Color(0xFF0891B2),
    SavingsAccountKind.retirement => const Color(0xFF2563EB),
    SavingsAccountKind.investment => const Color(0xFFCA8A04),
    SavingsAccountKind.fixedDeposit => const Color(0xFF0D9488),
    SavingsAccountKind.education => const Color(0xFF7C3AED),
    SavingsAccountKind.other => const Color(0xFF64748B),
  };

  String label(AppLocalizations l10n) => switch (this) {
    SavingsAccountKind.asb => l10n.accountKindAsb,
    SavingsAccountKind.tabungHaji => l10n.accountKindTabungHaji,
    SavingsAccountKind.epf => l10n.accountKindEpf,
    SavingsAccountKind.sspn => l10n.accountKindSspn,
    SavingsAccountKind.prs => l10n.accountKindPrs,
    SavingsAccountKind.retirement => l10n.accountKindRetirement,
    SavingsAccountKind.investment => l10n.accountKindInvestment,
    SavingsAccountKind.fixedDeposit => l10n.accountKindFixedDeposit,
    SavingsAccountKind.education => l10n.accountKindEducation,
    SavingsAccountKind.other => l10n.accountKindOther,
  };
}

extension SavingsAccountVisuals on SavingsAccount {
  /// The user's name for it, else the scheme's name.
  String title(AppLocalizations l10n) => name ?? kind.label(l10n);

  /// The scheme's name under a custom name, e.g. "ASB" under "ASB for Aisyah".
  String? subtitle(AppLocalizations l10n) =>
      name == null || kind == SavingsAccountKind.other ? null : kind.label(l10n);
}

/// "15 Mar 2027" for a `yyyymmdd` day.
String dayLabel(BuildContext context, int dateKey) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(AppDates.fromDateKey(dateKey));

/// A rounded square with an icon in a tint of [color].
class SavingsAvatar extends StatelessWidget {
  const SavingsAvatar({super.key, required this.icon, required this.color, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// A rounded progress bar.
class GoalProgressBar extends StatelessWidget {
  const GoalProgressBar({super.key, required this.fraction, required this.color, this.height = 8});

  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: fraction.clamp(0, 1),
        minHeight: height,
        color: color,
        backgroundColor: color.withValues(alpha: 0.14),
      ),
    );
  }
}
