import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/routes.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/cupertino.dart';
import '../../../parc/pdf_page.dart';
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_frame.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// "Paani", without the dot of the logo.
String salesBusinessName(SalesBusiness b) => b.label.replaceAll('.', '');

/// The PDF button of a sales page: opens the report in the app, where it can
/// be shared and printed. [make] asks for all rows, not only the page shown.
Widget salesPdfButton(
  String title,
  String name,
  Future<SalesPdf> Function() make,
) => RoundIcon(
  CupertinoIcons.doc_text,
  tooltip: 'PDF',
  onTap: () => AppRoutes.push(
    PdfPage(
      title: title,
      name: '${name.replaceAll(RegExp('[^A-Za-z0-9]+'), '-')}.pdf',
      load: () async => (await make()).build(),
    ),
  ),
);

/// The whole sales report of a period: outlets, days, products and who billed.
Future<SalesPdf> salesReportPdf(
  SalesBusiness business,
  SalesFilters f, {
  String? of,
}) async {
  final c = SalesController(business: business);
  final own = SalesFilters(
    shopId: f.shopId,
    salespersonId: f.salespersonId,
    clientId: f.clientId,
  ).withPeriodFrom(f);
  final everything =
      f.shopId == null && f.salespersonId == null && f.clientId == null;
  final answers = await Future.wait([
    c.fetch('activity', own.toQuery(page: 1, perPage: 1)),
    if (f.salespersonId == null) c.fetchAll('products', own.toQuery()),
    if (everything) c.fetchAll('salespersons', own.toQuery()),
  ]);
  final a = J.of(answers[0]), s = a.j('summary');
  return SalesPdf(
    business: salesBusinessName(business),
    title: of == null ? 'Sales report' : 'Sales report: $of',
    period: salesPeriodLabel(f),
    color: salesAccentFor(business).toARGB32(),
    facts: [
      ('Net sales', salesPkr(_n(s, 'sales_amount'))),
      ('Returns', salesMoney(_n(s, 'return_amount'))),
      ('Bills', '${s.i('order_count')}'),
      ('Clients', '${s.i('client_count')}'),
      ('Quantity', salesQty(_n(s, 'sales_quantity'))),
    ],
    tables: [
      SalesTable(
        'Sales by outlet',
        const [
          SalesColumn('Outlet', flex: 5),
          SalesColumn('Bills', right: true),
          SalesColumn('Clients', right: true),
          SalesColumn('Quantity', right: true),
          SalesColumn('Net sales', flex: 3, right: true),
        ],
        [
          for (final o in a.l('outlets'))
            [
              o.s('shop_name') ?? '-',
              '${o.i('order_count')}',
              '${o.i('client_count')}',
              salesQty(_n(o, 'sales_quantity')),
              salesMoney(_n(o, 'sales_amount')),
            ],
        ],
      ),
      SalesTable(
        'Day by day',
        const [
          SalesColumn('Day', flex: 5),
          SalesColumn('Bills', right: true),
          SalesColumn('Clients', right: true),
          SalesColumn('Quantity', right: true),
          SalesColumn('Net sales', flex: 3, right: true),
        ],
        [
          for (final d in a.l('days').reversed)
            [
              '${salesDayKeyFull(d.s('date') ?? '')}, ${salesWeekday(d.s('date') ?? '')}',
              '${d.i('order_count')}',
              '${d.i('client_count')}',
              salesQty(_n(d, 'sales_quantity')),
              salesMoney(_n(d, 'sales_amount')),
            ],
        ],
        total: [
          'Total',
          '${s.i('order_count')}',
          '${s.i('client_count')}',
          salesQty(_n(s, 'sales_quantity')),
          salesMoney(_n(s, 'sales_amount')),
        ],
      ),
      if (f.salespersonId == null) _productsTable(J.of(answers[1])),
      if (everything)
        SalesTable(
          'Who made the bills',
          const [
            SalesColumn('Name', flex: 5),
            SalesColumn('Bills', right: true),
            SalesColumn('Clients', right: true),
            SalesColumn('Net sales', flex: 3, right: true),
          ],
          [
            for (final p in J.of(answers[2]).l('data'))
              [
                p.s('salesperson_name') ?? '-',
                '${p.i('order_count')}',
                '${p.i('client_coverage')}',
                salesMoney(_n(p, 'sales_amount')),
              ],
          ],
        ),
    ],
  );
}

