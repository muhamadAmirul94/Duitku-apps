import 'package:material_ui/material_ui.dart';

/// The MyBudgetly logo: the owner's MB tile (assets/branding/logo.png, made from
/// logo_source.png by tool/generate_icons.py).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72});

  static const asset = 'assets/branding/logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'MyBudgetly',
    );
  }
}
