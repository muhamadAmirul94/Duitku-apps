import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;

import '../core/database/app_database.dart';
import '../core/database/encrypted_database.dart';
import '../core/security/secure_store.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/brand_mark.dart';
import '../features/security/data/lock_store.dart';
import '../l10n/generated/app_localizations.dart';

/// Shown instead of the app when the database cannot be opened. Explains
/// what happened and offers to try again or to erase and start again.
class DatabaseErrorApp extends StatelessWidget {
  const DatabaseErrorApp({super.key, required this.keyLost, required this.onRetry});

  /// The database key is gone, so the data cannot be read again.
  final bool keyLost;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      // Bahasa Melayu unless the phone is in English, as in the app.
      localeResolutionCallback: (locale, _) =>
          locale?.languageCode == 'en' ? const Locale('en') : const Locale('ms'),
      home: _ErrorScreen(keyLost: keyLost, onRetry: onRetry),
    );
  }
}

class _ErrorScreen extends StatefulWidget {
  const _ErrorScreen({required this.keyLost, required this.onRetry});

  final bool keyLost;
  final VoidCallback onRetry;

  @override
  State<_ErrorScreen> createState() => _ErrorScreenState();
}

class _ErrorScreenState extends State<_ErrorScreen> {
  bool _busy = false;

  Future<void> _erase() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: Theme.of(context).colorScheme.error),
        title: Text(l10n.deleteAllDataTitle),
        content: Text(l10n.deleteAllDataBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.deleteAllDataConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      final path = p.join(await cipher.getDatabasesPath(), AppDatabase.fileName);
      for (final suffix in const ['', '-journal', '-wal', '-shm']) {
        final f = File('$path$suffix');
        if (f.existsSync()) f.deleteSync();
      }
      const store = DeviceSecureStore();
      await store.delete(EncryptedDatabase.keyName);
      await LockStore(store).clear();
      // Receipt photos belong to the erased transactions.
      final receipts = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'receipts'));
      if (receipts.existsSync()) receipts.deleteSync(recursive: true);
    } catch (_) {
      // Start again anyway; the next attempt reports any remaining problem.
    }
    widget.onRetry();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
          children: [
            const Align(alignment: Alignment.centerLeft, child: BrandMark(size: 56)),
            const SizedBox(height: 28),
            Text(
              l10n.dbErrorTitle,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              widget.keyLost ? l10n.dbErrorKeyBody : l10n.dbErrorOtherBody,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.dbErrorHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText, height: 1.45),
            ),
            const SizedBox(height: 32),
            FilledButton(onPressed: _busy ? null : widget.onRetry, child: Text(l10n.dbErrorRetry)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _erase,
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
              child: Text(l10n.dbErrorErase),
            ),
          ],
        ),
      ),
    );
  }
}
