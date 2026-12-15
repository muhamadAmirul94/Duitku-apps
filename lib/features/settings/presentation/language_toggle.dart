import 'package:material_ui/material_ui.dart';

import '../domain/app_settings.dart';

/// Compact BM / EN switch.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, required this.value, required this.onChanged});

  final AppLanguage value;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppLanguage>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      segments: const [
        ButtonSegment(value: AppLanguage.malay, label: Text('BM')),
        ButtonSegment(value: AppLanguage.english, label: Text('EN')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
