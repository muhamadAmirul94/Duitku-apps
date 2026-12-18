import 'package:sqflite/sqflite.dart';

import '../../debts/data/debt_repository.dart';
import '../../wallets/domain/wallet.dart';
import '../domain/net_worth.dart';

/// Reads everything net worth is worked out from. Read-only.
class NetWorthRepository {
  NetWorthRepository(this._db);

  final Database _db;

  Future<NetWorthInputs> inputs(DateTime now) async {
    final card = WalletKind.creditCard.dbValue;
    final walletRows = await _db.query('wallets', columns: ['id', 'kind', 'opening_balance_sen']);
    final isCard = {for (final w in walletRows) w['id']! as int: w['kind'] == card};
    var opening = 0;
    var cardOpening = 0;
    for (final w in walletRows) {
      final sen = w['opening_balance_sen']! as int;
      if (isCard[w['id']]!) {
        cardOpening += sen;
      } else {
        opening += sen;
      }
    }
    final wallet = <DatedAmount>[];
    final cards = <DatedAmount>[];
    for (final t in await _db.query(
      'transactions',
      columns: ['wallet_id', 'type', 'amount_sen', 'occurred_at'],
    )) {
      final sen = t['amount_sen']! as int;
      final m = DatedAmount(_at(t['occurred_at']), t['type'] == 'income' ? sen : -sen);
      (isCard[t['wallet_id']] == true ? cards : wallet).add(m);
    }
    // Transfers inside a group cancel out; between groups they move money from one to the other.
    for (final x in await _db.query(
      'transfers',
      columns: ['from_wallet_id', 'to_wallet_id', 'amount_sen', 'occurred_at'],
    )) {
      final fromCard = isCard[x['from_wallet_id']] == true;
      final toCard = isCard[x['to_wallet_id']] == true;
      if (fromCard == toCard) continue;
      final at = _at(x['occurred_at']);
      final sen = x['amount_sen']! as int;
      (fromCard ? cards : wallet).add(DatedAmount(at, -sen));
      (toCard ? cards : wallet).add(DatedAmount(at, sen));
    }

    final savings = await _series(
      'SELECT account_id AS owner, recorded_on, balance_sen AS sen FROM savings_balances',
    );
    final assetKinds = {
      for (final a in await _db.query('assets', columns: ['id', 'kind']))
        a['id']! as int: a['kind']! as String,
    };
    final assetValues = await _series(
      'SELECT asset_id AS owner, recorded_on, value_sen AS sen FROM asset_values',
    );
    final assets = <ValueSeries>[];
    final liabilities = <ValueSeries>[];
    for (final MapEntry(key: id, value: kind) in assetKinds.entries) {
      final series = ValueSeries(assetValues[id] ?? const []);
      (kind == 'loan' || kind == 'other_liability' ? liabilities : assets).add(series);
    }

    // Sold or closed assets keep their history (their value is 0 from the day they closed).
    // Credit cards are counted through their wallet; archived debts leave every total.
    final statuses = await DebtRepository(_db).statuses(now);
    final debts = <DebtTrack>[];
    for (final s in statuses) {
      final d = s.debt;
      if (d.isArchived || d.followsCard) continue;
      final row = (await _db.query(
        'debts',
        columns: ['balance_sen', 'balance_at', 'balance_after_id', 'created_at'],
        where: 'id = ?',
        whereArgs: [d.id],
      )).first;
      final repayments = await _db.query(
        'transactions',
        columns: ['amount_sen', 'occurred_at'],
        where: 'debt_id = ? AND id > ? AND type = ?',
        whereArgs: [d.id, row['balance_after_id'], d.isLent ? 'income' : 'expense'],
      );
      debts.add(
        DebtTrack(
          isLent: d.isLent,
          balanceSen: row['balance_sen']! as int,
          balanceAt: _at(row['balance_at']),
          addedAt: _at(row['created_at']),
          repayments: [
            for (final r in repayments) DatedAmount(_at(r['occurred_at']), r['amount_sen']! as int),
          ],
          outstandingSen: s.outstandingSen,
        ),
      );
    }

    return NetWorthInputs(
      wallets: WalletTrack(openingSen: opening, movements: wallet),
      cards: WalletTrack(openingSen: cardOpening, movements: cards),
      savings: [for (final records in savings.values) ValueSeries(records)],
      assets: assets,
      liabilities: liabilities,
      debts: debts,
    );
  }

  Future<Map<int, List<(int, int)>>> _series(String sql) async {
    final result = <int, List<(int, int)>>{};
    for (final r in await _db.rawQuery(sql)) {
      (result[r['owner']! as int] ??= []).add((r['recorded_on']! as int, r['sen']! as int));
    }
    return result;
  }

  static DateTime _at(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms! as int);
}
