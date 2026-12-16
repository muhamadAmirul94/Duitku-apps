import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../receipts/application/receipt_providers.dart';
import '../../receipts/domain/receipt.dart';
import '../application/backup_service.dart';
import '../domain/backup_codec.dart';

String formatBackupTime(BuildContext context, DateTime t) {
  final locale = Localizations.localeOf(context).toString();
  return '${DateFormat.yMMMd(locale).format(t)}, ${DateFormat.Hm(locale).format(t)}';
}

/// Encrypted backup to a file the user keeps, and restore from one.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  String? _busy;

  Future<void> _backup() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final usage = ref.read(receiptUsageProvider).value;
    final choice = await showModalBottomSheet<_BackupChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _BackupSheet(receiptCount: usage?.count ?? 0, receiptBytes: usage?.totalBytes ?? 0),
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = l10n.backupCreating);
    try {
      final actions = ref.read(backupActionsProvider);
      final file = await actions.create(password: choice.password, includeReceipts: choice.includeReceipts);
      if (choice.share) {
        await actions.share(file);
      } else if (await actions.save(file)) {
        messenger.showMessage(l10n.backupSaved);
      }
    } catch (_) {
      messenger.showMessage(l10n.backupFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(backupActionsProvider);
    final bytes = await actions.pick();
    if (bytes == null || !mounted) return;
    if (!BackupCodec.looksLikeBackup(bytes)) {
      messenger.showMessage(l10n.restoreNotBackup);
      return;
    }
    final contents = await showDialog<BackupContents>(
      context: context,
      builder: (_) => _PasswordDialog(open: (password) => actions.open(bytes, password)),
    );
    if (contents == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.restore_rounded, color: Theme.of(context).colorScheme.primary),
        title: Text(l10n.restoreConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.restoreMadeOn(formatBackupTime(context, contents.createdAt)),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.restoreTransactions(contents.count('transactions'))} · '
              '${l10n.receiptCount(contents.receipts.length)}',
            ),
            const SizedBox(height: 16),
            Text(l10n.restoreWarning),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            key: const Key('restoreConfirm'),
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.restoreConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = l10n.restoring);
    try {
      await actions.restore(contents);
      messenger.showMessage(l10n.restoreDone);
    } catch (_) {
      messenger.showMessage(l10n.restoreFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final last = ref.watch(lastBackupProvider).value;
    final busy = _busy != null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.cloud_done_outlined, color: theme.colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          last == null ? l10n.backupNever : l10n.backupLast(formatBackupTime(context, last)),
                          key: const Key('lastBackup'),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(l10n.backupIntro, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('backupNow'),
                      onPressed: busy ? null : _backup,
                      icon: const Icon(Icons.backup_outlined),
                      label: Text(l10n.backupNow),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('restoreBackup'),
                      onPressed: busy ? null : _restore,
                      icon: const Icon(Icons.settings_backup_restore_rounded),
                      label: Text(l10n.backupRestore),
                    ),
                  ),
                  if (busy) ...[
                    const SizedBox(height: 18),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(_busy!, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: context.finance.subtleText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.backupDriveNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.finance.subtleText,
                      height: 1.4,
                    ),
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

class _BackupChoice {
  const _BackupChoice({required this.password, required this.includeReceipts, required this.share});

  final String password;
  final bool includeReceipts;
  final bool share;
}

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({required this.receiptCount, required this.receiptBytes});

  final int receiptCount;
  final int receiptBytes;

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _show = false;
  bool _receipts = true;

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  void _submit({required bool share}) {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _BackupChoice(
        password: _password.text,
        includeReceipts: _receipts && widget.receiptCount > 0,
        share: share,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.backupPasswordTitle,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.backupPasswordWarning,
                style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText, height: 1.4),
              ),
              const SizedBox(height: 18),
              TextFormField(
                key: const Key('backupPassword'),
                controller: _password,
                obscureText: !_show,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.backupPassword,
                  prefixIcon: const Icon(Icons.key_outlined),
                  suffixIcon: IconButton(
                    tooltip: l10n.backupShowPassword,
                    icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _show = !_show),
                  ),
                ),
                validator: (v) => (v ?? '').length < 8 ? l10n.backupPasswordShort : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('backupPasswordAgain'),
                controller: _again,
                obscureText: !_show,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.backupPasswordAgain,
                  prefixIcon: const Icon(Icons.key_outlined),
                ),
                validator: (v) => v != _password.text ? l10n.backupPasswordMismatch : null,
              ),
              if (widget.receiptCount > 0) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('includeReceipts'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.backupIncludeReceipts),
                  subtitle: Text(
                    '${l10n.receiptCount(widget.receiptCount)} · ${formatBytes(widget.receiptBytes)}',
                  ),
                  value: _receipts,
                  onChanged: (v) => setState(() => _receipts = v),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('backupSave'),
                  onPressed: () => _submit(share: false),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(l10n.backupSave),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('backupShare'),
                  onPressed: () => _submit(share: true),
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l10n.backupShare),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for the backup password and decrypts the backup, staying open with
/// a message when the password is wrong.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.open});

  final Future<BackupContents> Function(String password) open;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final contents = await widget.open(_password.text);
      if (mounted) Navigator.pop(context, contents);
    } on BackupWrongPassword {
      if (mounted) setState(() => _error = l10n.restoreWrongPassword);
    } on BackupTooNew {
      if (mounted) setState(() => _error = l10n.restoreTooNew);
    } catch (_) {
      if (mounted) setState(() => _error = l10n.restoreNotBackup);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.restorePasswordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('restorePassword'),
            controller: _password,
            obscureText: true,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_busy,
            onSubmitted: (_) => _open(),
            decoration: InputDecoration(labelText: l10n.backupPassword, errorText: _error, errorMaxLines: 3),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(l10n.restoreReading, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l10n.cancel)),
        TextButton(
          key: const Key('restoreOpen'),
          onPressed: _busy ? null : _open,
          child: Text(l10n.restoreOpen),
        ),
      ],
    );
  }
}
