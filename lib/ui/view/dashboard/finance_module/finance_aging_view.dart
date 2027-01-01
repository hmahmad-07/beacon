import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../stock_module/stock_parts.dart' show StockRows, stockWhen;
import 'finance_accounts_view.dart';
import 'finance_vouchers_view.dart';
import '../../../../core/network/api_paths.dart';

const _groups = [
  ('d30', 'Up to 30 days'),
  ('d60', '31 to 60 days'),
  ('d90', '61 to 90 days'),
  ('older', 'Older than 90 days'),
];

const _words = {
  'clients': ('To receive', 'Clients owe us', 'last paid'),
  'suppliers': ('To pay', 'We owe suppliers', 'last paid'),
};

const _rule = 'A payment is counted against the oldest bill first.';

/// "1 day", "46 days".
String _days(int n) => salesCount(n, 'day');

/// The amount of each age with its part of the whole.
List<Widget> _ages(HrView v, J sums, num open, {void Function(String group, String name)? onTap}) => [
  for (final (key, name) in _groups)
    if ((sums.n(key) ?? 0) >= .5)
      AppTile(
        leading: TileIcon(
          key == 'older' ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.clock_fill,
          color: v.accent,
        ),
        title: name,
        value: hrMoney(sums.n(key)),
        valueNote: open <= 0 ? null : '${(100 * sums.n(key)! / open).toStringAsFixed(1)}%',
        onTap: onTap == null ? null : () => onTap(key, name),
      ),
];

/// How long the money of clients or suppliers has been waiting. With a [group] only what is of that age.
Widget financeAgingPage(HrScope scope, String kind, {(String, String)? group}) {
  final (title, label, paid) = _words[kind]!;
  final key = group?.$1 ?? 'open';
  return HrPage(
    scope: scope,
    report: Report.aging,
    query: {'kind': kind},
    title: group?.$2 ?? '$title, by age',
    search: 'Search a name',
    children: (v) {
      final s = v.summary;
      final all = [
        for (final p in v.body.l('data'))
          if ((p.n(key) ?? 0) >= .5) p,
      ];
      if (group != null) all.sort((a, b) => b.n(key)!.compareTo(a.n(key)!));
      return [
        SalesFigure.of(
          v.accent,
          label: group == null ? '$label ${stockWhen(scope)}' : '$title, ${group.$2.toLowerCase()}',
          value: hrPkr(s.n(key)),
          note: hrPeopleOf(all.length, kind),
        ),
        if (group == null) ...[
          SalesList(
            _ages(
              v,
              s,
              s.n('open') ?? 0,
              onTap: (key, name) => pushHr(financeAgingPage(scope, kind, group: (key, name))),
            ),
            empty: 'Nothing is open.',
          ),
          const SalesBlock(RemarkBox(_rule)),
        ],
        const HrSearchPlace(),
        Heading(group == null ? 'Longest waiting first' : 'Highest amount first'),
        StockRows(
          v.found(all),
          (p) => AppTile(
            title: plainName(p.s('name')),
            note: [
              _days(p.i('days')),
              if (p.has('paid')) '$paid ${dayText(p.s('paid'), 'd MMM yyyy')}' else 'nothing paid yet',
            ].join(' · '),
            noteLines: 1,
            value: hrMoney(p.n(key)),
            onTap: () => pushHr(_agePartyPage(scope, kind, p)),
          ),
          empty: v.search.isEmpty ? 'Nobody.' : 'Nobody found.',
        ),
      ];
    },
    pdf: (v) => (
      facts: [
        (label, hrPkr(v.summary.n('open'))),
        for (final (key, name) in _groups) (name, hrMoney(v.summary.n(key))),
      ],
      tables: [
        SalesTable(
          title,
          [
            const SalesColumn('Name', flex: 5),
            const SalesColumn('Last paid', flex: 2.2),
            for (final (_, name) in _groups)
              SalesColumn(
                name.replaceFirst('Up to ', '0 to ').replaceFirst('Older than', 'Over'),
                flex: 2.2,
                right: true,
              ),
            const SalesColumn('Total', flex: 2.2, right: true),
          ],
          [
            for (final p in v.body.l('data'))
              if ((p.n(key) ?? 0) >= .5)
                [
                  plainName(p.s('name')),
                  dayText(p.s('paid'), 'd MMM yyyy'),
                  for (final (key, _) in _groups) hrMoney(p.n(key)),
                  hrMoney(p.n('open')),
                ],
          ],
          total: group != null
              ? null
              : ['Total', '', for (final (key, _) in _groups) hrMoney(v.summary.n(key)), hrMoney(v.summary.n('open'))],
        ),
      ],
      note: _rule,
    ),
  );
}