/// The bills of one day with their products.
Future<SalesPdf> salesBillsPdf(SalesBusiness business, SalesFilters f) async {
  final a = J.of(
    await SalesController(business: business).fetchAll('activity', f.toQuery()),
  );
  final s = a.j('summary');
  return SalesPdf(
    business: salesBusinessName(business),
    title: 'Bills of the day',
    period: salesPeriodLabel(f),
    color: salesAccentFor(business).toARGB32(),
    facts: [
      ('Net sales', salesPkr(_n(s, 'sales_amount'))),
      ('Returns', salesMoney(_n(s, 'return_amount'))),
      ('Bills', '${s.i('order_count')}'),
      ('Clients', '${s.i('client_count')}'),
    ],
    tables: [
      SalesTable(
        'Bills',
        const [
          SalesColumn('Bill', flex: 2),
          SalesColumn('Client', flex: 4),
          SalesColumn('Product', flex: 4),
          SalesColumn('Qty', flex: 1.4, right: true),
          SalesColumn('Rate', flex: 1.7, right: true),
          SalesColumn('Amount', flex: 2.2, right: true),
        ],
        [
          for (final b in a.l('data'))
            for (final (i, l) in b.l('items').indexed)
              [
                i == 0 ? b.s('bill_no') ?? '-' : '',
                i == 0 ? b.s('client_name') ?? '-' : '',
                l.s('name') ?? '-',
                salesQty(_n(l, 'quantity')),
                salesRateFormat.format(_n(l, 'rate')),
                salesMoney(_n(l, 'amount')),
              ],
        ],
        total: ['Total', '', '', '', '', salesMoney(_n(s, 'sales_amount'))],
      ),
    ],
  );
}

/// The clients of a list with their sales, [report] being the list's endpoint.
Future<SalesPdf> salesClientsPdf(
  SalesBusiness business,
  SalesFilters f,
  String report,
  String title,
) async {
  final a = J.of(
    await SalesController(business: business).fetchAll(report, f.toQuery()),
  );
  final s = a.j('summary');
  final rows = [
    for (final c in a.l('data'))
      if (c.i('order_count') > 0) c,
  ];
  return SalesPdf(
    business: salesBusinessName(business),
    title: title,
    period: salesPeriodLabel(f),
    color: salesAccentFor(business).toARGB32(),
    facts: [
      ('Net sales', salesPkr(_n(s, 'sales_amount'))),
      ('Clients who bought', '${rows.length}'),
      ('Quantity', salesQty(_n(s, 'sales_quantity'))),
    ],
    tables: [
      SalesTable(
        'Clients',
        const [
          SalesColumn('Code', flex: 2),
          SalesColumn('Client', flex: 5),
          SalesColumn('Bills', right: true, flex: 1.4),
          SalesColumn('Quantity', right: true),
          SalesColumn('Net sales', flex: 2.6, right: true),
        ],
        [
          for (final c in rows)
            [
              c.s('client_id') ?? '-',
              c.s('client_name') ?? '-',
              '${c.i('order_count')}',
              salesQty(_n(c, 'sales_quantity')),
              salesMoney(_n(c, 'sales_amount')),
            ],
        ],
        total: [
          'Total',
          '',
          '',
          salesQty(_n(s, 'sales_quantity')),
          salesMoney(_n(s, 'sales_amount')),
        ],
      ),
    ],
  );
}

double _n(J j, String key) => (j.n(key) ?? 0).toDouble();

SalesTable _productsTable(J body) => SalesTable(
  'Products',
  const [
    SalesColumn('Product', flex: 6),
    SalesColumn('Bills', right: true, flex: 1.5),
    SalesColumn('Quantity', right: true),
    SalesColumn('Net sales', flex: 3, right: true),
  ],
  [
    for (final p in body.l('data'))
      [
        p.s('name') ?? '-',
        '${p.i('order_count')}',
        salesQty(_n(p, 'sales_quantity')),
        salesMoney(_n(p, 'sales_amount')),
      ],
  ],
  total: [
    'Total',
    '',
    salesQty(_n(body.j('summary'), 'sales_quantity')),
    salesMoney(_n(body.j('summary'), 'sales_amount')),
  ],
);

/// A page of one ERP list: period, search, the rows page by page, and its PDF.
class SalesReportPage extends StatefulWidget {
  const SalesReportPage({
    super.key,
    required this.business,
    required this.report,
    required this.title,
    required this.children,
    required this.pdf,
    this.query = const {},
    this.search,
    this.period = true,
    this.pdfQuery = const {},
  });

  final SalesBusiness business;

  /// `sales_paani_<report>.php`
  final String report;
  final String title;
  final Map<String, String> query;

  /// Hint of the search field; without it there is none.
  final String? search;

  /// Whether the period can be chosen.
  final bool period;

  /// Asked for the PDF beside [query], where it has more than the page.
  final Map<String, String> pdfQuery;
  final List<Widget> Function(J body, SalesFilters filters) children;
  final SalesPdf Function(J all, String period) pdf;

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  late final _api = SalesController(business: widget.business);
  late final _period = context.read<SalesPeriodController>();
  final _text = TextEditingController();
  Timer? _typing;
  J? _body;
  String? _error;
  bool _loading = true;
  int _page = 1, _asked = 0;

  @override
  void initState() {
    super.initState();
    _period.addListener(_again);
    _load();
  }

  @override
  void dispose() {
    _period.removeListener(_again);
    _typing?.cancel();
    _text.dispose();
    _api.dispose();
    super.dispose();
  }

  void _again() {
    _page = 1;
    _load();
  }

  Map<String, dynamic> _query() => {
    ..._period.filters.toQuery(),
    ...widget.query,
    if (_text.text.trim().isNotEmpty) 'q': _text.text.trim(),
  };

