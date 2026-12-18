import 'package:material_ui/material_ui.dart';

import '../money/number_style.dart';

/// Which country-specific features a country turns on.
enum RegionTemplate {
  /// ASB, Tabung Haji, EPF / KWSP, SSPN and PRS savings, and "PTPTN" for student loans.
  malaysia,

  /// Universal account types only.
  universal,
}

/// A country the user can choose. It only suggests: language, currency and country are separate
/// settings, and choosing a country never converts or changes stored amounts.
@immutable
class Country {
  const Country(
    this.code,
    this.currencyCode, {
    this.numberStyle = NumberStyle.standard,
    this.symbolAfter = false,
    this.template = RegionTemplate.universal,
    this.hariRaya = false,
  });

  /// ISO 3166-1 alpha-2, stored in settings.
  final String code;

  /// The currency suggested on first run.
  final String currencyCode;

  /// How amounts are usually written there.
  final NumberStyle numberStyle;

  /// Whether the local currency's symbol goes after the amount ("1.234,56 €").
  final bool symbolAfter;
  final RegionTemplate template;

  /// Hari Raya is a major holiday, so the festive goal is called that.
  final bool hariRaya;

  static const malaysia = Country('MY', 'MYR', template: RegionTemplate.malaysia, hariRaya: true);

  /// Malaysia, the region, then the rest of the world (alphabetical by code within groups).
  static const all = [
    malaysia,
    Country('SG', 'SGD', hariRaya: true),
    Country('BN', 'BND', hariRaya: true),
    Country('ID', 'IDR', numberStyle: NumberStyle.dotComma, hariRaya: true),
    Country('TH', 'THB'),
    Country('PH', 'PHP'),
    Country('VN', 'VND', numberStyle: NumberStyle.dotComma, symbolAfter: true),
    Country('CN', 'CNY'),
    Country('HK', 'HKD'),
    Country('TW', 'TWD'),
    Country('JP', 'JPY'),
    Country('KR', 'KRW'),
    Country('IN', 'INR', numberStyle: NumberStyle.indian),
    Country('PK', 'PKR'),
    Country('BD', 'BDT', numberStyle: NumberStyle.indian),
    Country('SA', 'SAR'),
    Country('AE', 'AED'),
    Country('US', 'USD'),
    Country('GB', 'GBP'),
    Country('IE', 'EUR'),
    Country('DE', 'EUR', numberStyle: NumberStyle.dotComma, symbolAfter: true),
    Country('FR', 'EUR', numberStyle: NumberStyle.spaceComma, symbolAfter: true),
    Country('NL', 'EUR', numberStyle: NumberStyle.dotComma),
    Country('ES', 'EUR', numberStyle: NumberStyle.dotComma, symbolAfter: true),
    Country('IT', 'EUR', numberStyle: NumberStyle.dotComma, symbolAfter: true),
    Country('AU', 'AUD'),
    Country('NZ', 'NZD'),
    Country('CA', 'CAD'),
    Country('CH', 'CHF', numberStyle: NumberStyle.apostrophe),
  ];

  /// The country for [code], or null for "Global / other" (no code, or one not in the list).
  static Country? fromCode(String? code) {
    for (final c in all) {
      if (c.code == code) return c;
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is Country && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// The country the app is set to, held like `Money.currency` so labels can follow it without a
/// provider. Set by the settings controller when settings load or change.
abstract final class Region {
  /// Null for "Global / other".
  static Country? country;

  static RegionTemplate get template => country?.template ?? RegionTemplate.universal;

  static bool get isMalaysia => template == RegionTemplate.malaysia;

  /// Whether the festive savings goal is called "Hari Raya".
  static bool get hariRaya => country?.hariRaya ?? false;

  /// Back to Global. Tests that change the country call this when they finish.
  static void reset() => country = null;
}
