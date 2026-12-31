import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/Sales/sales_models.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/cupertino.dart';
import '../../../parc/widgets.dart';
import 'sales_client_detail_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// Who bought in the period, the highest sales first: internal or external
/// clients. A tap opens the client.
class SalesClientsScreen extends StatefulWidget {
  const SalesClientsScreen({
    super.key,
    required this.business,
    required this.filters,
  });

  final SalesBusiness business;
  final SalesFilters filters;

  @override
  State<SalesClientsScreen> createState() => _SalesClientsScreenState();
}

class _SalesClientsScreenState extends State<SalesClientsScreen> {
  static const _perPage = 100;

  late final _period = context.read<SalesPeriodController>();
  late final _c = SalesController(
    business: widget.business,
    initialFilters: widget.filters,
  );
  final _text = TextEditingController();
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _c.initClientList(kind: SalesClientKind.external);
    _c.bindPeriod(_period, (_) {
      _page = 1;
      return _load();
    });
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    _c.dispose();
    super.dispose();
  }

  bool get _internal => _c.clientKind == SalesClientKind.internal;

  Future<void> _load() => _internal
      ? _c.loadInternalClients(page: _page, perPage: _perPage)
      : _c.loadExternalBookers(page: _page, perPage: _perPage);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _c,
    builder: (context, _) {
      final b = widget.business, accent = salesAccentFor(b);
      final page = _internal ? _c.internalClients : _c.externalBookers?.page;
      final sales = salesDouble(page?.summary['sales_amount']);
      final q = _c.clientQuery;
      final rows = [
        for (final (i, r) in (page?.items ?? const []).indexed)
          if (_row(r) case final row
              when row.totals.orderCount > 0 || q.isNotEmpty)
            if (q.isEmpty ||
                row.name.toLowerCase().contains(q) ||
                row.id.toLowerCase().contains(q))
              (i + 1 + (_page - 1) * _perPage, row),
      ];
      return SalesFrame(
        title: 'Clients',
        business: b,
        loading: _internal ? _c.internalLoading : _c.externalLoading,
        ready: page != null,
        error: _internal ? _c.internalError : _c.externalError,
        onRefresh: _load,
        filters: _c.filters,
        onPeriod: _period.setPeriod,
        top: [
          SalesSegmentedControl<SalesClientKind>(
            value: _c.clientKind,
            options: const {
              SalesClientKind.external: 'External clients',
              SalesClientKind.internal: 'Internal clients',
            },
            onChanged: (kind) {
              if (kind == _c.clientKind) return;
              _page = 1;
              _c.selectClientKind(kind);
              _load();
            },
          ),
        ],
        actions: [
          salesPdfButton(
            'Clients',
            '${salesTitle(b)} clients ${salesPeriodLabel(_c.filters)}',
            () => _internal
                ? salesClientsPdf(
                    b,
                    _c.filters,
                    'internal_clients',
                    'Internal clients',
                  )
                : salesClientsPdf(
                    b,
                    _c.filters,
                    'external_bookers',
                    'External clients',
                  ),
          ),
        ],
        children: () => [
          SalesFigure(
            business: b,
            label: _internal
                ? 'Sales to internal clients'
                : 'Sales to external clients',
            value: salesPkr(sales),
            note:
                '${salesQty(salesDouble(page!.summary['sales_quantity']))} pieces',
          ),
          SalesBlock(
            ParcSearchField(
              controller: _text,
              hint: 'Search a client',
              onChanged: (v) => _c.setClientQuery(v.trim().toLowerCase()),
              onClear: () => _c.setClientQuery(''),
            ),
          ),
          const Heading('Who bought the most'),
          SalesList(
            [
              for (final (place, r) in rows)
                SalesShareTile(
                  business: b,
                  place: place,
                  name: r.name,
                  note:
                      '${salesCount(r.totals.orderCount, 'bill')} · ${salesQty(r.totals.salesQuantity)} pieces',
                  amount: r.totals.salesAmount,
                  share: sales <= 0 ? 0 : r.totals.salesAmount / sales,
                  shareText: sales <= 0
                      ? null
                      : '${(100 * r.totals.salesAmount / sales).toStringAsFixed(1)}%',
                  onTap: () => pushInSite(
                    accent,
                    SalesClientDetailScreen(
                      business: b,
                      filters: _c.filters,
                      clientId: r.id,
                      clientName: r.name,
                      subtitle: _internal
                          ? 'Internal client'
                          : 'External client',
                    ),
                  ),
                ),
            ],
            empty: q.isEmpty
                ? 'Nobody bought in this period.'
                : 'No client with this name.',
          ),
          SalesPaginationBar(
            meta: page.meta,
            onPage: (p) {
              _page = p;
              _load();
            },
          ),
        ],
      );
    },
  );

  static ({String id, String name, SalesTotals totals}) _row(Object? r) =>
      switch (r) {
        final InternalClientSales c => (
          id: c.clientId,
          name: c.clientName,
          totals: c.totals,
        ),
        final ExternalClientSales c => (
          id: c.clientId,
          name: c.clientName,
          totals: c.totals,
        ),
        _ => (id: '', name: '', totals: const SalesTotals()),
      };
}
