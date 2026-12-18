import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/health.dart';

/// Words and colours for the health score. Neutral: the band describes the records, not the user.
extension HealthText on AppLocalizations {
  String band(HealthBand band) => switch (band) {
    HealthBand.strong => healthBandStrong,
    HealthBand.steady => healthBandSteady,
    HealthBand.building => healthBandBuilding,
    HealthBand.attention => healthBandAttention,
  };

  String partTitle(HealthPart part) => switch (part) {
    HealthPart.savingsRate => healthSavingsTitle,
    HealthPart.debtLoad => healthDebtTitle,
    HealthPart.emergencyFund => healthEmergencyTitle,
    HealthPart.budgets => healthBudgetsTitle,
  };

  String partHelp(HealthPart part) => switch (part) {
    HealthPart.savingsRate => healthSavingsHelp,
    HealthPart.debtLoad => healthDebtHelp,
    HealthPart.emergencyFund => healthEmergencyHelp,
    HealthPart.budgets => healthBudgetsHelp,
  };

  /// What was measured, or why it was not.
  String partValue(HealthComponent c, String locale) {
    final value = c.value;
    if (value == null) {
      return switch (c.part) {
        HealthPart.savingsRate => healthSavingsUnavailable,
        HealthPart.debtLoad => healthDebtUnavailable,
        HealthPart.emergencyFund => healthEmergencyUnavailable,
        HealthPart.budgets => healthBudgetsUnavailable,
      };
    }
    // Ratios are display-only here; every sum behind them is integer sen.
    final percent = NumberFormat.decimalPercentPattern(locale: locale, decimalDigits: 1);
    return switch (c.part) {
      HealthPart.savingsRate => healthSavingsValue(percent.format(value / 10000)),
      HealthPart.debtLoad => value == 0 ? healthDebtNone : healthDebtValue(percent.format(value / 10000)),
      HealthPart.emergencyFund => healthEmergencyValue(
        NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: 1).format(value / 100),
      ),
      HealthPart.budgets => healthBudgetsValue(NumberFormat.percentPattern(locale).format(value / 100)),
    };
  }
}

Color healthColor(BuildContext context, int score) {
  if (score >= 60) return context.finance.income;
  if (score >= 40) return context.finance.warning;
  return context.finance.expense;
}
