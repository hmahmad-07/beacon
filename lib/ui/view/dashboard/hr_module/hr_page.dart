import 'package:flutter/material.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/controllers/module_report_controller.dart';
import '../../../../core/extensions/routes.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/resources/resources.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../components/custom_appbar.dart';
import '../../../components/site_design.dart';
import '../../../parc/cupertino.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_frame.dart';
import '../sales/sales_reports.dart' show salesPdfButton;
import '../sales/sales_ui.dart';

Color hrAccent(HrScope scope) => scope is StoreScope
    ? AppColor.inventory
    : scope is PurchaseScope
    ? AppColor.purchasing
    : scope is VehicleScope
    ? AppColor.vehicles
    : scope.site == null
    ? (scope is FinanceScope ? AppColor.finance : AppColor.ok)
    : siteAccentForShop(scope.site);

/// What a page is made of, given to its builder at each change.
class HrView {
  const HrView(this.body, this.scope, this.accent, this.search, this.day);

  final J body;
  final HrScope scope;
  final Color accent;

  /// Typed in the search field, in small letters.
  final String search;

  /// The day of a page of one day.
  final DateTime? day;

  J get summary => body.j('summary');

  /// The people of a list that match the search.
  List<J> found(List<J> rows) => search.isEmpty
      ? rows
      : [
          for (final r in rows)
            if ('${r.s('name')} ${r.s('code')} ${r.s('department')} ${r.s('designation')}'.toLowerCase().contains(
              search,
            ))
              r,
        ];
}

typedef HrPdf = ({List<(String, String)> facts, List<SalesTable> tables, String? note});

/// A page of HR, Inventory or Finance: one report of the ERP's API with the month and the site on
/// top. The order of its pieces is that of the Sales pages.
class HrPage extends StatefulWidget {
  const HrPage({
    super.key,
    required this.scope,
    required this.report,
    required this.title,
    required this.children,
    this.query = const {},
    this.pdf,
    this.search,
    this.byMonth = true,
    this.bySite = true,
    this.day,
    this.onBody,
  });

  final HrScope scope;

  /// `hr_<report>.php`, or `inventory_<report>.php` for a [StoreScope].
  final String report;
  final String title;
  final Map<String, String> query;
  final List<Widget> Function(HrView v) children;
  final HrPdf Function(HrView v)? pdf;

  /// Hint of the search field, which stands where [HrSearchPlace] is.
  final String? search;

  /// Whether the month and the site can be chosen.
  final bool byMonth, bySite;

  /// A page of one day starts with this one and moves by days.
  final DateTime? day;

  /// Called with each answer before it is shown.
  final void Function(J body)? onBody;

  @override
  State<HrPage> createState() => _HrPageState();
}

/// Where the search field stands among the pieces of an [HrPage].
class HrSearchPlace extends StatelessWidget {
  const HrSearchPlace({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _HrPageState extends State<HrPage> {
  late final _report = ModuleReportController(
    scope: widget.scope,
    report: widget.report,
    query: widget.query,
    byMonth: widget.byMonth,
    bySite: widget.bySite,
    day: widget.day,
    onBody: widget.onBody,
  );

  HrScope get _scope => widget.scope;

  @override
  void dispose() {
    _report.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _report, builder: (context, _) => _page());

  Widget _page() {
    final body = _report.body, day = _report.day;
    final accent = hrAccent(_scope);
    final view = HrView(body ?? const J({}), _scope, accent, _report.searched, day);
    final filters = day != null
        ? SalesFilters(date: day)
        : widget.byMonth
        ? SalesFilters(month: _scope.month.month, year: _scope.month.year)
        : null;
    final period = filters == null ? 'Until ${dayText(isoDay(pkToday()), 'd MMM yyyy')}' : salesPeriodLabel(filters);
    return SiteScope.wrap(
      accent: accent,
      child: Scaffold(
        backgroundColor: AppColor.transparent,
        appBar: CustomAppBar(
          title: widget.title,
          actions: [
            if (body != null && widget.pdf != null)
              salesPdfButton(widget.title, '${_scope.module} ${_scope.siteName} ${widget.title} $period', () async {
                final p = widget.pdf!(view);
                return SalesPdf(
                  business: _scope.siteName,
                  title: widget.title,
                  period: period,
                  color: accent.toARGB32(),
                  facts: p.facts,
                  tables: p.tables,
                  note: p.note,
                );
              }),
          ],
        ),
        body: SalesPageBody(
          loading: _report.loading,
          ready: body != null,
          error: _report.error,
          label: switch (_scope) {
            StoreScope() => 'Loading stock…',
            FinanceScope() => 'Loading finance…',
            PurchaseScope() => 'Loading purchases…',
            VehicleScope() => 'Loading trips…',
            _ => 'Loading HR…',
          },
          onRefresh: _report.load,
          filters: filters,
          dayOnly: day != null,
          monthOnly: day == null,
          onPeriod: (f) {
            if (day != null) {
              _report.day = f.date;
            } else {
              _scope.month = salesPeriodDays(f).$1;
            }
          },
          top: [if (widget.bySite && _scope.sites.length > 1) _SiteRow(_scope)],
          children: () => [
            for (final w in widget.children(view))
              if (w is HrSearchPlace)
                SalesBlock(
                  ParcSearchField(
                    controller: _report.search,
                    hint: widget.search ?? 'Search a person',
                    onClear: _report.search.clear,
                  ),
                )
              else
                w,
          ],
        ),
      ),
    );
  }
}

/// All sites together, or one of them.
class _SiteRow extends StatelessWidget {
  const _SiteRow(this.scope);

  final HrScope scope;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 12.82.r,
    child: ListView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      children: [
        ParcChip(scope.everywhere, on: scope.site == null, onTap: () => scope.site = null),
        for (final (id, _) in scope.sites)
          ParcChip(
            scope.nameOf(id),
            logo: scope is StoreScope ? null : siteAssetForShop(id),
            on: scope.site == id,
            onTap: () => scope.site = id,
          ),
      ],
    ),
  );
}

void pushHr(Widget page) => AppRoutes.push(page);