  Future<void> _load() async {
    final asked = ++_asked;
    setState(() => _loading = true);
    J? body;
    String? error;
    try {
      body = J.of(
        await _api.fetch(widget.report, {
          ..._query(),
          'page': _page,
          'per_page': 50,
        }),
      );
    } catch (e) {
      error = '$e';
    }
    if (!mounted || asked != _asked) return;
    setState(() {
      _loading = false;
      _body = body;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = _body;
    final label = widget.period ? salesPeriodLabel(_period.filters) : '';
    return SalesFrame(
      title: widget.title,
      business: widget.business,
      loading: _loading,
      ready: body != null,
      error: _error,
      onRefresh: _load,
      filters: widget.period ? _period.filters : null,
      onPeriod: _period.setPeriod,
      actions: [
        salesPdfButton(
          widget.title,
          '${salesBusinessName(widget.business)} ${widget.title} $label',
          () async => widget.pdf(
            J.of(
              await _api.fetchAll(widget.report, {
                ..._query(),
                ...widget.pdfQuery,
              }),
            ),
            label,
          ),
        ),
      ],
      children: () => [
        for (final w in widget.children(body!, _period.filters))
          if (w is SalesSearchPlace)
            SalesBlock(
              ParcSearchField(
                controller: _text,
                hint: widget.search!,
                onChanged: (_) {
                  _typing?.cancel();
                  _typing = Timer(const Duration(milliseconds: 450), _again);
                },
                onClear: _again,
              ),
            )
          else
            w,
        SalesPaginationBar(
          meta: SalesPageMeta.fromJson(body.raw['meta']),
          onPage: (p) {
            _page = p;
            _load();
          },
        ),
      ],
    );
  }
}

/// Where the search field stands among the pieces of a [SalesReportPage]:
/// under the figures and above the list it searches, as on every page.
class SalesSearchPlace extends StatelessWidget {
  const SalesSearchPlace({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Every product sold in the period.
Widget salesProductsPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'products',
    title: 'Products',
    search: 'Search a product',
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'Net sales',
          value: salesPkr(_n(s, 'sales_amount')),
          note:
              '${salesCount(s.i('total_products'), 'product')} · ${salesQty(_n(s, 'sales_quantity'))} pieces',
        ),
        const SalesSearchPlace(),
        const Heading('What sold the most'),
        SalesList([
          for (final (i, p) in body.l('data').indexed)
            SalesShareTile(
              business: b,
              place: i + 1 + 50 * (body.j('meta').i('current_page') - 1),
              name: p.s('name') ?? '-',
              note:
                  '${salesQty(_n(p, 'sales_quantity'))} pieces · ${salesCount(p.i('client_count'), 'client')}',
              amount: _n(p, 'sales_amount'),
              share: _n(s, 'sales_amount') <= 0
                  ? 0
                  : _n(p, 'sales_amount') / _n(s, 'sales_amount'),
              shareText: _n(s, 'sales_amount') <= 0
                  ? null
                  : '${(100 * _n(p, 'sales_amount') / _n(s, 'sales_amount')).toStringAsFixed(1)}%',
            ),
        ], empty: 'No product was sold.'),
      ];
    },
    pdf: (all, period) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Product sales',
      period: period,
      color: accent.toARGB32(),
      facts: [
        ('Net sales', salesPkr(_n(all.j('summary'), 'sales_amount'))),
        ('Products', '${all.j('summary').i('total_products')}'),
        ('Quantity', salesQty(_n(all.j('summary'), 'sales_quantity'))),
      ],
      tables: [_productsTable(all)],
    ),
  );
}

/// Sale invoices made for clients.
Widget salesInvoicesPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'invoices',
    title: 'Invoices',
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'Invoiced',
          value: salesPkr(_n(s, 'net_amount')),
          note:
              '${salesCount(s.i('total_invoices'), 'invoice')} · ${salesCount(s.i('client_count'), 'client')} · ${s.i('posted_count')} in the accounts',
        ),
        const Heading('Invoices'),
        SalesList([
          for (final i in body.l('data'))
            AppTile(
              leading: SalesDayBadge(i.s('date') ?? '', accent),
              title: i.s('client_name') ?? '-',
              note:
                  'Invoice ${i.s('invoice_no')} · ${salesCount(i.i('bill_count'), 'bill')}',
              value: salesMoney(_n(i, 'net_amount')),
              valueNote: i.b('posted') ? null : 'not in accounts',
              onTap: () => pushInSite(accent, _invoicePage(b, i)),
            ),
        ], empty: 'No invoices in this period.'),
      ];
    },
    pdf: (all, period) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Sale invoices',
      period: period,
      color: accent.toARGB32(),
      facts: [
        ('Invoiced', salesPkr(_n(all.j('summary'), 'net_amount'))),
        ('Invoices', '${all.j('summary').i('total_invoices')}'),
        ('Clients', '${all.j('summary').i('client_count')}'),
      ],
      tables: [
        SalesTable(
          'Invoices',
          const [
            SalesColumn('Invoice', flex: 1.6),
            SalesColumn('Date'),
            SalesColumn('Client', flex: 5),
            SalesColumn('Bills', flex: 1.2, right: true),
            SalesColumn('Amount', flex: 2.4, right: true),
          ],
          [
            for (final i in all.l('data'))
              [
                i.s('invoice_no') ?? '-',
                salesDayKeyFull(i.s('date') ?? ''),
                i.s('client_name') ?? '-',
                '${i.i('bill_count')}',
                salesMoney(_n(i, 'net_amount')),
              ],
          ],
          total: [
            'Total',
            '',
            '',
            '',
            salesMoney(_n(all.j('summary'), 'net_amount')),
          ],
        ),
      ],
    ),
  );
}

