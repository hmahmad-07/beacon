import 'package:flutter/material.dart';

import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/resources/app_colors.dart';
import '../../../components/custom_appbar.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/motion.dart';
import '../../../parc/theme.dart';
import '../../../parc/widgets.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// Every page of the Sales module has the same order from top to bottom:
///
/// 1. the period, 2. one big figure, 3. two or four equal boxes,
/// 4. lists, each under a heading that says what it is.
///
/// The pieces below have the same space under them, so nothing on a page
/// needs a space of its own.

/// A piece of a page with the space that belongs under it.
class SalesBlock extends StatelessWidget {
  const SalesBlock(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 1.78.h),
    child: child,
  );
}

/// A sales page: app bar, period, and the pieces.
class SalesFrame extends StatelessWidget {
  const SalesFrame({
    super.key,
    required this.title,
    required this.business,
    required this.loading,
    required this.ready,
    required this.onRefresh,
    required this.children,
    this.error,
    this.filters,
    this.onPeriod,
    this.dayOnly = false,
    this.top = const [],
    this.actions = const [],
  });

  final String title;
  final SalesBusiness business;
  final bool loading;

  /// Whether there is something to show.
  final bool ready;
  final String? error;
  final Future<void> Function() onRefresh;

  /// Without them there is no period on the page.
  final SalesFilters? filters;
  final ValueChanged<SalesFilters>? onPeriod;
  final bool dayOnly;

  /// Stays in its place also while there is nothing to show, e.g. a search.
  final List<Widget> top;
  final List<Widget> Function() children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SiteScope.wrap(
    accent: salesAccentFor(business),
    child: Scaffold(
      backgroundColor: AppColor.transparent,
      appBar: CustomAppBar(title: title, actions: ready ? actions : null),
      body: SalesPageBody(
        loading: loading,
        ready: ready,
        error: error,
        onRefresh: onRefresh,
        filters: filters,
        onPeriod: onPeriod,
        dayOnly: dayOnly,
        top: top,
        children: children,
      ),
    ),
  );
}

/// The part of [SalesFrame] under the app bar; the first page of the module
/// has it inside the site's own page.
class SalesPageBody extends StatelessWidget {
  const SalesPageBody({
    super.key,
    required this.loading,
    required this.ready,
    required this.onRefresh,
    required this.children,
    this.error,
    this.filters,
    this.onPeriod,
    this.dayOnly = false,
    this.monthOnly = false,
    this.label = 'Loading sales…',
    this.top = const [],
  });

  final bool loading, ready, dayOnly, monthOnly;
  final String label;
  final String? error;
  final Future<void> Function() onRefresh;
  final SalesFilters? filters;
  final ValueChanged<SalesFilters>? onPeriod;
  final List<Widget> top;
  final List<Widget> Function() children;

  @override
  Widget build(BuildContext context) {
    if (loading && !ready && error == null) {
      return SalesLoadingState(label: label);
    }
    return LoadingLine(
      on: loading,
      child: PullRefresh(
        onRefresh: onRefresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
          children: entering([
            if (filters != null && onPeriod != null)
              SalesBlock(
                SalesPeriodBar(
                  filters: filters!,
                  dayOnly: dayOnly,
                  monthOnly: monthOnly,
                  onChanged: onPeriod!,
                ),
              ),
            for (final t in top) SalesBlock(t),
            if (!ready)
              SalesErrorState(
                message: error ?? 'Nothing to show for this period.',
                onRetry: onRefresh,
              )
            else ...[
              if (error != null)
                SalesBlock(
                  SalesErrorBanner(message: error!, onRetry: onRefresh),
                ),
              ...children(),
            ],
          ]),
        ),
      ),
    );
  }
}

/// The one big figure of a page.
class SalesFigure extends StatelessWidget {
  SalesFigure({
    super.key,
    required SalesBusiness business,
    required this.label,
    required this.value,
    required this.note,
    this.comparison,
  }) : accent = salesAccentFor(business);

