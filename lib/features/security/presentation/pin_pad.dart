import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/pin.dart';

/// Six dots that fill as digits are typed.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.filled, this.error = false});

  final int filled;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = error ? scheme.error : scheme.primary;
    return Semantics(
      label: '$filled / $kPinLength',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < kPinLength; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? on : Colors.transparent,
                border: Border.all(color: i < filled ? on : context.finance.subtleText, width: 1.6),
              ),
            ),
        ],
      ),
    );
  }
}

/// A PIN entry: title, dots, a message line and the number pad. Calls
/// [onCompleted] when six digits are typed, then clears them.
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.title,
    required this.onCompleted,
    this.message,
    this.error = false,
    this.enabled = true,
    this.extraKey,
  });

  final String title;
  final String? message;
  final bool error;
  final bool enabled;
  final Future<void> Function(String pin) onCompleted;

  /// Shown in the empty bottom-left slot of the pad (e.g. fingerprint).
  final Widget? extraKey;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  String _digits = '';
  bool _busy = false;

  Future<void> _add(String d) async {
    if (_busy || !widget.enabled || _digits.length >= kPinLength) return;
    HapticFeedback.selectionClick().ignore();
    setState(() => _digits += d);
    if (_digits.length == kPinLength) {
      _busy = true;
      final pin = _digits;
      try {
        await widget.onCompleted(pin);
      } finally {
        _busy = false;
        if (mounted) setState(() => _digits = '');
      }
    }
  }

  void _backspace() {
    if (_busy || _digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 22),
        PinDots(filled: _digits.length, error: widget.error),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: widget.message == null
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    widget.message!,
                    key: const Key('pinMessage'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: widget.error ? theme.colorScheme.error : context.finance.subtleText,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final d in row) _Key(digit: d, enabled: widget.enabled, onTap: () => _add(d))],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 88, height: 72, child: Center(child: widget.extraKey)),
            _Key(digit: '0', enabled: widget.enabled, onTap: () => _add('0')),
            SizedBox(
              width: 88,
              height: 72,
              child: Center(
                child: Semantics(
                  button: true,
                  label: l10n.pinDelete,
                  child: InkResponse(
                    key: const Key('pinBackspace'),
                    radius: 32,
                    onTap: _backspace,
                    child: const Padding(padding: EdgeInsets.all(14), child: Icon(Icons.backspace_outlined)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.digit, required this.enabled, required this.onTap});

  final String digit;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: enabled ? 0.7 : 0.3),
        shape: const CircleBorder(),
        child: InkWell(
          key: Key('pinKey_$digit'),
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(
              child: Text(
                digit,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: enabled ? null : theme.disabledColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "0:28" or "14:05".
String formatWait(Duration d) {
  final s = d.inSeconds + (d.inMilliseconds % 1000 > 0 ? 1 : 0);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
