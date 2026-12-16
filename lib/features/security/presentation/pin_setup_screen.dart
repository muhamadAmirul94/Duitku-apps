import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../application/app_lock.dart';
import '../domain/pin.dart';
import 'pin_pad.dart';

/// What the PIN screen is for. Pops `true` when done.
enum PinFlow {
  /// Choose a PIN and turn the lock on.
  create,

  /// Enter the current PIN, then choose a new one.
  change,

  /// Enter the current PIN (to turn the lock off).
  verify;

  static PinFlow fromName(String? name) => values.firstWhere((f) => f.name == name, orElse: () => create);
}

enum _Step { current, choose, confirm }

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key, required this.flow});

  final PinFlow flow;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  late _Step _step = widget.flow == PinFlow.create ? _Step.choose : _Step.current;
  String? _chosen;
  String? _message;
  bool _error = false;

  void _show(String? message, {bool error = false}) => setState(() {
    _message = message;
    _error = error;
  });

  Future<void> _entered(String pin) async {
    final l10n = AppLocalizations.of(context);
    final lock = ref.read(appLockProvider.notifier);
    switch (_step) {
      case _Step.current:
        final result = await lock.checkPin(pin);
        if (!mounted) return;
        if (result == PinCheck.ok) {
          if (widget.flow == PinFlow.verify) {
            context.pop(true);
          } else {
            _step = _Step.choose;
            _show(null);
          }
        } else {
          final wait = lock.waitLeft();
          _show(wait != null ? l10n.pinWait(formatWait(wait)) : l10n.pinWrong, error: true);
        }
      case _Step.choose:
        if (!isAcceptablePin(pin)) {
          _show(l10n.pinTooSimple, error: true);
          return;
        }
        _chosen = pin;
        _step = _Step.confirm;
        _show(null);
      case _Step.confirm:
        if (pin != _chosen) {
          _chosen = null;
          _step = _Step.choose;
          _show(l10n.pinMismatch, error: true);
          return;
        }
        await lock.setPin(pin);
        if (mounted) context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = switch (_step) {
      _Step.current => l10n.pinCurrentTitle,
      _Step.choose => widget.flow == PinFlow.change ? l10n.pinNewTitle : l10n.pinCreateTitle,
      _Step.confirm => l10n.pinConfirmTitle,
    };
    final hint = _step == _Step.choose && _message == null ? l10n.pinHint : _message;
    return Scaffold(
      appBar: AppBar(title: Text(widget.flow == PinFlow.change ? l10n.changePin : l10n.appLock)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: PinEntry(
                    key: ValueKey(_step),
                    title: title,
                    message: hint,
                    error: _error,
                    onCompleted: _entered,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
