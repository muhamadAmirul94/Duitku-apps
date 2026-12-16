import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/ads_controller.dart';
import '../application/ads_platform.dart';

/// An AdMob banner for free users, labelled as an ad. Shows nothing for
/// Premium users, before consent, offline or when no ad loads. Only used at
/// the end of read-only screens, never on screens where data is entered.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key});

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> {
  LoadedBanner? _banner;
  bool _loading = false;

  Future<void> _load(int width) async {
    _loading = true;
    final ads = ref.read(adsProvider);
    LoadedBanner? banner;
    try {
      banner = await ref.read(adsPlatformProvider).loadBanner(ads.units.banner, width);
    } catch (_) {
      banner = null;
    }
    if (!mounted || !ref.read(showBannersProvider)) {
      banner?.dispose();
      return;
    }
    setState(() => _banner = banner);
  }

  void _drop() {
    _banner?.dispose();
    _banner = null;
    _loading = false;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(showBannersProvider)) {
      if (_banner != null || _loading) _drop();
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_loading) _load(constraints.maxWidth.floor());
        final banner = _banner;
        if (banner == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Column(
            children: [
              Text(
                AppLocalizations.of(context).adLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.finance.subtleText),
              ),
              const SizedBox(height: 6),
              SizedBox(width: banner.width, height: banner.height, child: banner.widget),
            ],
          ),
        );
      },
    );
  }
}