Widget _invoicePage(SalesBusiness b, J invoice) {
  final accent = salesAccentFor(b);
  final no = invoice.s('invoice_no') ?? '';
  List<(String, String)> parts(J i) => [
    ('Bills', salesMoney(_n(i, 'gross_amount'))),
    if (_n(i, 'tax_amount') != 0) ('Tax', salesMoney(_n(i, 'tax_amount'))),
    if (_n(i, 'extra_amount') != 0)
      ('Extra charges', salesMoney(_n(i, 'extra_amount'))),
    if (_n(i, 'discount_amount') != 0)
      ('Discount', '-${salesMoney(_n(i, 'discount_amount'))}'),
  ];
  return SalesReportPage(
    business: b,
    report: 'invoices',
    title: 'Invoice $no',
    query: {'invoice_no': no},
    period: false,
    children: (body, _) {
      final i = body.l('data').firstOrNull ?? invoice;
      return [
        SalesFigure(
          business: b,
          label: i.s('client_name') ?? 'Invoice',
          value: salesPkr(_n(i, 'net_amount')),
          note:
              '${salesDayKeyFull(i.s('date') ?? '')} · ${salesCount(i.i('bill_count'), 'bill')}',
        ),
        if (parts(i).length > 1) ...[
          SalesList([
            for (final (label, value) in parts(i))
              AppTile(title: label, value: value, quiet: true),
          ], empty: ''),
        ],
        const Heading('What is on it'),
        SalesList([
          for (final l in body.l('items'))
            AppTile(
              leading: SalesDayBadge(l.s('date') ?? '', accent),
              title: l.s('name') ?? '-',
              note:
                  'Bill ${l.s('bill_no')} · ${salesQty(_n(l, 'quantity'))} × ${salesRateFormat.format(_n(l, 'rate'))}',
              value: salesMoney(_n(l, 'amount')),
            ),
        ], empty: 'No bills on this invoice.'),
      ];
    },
    pdf: (all, _) {
      final i = all.l('data').firstOrNull ?? invoice;
      return SalesPdf(
        business: salesBusinessName(b),
        title: 'Invoice $no',
        period:
            '${i.s('client_name') ?? ''} · ${salesDayKeyFull(i.s('date') ?? '')}',
        color: accent.toARGB32(),
        facts: [...parts(i), ('To pay', salesPkr(_n(i, 'net_amount')))],
        tables: [
          SalesTable(
            'Bills',
            const [
              SalesColumn('Date'),
              SalesColumn('Bill', flex: 1.6),
              SalesColumn('Product', flex: 4.5),
              SalesColumn('Qty', flex: 1.4, right: true),
              SalesColumn('Rate', flex: 1.6, right: true),
              SalesColumn('Amount', flex: 2.2, right: true),
            ],
            [
              for (final l in all.l('items'))
                [
                  salesDayKeyFull(l.s('date') ?? ''),
                  l.s('bill_no') ?? '-',
                  l.s('name') ?? '-',
                  salesQty(_n(l, 'quantity')),
                  salesRateFormat.format(_n(l, 'rate')),
                  salesMoney(_n(l, 'amount')),
                ],
            ],
            total: ['Total', '', '', '', '', salesMoney(_n(i, 'gross_amount'))],
          ),
        ],
      );
    },
  );
}

Widget _entryTile(J e, Color accent) => AppTile(
  leading: SalesDayBadge(e.s('date') ?? '', accent),
  title: _entry(e),
  titleLines: 1,
  note: e.s('narration'),
  value: _n(e, 'credit') != 0
      ? '-${salesMoney(_n(e, 'credit'))}'
      : salesMoney(_n(e, 'debit')),
  valueNote: 'balance ${salesMoney(_n(e, 'balance'))}',
);

const _oneAccount =
    'The balance of a client is for all our businesses together.';

/// "12,000", or "3,000 advance" when the client has paid more than was billed.
String _balance(double v) =>
    v < 0 ? '${salesMoney(-v)} advance' : salesMoney(v);

