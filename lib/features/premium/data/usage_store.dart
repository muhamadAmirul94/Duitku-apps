import '../../../core/security/secure_store.dart';
import '../domain/premium.dart';

/// Free-tier counters, kept in secure storage rather than the database so that
/// restoring a backup or erasing data does not reset them.
class UsageStore {
  const UsageStore(this._store);

  final SecureStore _store;

  static const _month = 'usage_scan_month';
  static const _used = 'usage_scan_used';
  static const _bonus = 'usage_scan_bonus';
  static const _pdf = 'usage_pdf_credits';

  Future<Usage> load(int month) async {
    final stored = int.tryParse(await _store.read(_month) ?? '');
    final scans = stored == null
        ? ScanAllowance(month: month)
        : ScanAllowance(
            month: stored,
            used: int.tryParse(await _store.read(_used) ?? '') ?? 0,
            bonus: int.tryParse(await _store.read(_bonus) ?? '') ?? 0,
          ).inMonth(month);
    final pdf = int.tryParse(await _store.read(_pdf) ?? '') ?? 0;
    return Usage(scans: scans, pdfCredits: pdf < 0 ? 0 : pdf);
  }

  Future<void> save(Usage usage) async {
    await _store.write(_month, '${usage.scans.month}');
    await _store.write(_used, '${usage.scans.used}');
    await _store.write(_bonus, '${usage.scans.bonus}');
    await _store.write(_pdf, '${usage.pdfCredits}');
  }
}