  /// In another module.
  const SalesFigure.of(
    this.accent, {
    super.key,
    required this.label,
    required this.value,
    required this.note,
    this.comparison,
  });

  final Color accent;
  final String label, value, note;
  final SalesComparison? comparison;

  @override
  Widget build(BuildContext context) => SalesBlock(
    SalesHero(
      accent: accent,
      title: label,
      value: value,
      subtitle: note,
      comparison: comparison,
    ),
  );
}

/// Equal boxes, two in a row. Give two or four.
class SalesBoxes extends StatelessWidget {
  SalesBoxes(SalesBusiness business, this.boxes, {super.key})
    : accent = salesAccentFor(business);

  /// In another module.
  const SalesBoxes.of(this.accent, this.boxes, {super.key});

  final Color accent;
  final List<(IconData, String, String)> boxes;

  @override
  Widget build(BuildContext context) => SalesBlock(
    Column(
      children: [
        for (var i = 0; i + 1 < boxes.length; i += 2) ...[
          if (i > 0) SizedBox(height: 3.21.r),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _box(boxes[i])),
                SizedBox(width: 3.21.r),
                Expanded(child: _box(boxes[i + 1])),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Widget _box((IconData, String, String) b) =>
      SalesKpi(icon: b.$1, label: b.$2, value: b.$3, accent: accent);
}

/// Tiles on one card, or a line that says there are none.
class SalesList extends StatelessWidget {
  const SalesList(
    this.tiles, {
    super.key,
    required this.empty,
    this.inset = true,
  });

  final List<Widget> tiles;
  final String empty;

  /// Whether the tiles have an icon at the left.
  final bool inset;

  @override
  Widget build(BuildContext context) => ParcCard(
    padding: EdgeInsets.symmetric(horizontal: 4.17.w, vertical: .59.h),
    child: tiles.isEmpty
        ? SalesEmptyState(message: empty)
        : TileGroup(tiles, inset: inset),
  );
}

/// A chart on a card.
class SalesChartCard extends StatelessWidget {
  SalesChartCard(SalesBusiness business, this.bars, {super.key})
    : accent = salesAccentFor(business);

  /// In another module.
  const SalesChartCard.of(this.accent, this.bars, {super.key});

  final Color accent;
  final List<SalesBar> bars;

  @override
  Widget build(BuildContext context) => ParcCard(
    child: SalesBarChart(accent: accent, bars: bars),
  );
}

/// A line of a ranking: its place, the name, the amount, and a bar that shows
/// its share.
class SalesShareTile extends StatelessWidget {
  SalesShareTile({
    super.key,
    required SalesBusiness business,
    required this.place,
    required this.name,
    required this.amount,
    required this.share,
    this.note,
    this.shareText,
    this.onTap,
  }) : accent = salesAccentFor(business);

  /// In another module.
  const SalesShareTile.of(
    this.accent, {
    super.key,
    required this.place,
    required this.name,
    required this.amount,
    required this.share,
    this.note,
    this.shareText,
    this.onTap,
  });

  final Color accent;
  final int place;
  final String name;
  final String? note, shareText;
  final double amount;

  /// 0 to 1.
  final double share;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppTile(
      leading: Container(
        width: 11.2.r,
        height: 11.2.r,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(3.58.r),
        ),
        child: Text(
          '$place',
          style: P.title.copyWith(fontSize: 4.4.sp, color: accent),
        ),
      ),
      title: name,
      titleLines: 1,
      note: note,
      noteLines: 1,
      value: salesMoney(amount),
      valueNote: shareText,
      onTap: onTap,
      below: Padding(
        padding: EdgeInsets.only(top: 1.04.h),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: share.isFinite ? share.clamp(0.0, 1.0) : 0,
            minHeight: .59.h,
            color: accent,
            backgroundColor: accent.withValues(alpha: .12),
          ),
        ),
      ),
    );
  }
}

String salesCount(int n, String one) =>
    n == 1 ? '1 $one' : '${salesMoney(n.toDouble())} ${one}s';