/// What every client owes at the end of the period.
Widget salesBalancesPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'balances',
    title: 'Client balances',
    search: 'Search a client',
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'To receive at the end of the period',
          value: salesPkr(_n(s, 'receivable')),
          note: salesCount(s.i('total_clients'), 'client account'),
        ),
        SalesBoxes(b, [
          (CupertinoIcons.doc_text_fill, 'Billed', salesMoney(_n(s, 'debit'))),
          (
            CupertinoIcons.money_dollar_circle_fill,
            'Received',
            salesMoney(_n(s, 'credit')),
          ),
          (
            CupertinoIcons.clock_fill,
            'Balance before',
            salesMoney(_n(s, 'opening')),
          ),
          (
            CupertinoIcons.arrow_down_circle_fill,
            'Paid in advance',
            salesMoney(_n(s, 'advance')),
          ),
        ]),
        const SalesBlock(RemarkBox(_oneAccount)),
        const SalesSearchPlace(),
        const Heading('Highest balance first'),
        SalesList([
          for (final c in body.l('data'))
            AppTile(
              leading: TileIcon(CupertinoIcons.person_fill, color: accent),
              title: c.s('client_name') ?? '-',
              note:
                  'Billed ${salesMoney(_n(c, 'debit'))} · received ${salesMoney(_n(c, 'credit'))}',
              value: salesMoney(_n(c, 'closing').abs()),
              valueNote: _n(c, 'closing') < 0 ? 'advance' : null,
              onTap: () => pushInSite(
                accent,
                salesLedgerPage(
                  b,
                  c.s('client_id') ?? '',
                  c.s('client_name') ?? 'Client',
                ),
              ),
            ),
        ], empty: 'No client accounts found.'),
      ];
    },
    pdf: (all, period) {
      final s = all.j('summary');
      return SalesPdf(
        business: salesBusinessName(b),
        title: 'Client balances',
        period: period,
        color: accent.toARGB32(),
        note: _oneAccount,
        facts: [
          ('Balance before', salesMoney(_n(s, 'opening'))),
          ('Billed', salesMoney(_n(s, 'debit'))),
          ('Received', salesMoney(_n(s, 'credit'))),
          ('To receive', salesPkr(_n(s, 'receivable'))),
        ],
        tables: [
          SalesTable(
            'Clients',
            const [
              SalesColumn('Code', flex: 1.8),
              SalesColumn('Client', flex: 4.4),
              SalesColumn('Before', flex: 2.2, right: true),
              SalesColumn('Billed', flex: 2.2, right: true),
              SalesColumn('Received', flex: 2.2, right: true),
              SalesColumn('Balance', flex: 2.4, right: true),
            ],
            [
              for (final c in all.l('data'))
                [
                  c.s('client_id') ?? '-',
                  c.s('client_name') ?? '-',
                  salesMoney(_n(c, 'opening')),
                  salesMoney(_n(c, 'debit')),
                  salesMoney(_n(c, 'credit')),
                  salesMoney(_n(c, 'closing')),
                ],
            ],
            total: [
              'Total',
              '',
              salesMoney(_n(s, 'opening')),
              salesMoney(_n(s, 'debit')),
              salesMoney(_n(s, 'credit')),
              salesMoney(_n(s, 'closing')),
            ],
          ),
        ],
      );
    },
  );
}

/// One client's account with every entry and the balance after it.
Widget salesLedgerPage(SalesBusiness b, String clientId, String name) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'balances',
    title: name,
    query: {'client_id': clientId},
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: _n(s, 'closing') < 0 ? 'Paid in advance' : 'To receive',
          value: salesPkr(_n(s, 'closing').abs()),
          note: 'Balance before: ${_balance(_n(s, 'opening'))}',
        ),
        SalesBoxes(b, [
          (CupertinoIcons.doc_text_fill, 'Billed', salesMoney(_n(s, 'debit'))),
          (
            CupertinoIcons.money_dollar_circle_fill,
            'Received',
            salesMoney(_n(s, 'credit')),
          ),
        ]),
        const SalesBlock(RemarkBox(_oneAccount)),
        const Heading('Ledger'),
        SalesList([
          for (final e in body.l('entries').reversed) _entryTile(e, accent),
        ], empty: 'No entries in this period.'),
        // Where the balance comes from, also when this period has nothing.
        if (body.l('earlier').isNotEmpty) ...[
          const Heading('Earlier entries'),
          SalesList([
            for (final e in body.l('earlier').reversed) _entryTile(e, accent),
          ], empty: ''),
        ],
      ];
    },
    pdf: (all, period) {
      final s = all.j('summary');
      return SalesPdf(
        business: salesBusinessName(b),
        title: 'Client ledger',
        period: '$name · $period',
        color: accent.toARGB32(),
        note: _oneAccount,
        facts: [
          ('Balance before', salesMoney(_n(s, 'opening'))),
          ('Billed', salesMoney(_n(s, 'debit'))),
          ('Received', salesMoney(_n(s, 'credit'))),
          ('Balance', salesPkr(_n(s, 'closing'))),
        ],
        tables: [
          SalesTable(
            'Ledger',
            const [
              SalesColumn('Date', flex: 2),
              SalesColumn('Entry', flex: 2.4),
              SalesColumn('Details', flex: 4),
              SalesColumn('Billed', right: true),
              SalesColumn('Received', right: true),
              SalesColumn('Balance', flex: 2.2, right: true),
            ],
            [
              ['', 'Balance before', '', '', '', salesMoney(_n(s, 'opening'))],
              for (final e in all.l('entries'))
                [
                  salesDayKeyFull(e.s('date') ?? ''),
                  _entry(e),
                  e.s('narration') ?? '',
                  _n(e, 'debit') == 0 ? '' : salesMoney(_n(e, 'debit')),
                  _n(e, 'credit') == 0 ? '' : salesMoney(_n(e, 'credit')),
                  salesMoney(_n(e, 'balance')),
                ],
            ],
            total: [
              'Total',
              '',
              '',
              salesMoney(_n(s, 'debit')),
              salesMoney(_n(s, 'credit')),
              salesMoney(_n(s, 'closing')),
            ],
          ),
        ],
      );
    },
  );
}