/// The entries of one client or supplier that are still open.
Widget _agePartyPage(HrScope scope, String kind, J party) {
  final (_, label, _) = _words[kind]!;
  final id = party.s('party') ?? '';
  return HrPage(
    scope: scope,
    report: Report.aging,
    query: {'kind': kind, 'party': id.isEmpty ? '-' : id},
    title: plainName(party.s('name')),
    children: (v) {
      final rows = v.body.l('data'), p = rows.isEmpty ? const J({}) : rows.first;
      return [
        SalesFigure.of(
          v.accent,
          label: '$label ${stockWhen(scope)}',
          value: hrPkr(p.n('open') ?? 0),
          note: rows.isEmpty
              ? ''
              : 'The oldest part is from ${dayText(p.s('since'), 'd MMM yyyy')}, ${_days(p.i('days'))}',
        ),
        SalesList([
          ..._ages(v, p, p.n('open') ?? 0),
          if (p.has('paid'))
            AppTile(
              leading: TileIcon(CupertinoIcons.money_dollar_circle_fill, color: v.accent),
              title: 'Last payment',
              note: dayText(p.s('paid'), 'd MMM yyyy'),
              value: hrMoney(p.n('paid_amount')),
            ),
          AppTile(
            leading: TileIcon(CupertinoIcons.book_fill, color: v.accent),
            title: 'Full ledger',
            note: 'Every entry of 12 months',
            onTap: () => pushHr(financePartyPage(scope, kind, party)),
          ),
        ], empty: ''),
        if (rows.isNotEmpty) ...[
          const Heading('Still open, oldest first'),
          StockRows(
            v.body.l('entries').reversed.toList(),
            (e) => AppTile(
              leading: SalesDayBadge(e.s('date') ?? '', v.accent),
              title: e.s('kind') == 'Opening balance' ? 'Opening balance' : plainName(e.s('text') ?? e.s('kind')),
              note: [
                _days(e.i('days')),
                if (e.n('open') != e.n('amount')) 'left of ${hrMoney(e.n('amount'))}',
              ].join(' · '),
              noteLines: 1,
              value: hrMoney(e.n('open')),
              onTap: () => pushHr(financeVoucherPage(scope, e.s('id') ?? '')),
            ),
            empty: '',
            inset: true,
          ),
          const SalesBlock(RemarkBox(_rule)),
        ],
      ];
    },
    pdf: (v) => (
      facts: [
        (label, hrPkr(v.summary.n('open'))),
        for (final (key, name) in _groups) (name, hrMoney(v.summary.n(key))),
      ],
      tables: [
        SalesTable(
          'Still open',
          const [
            SalesColumn('Date', flex: 2),
            SalesColumn('Text', flex: 5),
            SalesColumn('Days', right: true, flex: 1.2),
            SalesColumn('Amount', right: true),
            SalesColumn('Open', right: true),
          ],
          [
            for (final e in v.body.l('entries').reversed)
              [
                dayText(e.s('date'), 'd MMM yyyy'),
                e.s('text') ?? e.s('kind') ?? '',
                '${e.i('days')}',
                hrMoney(e.n('amount')),
                hrMoney(e.n('open')),
              ],
          ],
        ),
      ],
      note: _rule,
    ),
  );
}
