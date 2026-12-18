import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/asset.dart';

extension AssetKindVisuals on AssetKind {
  IconData get icon => switch (this) {
    AssetKind.property => Icons.home_work_rounded,
    AssetKind.vehicle => Icons.directions_car_rounded,
    AssetKind.investment => Icons.show_chart_rounded,
    AssetKind.gold => Icons.workspace_premium_rounded,
    AssetKind.business => Icons.storefront_rounded,
    AssetKind.valuables => Icons.diamond_rounded,
    AssetKind.otherAsset => Icons.category_rounded,
    AssetKind.loan => Icons.request_quote_rounded,
    AssetKind.otherLiability => Icons.receipt_long_rounded,
  };

  Color get color => switch (this) {
    AssetKind.property => const Color(0xFF3B82F6),
    AssetKind.vehicle => const Color(0xFFF97316),
    AssetKind.investment => const Color(0xFF10B981),
    AssetKind.gold => const Color(0xFFD4A017),
    AssetKind.business => const Color(0xFF8B5CF6),
    AssetKind.valuables => const Color(0xFFEC4899),
    AssetKind.otherAsset => const Color(0xFF64748B),
    AssetKind.loan => const Color(0xFFEF4444),
    AssetKind.otherLiability => const Color(0xFFF43F5E),
  };

  String label(AppLocalizations l10n) => switch (this) {
    AssetKind.property => l10n.assetKindProperty,
    AssetKind.vehicle => l10n.assetKindVehicle,
    AssetKind.investment => l10n.assetKindInvestment,
    AssetKind.gold => l10n.assetKindGold,
    AssetKind.business => l10n.assetKindBusiness,
    AssetKind.valuables => l10n.assetKindValuables,
    AssetKind.otherAsset => l10n.assetKindOtherAsset,
    AssetKind.loan => l10n.assetKindLoan,
    AssetKind.otherLiability => l10n.assetKindOtherLiability,
  };
}