/// "SALE VOUCHER" becomes "Sale voucher 214".
String _entry(J e) {
  final name = (e.s('doc_name') ?? 'Entry').toLowerCase();
  return '${name[0].toUpperCase()}${name.substring(1)} ${e.s('doc_no') ?? ''}'
      .trim();
}

/// "95" or "95.5".
String _rate(J row, String key) => salesRateFormat.format(_n(row, key));

/// A rate that became another one; on the page of one client without its name.
Widget _rateChangeTile(
  J c,
  Color accent, {
  bool client = true,
  VoidCallback? onTap,
}) {
  final before = _n(c, 'before'), rate = _n(c, 'rate');
  final percent = before <= 0 ? null : 100 * (rate - before) / before;
  return AppTile(
    leading: SalesDayBadge(c.s('date') ?? '', accent),
    title: (client ? c.s('client_name') : c.s('product')) ?? '-',
    note: [
      if (client) c.s('product') ?? '-',
      before <= 0 ? 'first rate' : 'was ${_rate(c, 'before')}',
    ].join(' · '),
    value: _rate(c, 'rate'),
    valueNote: percent == null
        ? null
        : '${percent < 0 ? '–' : '+'}${percent.abs().toStringAsFixed(1)}%',
    onTap: onTap,
  );
}

SalesTable _rateChangesTable(List<J> rows, {bool client = true}) => SalesTable(
  'Changes',
  [
    const SalesColumn('Date', flex: 2),
    if (client) const SalesColumn('Client', flex: 4),
    const SalesColumn('Product', flex: 4),
    const SalesColumn('Before', right: true, flex: 1.6),
    const SalesColumn('New rate', right: true, flex: 1.6),
  ],
  [
    for (final c in rows)
      [
        salesDayKeyFull(c.s('date') ?? ''),
        if (client) c.s('client_name') ?? '-',
        c.s('product') ?? '-',
        _rate(c, 'before'),
        _rate(c, 'rate'),
      ],
  ],
);

/// Every client with rates of its own, and the latest changes.
Widget salesRatesPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  void open(J c) => pushInSite(
    accent,
    salesClientRatesPage(
      b,
      c.s('client_id') ?? '',
      c.s('client_name') ?? 'Client',
    ),
  );
  return SalesReportPage(
    business: b,
    report: 'rates',
    title: 'Client rates',
    search: 'Search a client',
    period: false,
    pdfQuery: const {'view': 'all'},
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'Clients with agreed rates',
          value: '${s.i('clients')}',
          note: salesCount(s.i('rates'), 'rate'),
        ),
        if (s.i('waiting') > 0)
          SalesList([
            AppTile(
              leading: TileIcon(CupertinoIcons.clock_fill, color: accent),
              title: 'Waiting for approval',
              note: 'Rates that are not in force yet',
              value: '${s.i('waiting')}',
              onTap: () => pushInSite(accent, salesWaitingRatesPage(b)),
            ),
          ], empty: ''),
        if (body.l('changes').isNotEmpty) ...[
          Heading(
            'Latest changes',
            onMore: () => pushInSite(accent, salesRateChangesPage(b)),
          ),
          SalesList([
            for (final c in body.l('changes'))
              _rateChangeTile(c, accent, onTap: () => open(c)),
          ], empty: ''),
        ],
        const SalesSearchPlace(),
        const Heading('Clients'),
        SalesList([
          for (final c in body.l('data'))
            AppTile(
              leading: TileIcon(CupertinoIcons.person_fill, color: accent),
              title: c.s('client_name') ?? '-',
              note: [
                salesCount(c.i('products'), 'product'),
                if (c.has('changed'))
                  'changed ${salesDayKeyFull(c.s('changed')!)}',
              ].join(' · '),
              onTap: () => open(c),
            ),
        ], empty: 'No client found.'),
      ];
    },
    pdf: (all, _) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Client rates',
      period: salesDayKeyFull(isoDay(pkToday())),
      color: accent.toARGB32(),
      facts: [
        ('Clients', '${all.j('summary').i('clients')}'),
        ('Rates', '${all.j('summary').i('rates')}'),
      ],
      tables: [
        SalesTable(
          'Rates',
          const [
            SalesColumn('Client', flex: 4),
            SalesColumn('Product', flex: 4),
            SalesColumn('Rate', right: true, flex: 1.6),
            SalesColumn('Set on', right: true, flex: 2),
          ],
          [
            for (final r in all.l('data'))
              [
                r.s('client_name') ?? '-',
                r.s('product') ?? '-',
                _rate(r, 'rate'),
                r.has('since') ? salesDayKeyFull(r.s('since')!) : '',
              ],
          ],
        ),
      ],
    ),
  );
}

