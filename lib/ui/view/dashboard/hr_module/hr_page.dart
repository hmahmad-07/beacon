import 'package:flutter/material.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/extensions/routes.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/network/office_api.dart';
import '../../../../core/resources/app_colors.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../components/custom_appbar.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/cupertino.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_frame.dart';
import '../sales/sales_reports.dart' show salesPdfButton;
import '../sales/sales_ui.dart';

/// The colour of HR for all sites together; one site has its own.
const hrGreen = Color(0xFF047857);

/// The colour of Finance for all businesses together.
const financeViolet = Color(0xFF5B21B6);

/// The colour of Vehicles.
const vehicleTeal = Color(0xFF0E7490);

/// The colour of Purchasing.
const purchasePlum = Color(0xFF9D174D);

Color hrAccent(HrScope scope) => scope is StoreScope
    ? AppColor.inventory
    : scope is PurchaseScope
    ? purchasePlum
    : scope is VehicleScope
    ? vehicleTeal
    : scope.site == null
    ? (scope is FinanceScope ? financeViolet : hrGreen)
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
  late DateTime? _day = widget.day;
  final _text = TextEditingController();
  J? _body;
  String? _error;
  bool _loading = true;
  int _asked = 0;

  HrScope get _scope => widget.scope;

  @override
  void initState() {
    super.initState();
    _scope.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _scope.removeListener(_load);
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final asked = ++_asked;
    setState(() => _loading = true);
    J? body;
    String? error;
    try {
      body = J.of(
        await officeGet('${_scope.files}${widget.report}.php', {
          if (_day != null) 'date': isoDay(_day!) else if (widget.byMonth) 'month': _scope.monthKey,
          if (widget.bySite && _scope.site != null) _scope.filter: _scope.site,
          ...widget.query,
        }),
      );
    } catch (e) {
      error = '$e';
    }
    if (!mounted || asked != _asked) return;
    if (body != null) widget.onBody?.call(body);
    setState(() {
      _loading = false;
      _body = body;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = _body, day = _day;
    final accent = hrAccent(_scope);
    final view = HrView(body ?? const J({}), _scope, accent, _text.text.trim().toLowerCase(), day);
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
          loading: _loading,
          ready: body != null,
          error: _error,
          label: switch (_scope) {
            StoreScope() => 'Loading stock…',
            FinanceScope() => 'Loading finance…',
            PurchaseScope() => 'Loading purchases…',
            VehicleScope() => 'Loading trips…',
            _ => 'Loading HR…',
          },
          onRefresh: _load,
          filters: filters,
          dayOnly: day != null,
          monthOnly: day == null,
          onPeriod: (f) {
            if (day != null) {
              _day = f.date;
              _load();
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
                    controller: _text,
                    hint: widget.search ?? 'Search a person',
                    onChanged: (_) => setState(() {}),
                    onClear: () => setState(() {}),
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