/// A rate that is asked for, beside the one in force.
Widget _waitingTile(
  J r,
  Color accent, {
  bool client = true,
  VoidCallback? onTap,
}) => AppTile(
  leading: TileIcon(CupertinoIcons.clock_fill, color: accent),
  title: (client ? r.s('client_name') : r.s('product')) ?? '-',
  note: [
    if (client) r.s('product') ?? '-',
    if (r.has('now')) 'now ${_rate(r, 'now')}' else 'no rate yet',
  ].join(' · '),
  value: _rate(r, 'rate'),
  onTap: onTap,
);

/// Rates that are not approved yet.
Widget salesWaitingRatesPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'rates',
    title: 'Waiting for approval',
    query: const {'view': 'waiting'},
    search: 'Search a client or product',
    period: false,
    children: (body, _) => [
      SalesFigure(
        business: b,
        label: 'Rates waiting',
        value: '${body.j('summary').i('waiting')}',
        note: 'For ${salesCount(body.j('summary').i('clients'), 'client')}',
      ),
      const SalesSearchPlace(),
      const Heading('Newest first'),
      SalesList([
        for (final r in body.l('data'))
          _waitingTile(
            r,
            accent,
            onTap: () => pushInSite(
              accent,
              salesClientRatesPage(
                b,
                r.s('client_id') ?? '',
                r.s('client_name') ?? 'Client',
              ),
            ),
          ),
      ], empty: 'No rate is waiting.'),
    ],
    pdf: (all, _) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Rates waiting for approval',
      period: salesDayKeyFull(isoDay(pkToday())),
      color: accent.toARGB32(),
      facts: [('Rates', '${all.j('summary').i('waiting')}')],
      tables: [
        SalesTable(
          'Rates',
          const [
            SalesColumn('Client', flex: 4),
            SalesColumn('Product', flex: 4),
            SalesColumn('Now', right: true, flex: 1.6),
            SalesColumn('Asked for', right: true, flex: 1.8),
          ],
          [
            for (final r in all.l('data'))
              [
                r.s('client_name') ?? '-',
                r.s('product') ?? '-',
                r.has('now') ? _rate(r, 'now') : '',
                _rate(r, 'rate'),
              ],
          ],
        ),
      ],
    ),
  );
}

/// Every change of a rate in the period.
Widget salesRateChangesPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'rates',
    title: 'Changed rates',
    query: const {'view': 'changes'},
    search: 'Search a client or product',
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'Rates changed',
          value: '${s.i('changes')}',
          note: 'For ${salesCount(s.i('clients'), 'client')}',
        ),
        SalesBoxes(b, [
          (CupertinoIcons.arrow_up_right, 'Went up', '${s.i('up')}'),
          (CupertinoIcons.arrow_down_right, 'Went down', '${s.i('down')}'),
        ]),
        const SalesSearchPlace(),
        const Heading('Newest first'),
        SalesList([
          for (final c in body.l('data'))
            _rateChangeTile(
              c,
              accent,
              onTap: () => pushInSite(
                accent,
                salesClientRatesPage(
                  b,
                  c.s('client_id') ?? '',
                  c.s('client_name') ?? 'Client',
                ),
              ),
            ),
        ], empty: 'No rate changed in this period.'),
      ];
    },
    pdf: (all, period) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Changed rates',
      period: period,
      color: accent.toARGB32(),
      facts: [
        ('Changes', '${all.j('summary').i('changes')}'),
        ('Went up', '${all.j('summary').i('up')}'),
        ('Went down', '${all.j('summary').i('down')}'),
      ],
      tables: [_rateChangesTable(all.l('data'))],
    ),
  );
}

/// One client's rate for each product, and every change.
Widget salesClientRatesPage(SalesBusiness b, String clientId, String name) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'rates',
    title: name,
    query: {'client_id': clientId},
    period: false,
    children: (body, _) {
      final differ = body.j('summary').i('differ');
      return [
        SalesFigure(
          business: b,
          label: 'Products with an agreed rate',
          value: '${body.j('summary').i('rates')}',
          note: differ > 0
              ? '${salesCount(differ, 'product')} last billed at another rate'
              : '',
        ),
        const Heading('Rates'),
        SalesList([
          for (final r in body.l('data'))
            AppTile(
              leading: TileIcon(CupertinoIcons.tag_fill, color: accent),
              title: r.s('product') ?? '-',
              note: [
                if (r.has('since')) 'Set on ${salesDayKeyFull(r.s('since')!)}',
                if (r.has('billed') &&
                    (_n(r, 'billed') - _n(r, 'rate')).abs() >= .01)
                  'last billed at ${_rate(r, 'billed')}',
              ].join(' · '),
              value: _rate(r, 'rate'),
              valueNote: _n(r, 'discount') > 0
                  ? '${_rate(r, 'discount')}% discount'
                  : null,
            ),
        ], empty: 'No agreed rates.'),
        if (body.l('waiting').isNotEmpty) ...[
          const Heading('Waiting for approval'),
          SalesList([
            for (final r in body.l('waiting'))
              _waitingTile(r, accent, client: false),
          ], empty: ''),
        ],
        if (body.l('changes').isNotEmpty) ...[
          const Heading('What changed'),
          SalesList([
            for (final c in body.l('changes'))
              _rateChangeTile(c, accent, client: false),
          ], empty: ''),
        ],
      ];
    },
    pdf: (all, _) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Client rates',
      period: '$name · ${salesDayKeyFull(isoDay(pkToday()))}',
      color: accent.toARGB32(),
      facts: [('Products', '${all.j('summary').i('rates')}')],
      tables: [
        SalesTable(
          'Rates',
          const [
            SalesColumn('Product', flex: 5),
            SalesColumn('Rate', right: true, flex: 1.6),
            SalesColumn('Set on', right: true, flex: 2),
            SalesColumn('Last billed', right: true, flex: 1.8),
          ],
          [
            for (final r in all.l('data'))
              [
                r.s('product') ?? '-',
                _rate(r, 'rate'),
                r.has('since') ? salesDayKeyFull(r.s('since')!) : '',
                r.has('billed') ? _rate(r, 'billed') : '',
              ],
          ],
        ),
        if (all.l('changes').isNotEmpty)
          _rateChangesTable(all.l('changes'), client: false),
      ],
    ),
  );
}

/// Sale orders and what is still to be delivered.
Widget salesOrdersPage(SalesBusiness b) {
  final accent = salesAccentFor(b);
  return SalesReportPage(
    business: b,
    report: 'orders',
    title: 'Sale orders',
    period: false,
    children: (body, _) {
      final s = body.j('summary');
      return [
        SalesFigure(
          business: b,
          label: 'Still to deliver',
          value: salesPkr(_n(s, 'open_amount')),
          note:
              '${s.i('open_orders')} open of ${salesCount(s.i('total_orders'), 'order')}',
        ),
        const Heading('Open orders first'),
        if (body.l('data').isEmpty)
          SalesList(const [], empty: 'No sale orders.'),
        for (final o in body.l('data'))
          ParcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTile(
                  leading: SalesDayBadge(o.s('date') ?? '', accent),
                  title: o.s('client_name') ?? '-',
                  note: 'Order ${o.s('order_no')}',
                  value: salesMoney(_n(o, 'amount')),
                ),
                SizedBox(height: .59.h),
                ChipWrap([
                  o.b('open')
                      ? const InfoChip(
                          CupertinoIcons.clock_fill,
                          'Open',
                          tone: 'warn',
                        )
                      : const InfoChip(
                          CupertinoIcons.checkmark_circle_fill,
                          'Delivered',
                          tone: 'ok',
                        ),
                  if (o.has('delivery_date'))
                    InfoChip(
                      CupertinoIcons.calendar,
                      'For ${salesDayKeyFull(o.s('delivery_date')!)}',
                    ),
                ]),
                SizedBox(height: 1.18.h),
                FoldTile(
                  icon: CupertinoIcons.cube_box,
                  title: salesCount(o.l('items').length, 'product'),
                  child: TileGroup(inset: false, [
                    for (final i in o.l('items'))
                      AppTile(
                        title: i.s('name') ?? '-',
                        note:
                            'Ordered ${salesQty(_n(i, 'ordered'))} · delivered ${salesQty(_n(i, 'delivered'))}',
                        value: '${salesQty(_n(i, 'balance'))} left',
                      ),
                  ]),
                ),
              ],
            ),
          ),
      ];
    },
    pdf: (all, _) => SalesPdf(
      business: salesBusinessName(b),
      title: 'Sale orders',
      period: 'Until ${salesPeriodLabel(SalesFilters(date: pkToday()))}',
      color: accent.toARGB32(),
      facts: [
        ('Still to deliver', salesPkr(_n(all.j('summary'), 'open_amount'))),
        ('Open orders', '${all.j('summary').i('open_orders')}'),
        ('All orders', '${all.j('summary').i('total_orders')}'),
      ],
      tables: [
        SalesTable(
          'Orders',
          const [
            SalesColumn('Order', flex: 1.4),
            SalesColumn('Date'),
            SalesColumn('Client', flex: 3.4),
            SalesColumn('Product', flex: 3.4),
            SalesColumn('Ordered', flex: 1.6, right: true),
            SalesColumn('Delivered', flex: 1.7, right: true),
            SalesColumn('Left', flex: 1.4, right: true),
          ],
          [
            for (final o in all.l('data'))
              for (final (n, i) in o.l('items').indexed)
                [
                  n == 0 ? o.s('order_no') ?? '-' : '',
                  n == 0 ? salesDayKeyFull(o.s('date') ?? '') : '',
                  n == 0 ? o.s('client_name') ?? '-' : '',
                  i.s('name') ?? '-',
                  salesQty(_n(i, 'ordered')),
                  salesQty(_n(i, 'delivered')),
                  salesQty(_n(i, 'balance')),
                ],
          ],
        ),
      ],
    ),
  );
}
