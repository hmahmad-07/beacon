import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/network/parc_api.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import 'costing_widgets.dart';
import 'dish_views.dart';

/// One quotation in full: price, cost and margin, the menu, who did what and
/// the messages between Marketing, Finance and the CEO.
class QuoteView extends StatelessWidget {
  const QuoteView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/costing/quotations/$id',
    title: 'Quotation',
    eyebrow: 'Costing',
    blocks: (context, q, d) {
      final bill = d.j('bill'), cost = d.j('cost'), customer = d.j('customer_info'), facts = d.j('facts');
      final byQuantity = d.b('by_quantity');
      final phone = customer.s('phone');
      final document = d.s('document');
      Widget gap() => SizedBox(height: 1.78.h);
      return [
        NightHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 2.56.w,
                runSpacing: 0.89.h,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  HeroPill(d.s('number') ?? ''),
                  ToneTag(d.s('status_text') ?? '', tone: d.j('status').s('tone')),
                ],
              ),
              SizedBox(height: 1.78.h),
              Text(d.s('customer') ?? 'No customer yet', style: P.h1.copyWith(color: Colors.white)),
              Text(
                [
                  d.s('event'),
                  d.has('event_date') ? dayText(d.s('event_date'), 'd MMM yyyy') : 'date to be confirmed',
                ].whereType<String>().join(' · '),
                style: P.body.copyWith(color: Colors.white.withValues(alpha: .72)),
              ),
              if (!bill.isEmpty) ...[
                SizedBox(height: 2.07.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'PKR ${money(bill.n('total'))}',
                    style: P.h1.copyWith(color: P.goldLight, fontSize: 8.97.sp),
                  ),
                ),
                Text(
                  [
                    if (byQuantity) 'Order by quantity' else 'PKR ${money(d.n('per_head'))} per head',
                    if (d.i('guests') > 0) '${byQuantity ? 'about ' : ''}${money(d.n('guests'))} guests',
                    'excluding sales tax',
                  ].join(' · '),
                  style: P.small.copyWith(color: Colors.white.withValues(alpha: .72)),
                ),
              ],
            ],
          ),
        ),
        gap(),
        if (document != null) ...[
          PillButton(
            document == 'invoice' ? 'View invoice' : 'View quotation',
            icon: Icons.picture_as_pdf_rounded,
            wide: true,
            onTap: () => AppRoutes.push(
              QuotePdfView(
                id: id,
                title: document == 'invoice' ? 'Invoice' : 'Quotation',
                name: '${(document == 'invoice' ? d.s('invoice') : null) ?? d.s('number')}.pdf',
              ),
            ),
          ),
          gap(),
        ],
        if (d.has('returned_note')) ...[
          NoteBox(d.s('returned_note')!, title: 'Sent back by Finance', tone: 'bad', icon: Icons.undo_rounded),
          gap(),
        ],
        if (d.has('reason')) ...[
          NoteBox(d.s('reason')!, title: 'Below the margin policy', tone: 'warn', icon: Icons.trending_down_rounded),
          gap(),
        ],
        if (d.strings('blockers').isNotEmpty) ...[
          NoteBox(d.strings('blockers').join('\n'), tone: 'warn', icon: Icons.hourglass_bottom_rounded),
          gap(),
        ],
        if (!cost.isEmpty) ...[
          Heading('Cost and margin', note: 'Policy: at least ${percent(cost.n('min_margin_pct'))}'),
          ParcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BillParts(cost, total: bill.n('total') ?? 0),
                if (cost.has('lowest_per_head'))
                  Text(
                    'Lowest price the policy allows: PKR ${money(cost.n('lowest_per_head'))} per head',
                    style: P.small,
                  ),
              ],
            ),
          ),
        ],
        if (bill.has('advance')) ...[
          const Heading('Payment'),
          ParcCard(
            child: Facts([
              ('Bill total', 'PKR ${money(bill.n('total'))}'),
              if (bill.has('grand_total')) ...[
                ('Sales tax (${rate(bill.n('tax_pct'))}%)', 'PKR ${money(bill.n('tax'))}'),
                ('Total with sales tax', 'PKR ${money(bill.n('grand_total'))}'),
              ],
              ('Advance received', 'PKR ${money(bill.n('advance'))}'),
              ('Balance', 'PKR ${money(bill.n('balance'))}'),
              ('Invoice', d.s('invoice')),
            ]),
          ),
        ],
        if (d.l('options').isNotEmpty) ...[
          const Heading('Guest options'),
          ParcCard(
            child: AmountRows([
              for (final o in d.l('options'))
                (
                  name: '${money(o.n('guests'))} guests${o.b('main') ? ' · chosen' : ''}',
                  note: 'PKR ${money(o.n('per_head'))} per head · ${percent(o.n('margin_pct'))} margin',
                  amount: money(o.n('total')),
                  onTap: null,
                ),
            ]),
          ),
        ],
        if (d.l('lines').isNotEmpty) ...[
          const Heading('Menu', note: 'Rate and cost are for one unit'),
          ParcCard(
            child: AmountRows([
              for (final ln in d.l('lines'))
                (
                  name: ln.s('name') ?? '',
                  note: [
                    [ln.s('qty'), ln.s('note')].whereType<String>().join(' · '),
                    if ((ln.n('sale_rate') ?? 0) > 0)
                      '${ln.s('rate_kind') ?? 'Rate'} ${rate(ln.n('sale_rate'))} · cost ${rate(ln.n('cost_rate'))}'
                          ' / ${ln.s('unit')}',
                  ].where((t) => t.isNotEmpty).join('\n'),
                  amount: ln.has('amount') ? money(ln.n('amount')) : '–',
                  onTap: ln.has('recipe_id') ? () => AppRoutes.push(DishView(id: ln.i('recipe_id'))) : null,
                ),
            ], total: bill.isEmpty ? null : ('Bill total', 'PKR ${money(bill.n('total'))}')),
          ),
        ],
        const Heading('Customer and event'),
        ParcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Facts([
                if (customer.has('contact')) ('Contact person', customer.s('contact')),
                ('Phone', phone),
                if (customer.has('email')) ('Email', customer.s('email')),
                ('Address', customer.s('address')),
                ('Order', facts.s('order')),
                if (facts.has('time')) ('Time', facts.s('time')),
                if (d.has('venue')) (facts.s('place_label') ?? 'Venue', d.s('venue')),
                ('Service', facts.s('service')),
                if (facts.has('guest_mix')) ('Guests', facts.s('guest_mix')),
                if (facts.has('inquiry')) ('Inquiry by', facts.s('inquiry')),
                if (d.has('valid_until')) ('Valid until', dayText(d.s('valid_until'), 'd MMM yyyy')),
                if (facts.has('note')) ('Note on the quotation', facts.s('note')),
                if (facts.has('internal_note')) ('Internal note', facts.s('internal_note')),
              ]),
              if (phone != null)
                TextButton.icon(
                  onPressed: () => Utils.launchURL('tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}'),
                  icon: Icon(Icons.call_rounded, size: 5.13.r, color: P.ok),
                  label: const Text(
                    'Call the customer',
                    style: TextStyle(color: P.ok, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
        const Heading('History'),
        ParcCard(child: _Steps(d.l('steps'))),
        if (d.l('messages').isNotEmpty) ...[
          const Heading('Messages'),
          for (final m in d.l('messages'))
            ParcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [m.s('by'), m.s('role')].whereType<String>().join(' · '),
                    style: P.title.copyWith(fontSize: 3.9.sp),
                  ),
                  Text(when(m.s('at')), style: P.small),
                  SizedBox(height: 0.89.h),
                  Text(m.s('text') ?? '', style: P.body),
                ],
              ),
            ),
        ],
        if (d.l('ingredients').isNotEmpty) ...[
          Heading('Ingredients needed', note: "${rate(d.n('food_kg'))} kg of food, at today's rate list"),
          ParcCard(
            child: AmountRows(
              [
                for (final x in d.l('ingredients'))
                  (
                    name: itemName(x.s('name')),
                    note: '${x.s('qty')} @ ${rate(x.n('rate'))} / ${x.s('unit')}',
                    amount: money(x.n('amount')),
                    onTap: null,
                  ),
              ],
              total: ('Ingredients', 'PKR ${money(d.n('ingredient_total'))}'),
            ),
          ),
        ],
      ];
    },
  );
}

/// What happened to the quotation, oldest first, joined by a line.
class _Steps extends StatelessWidget {
  const _Steps(this.steps);

  final List<J> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, s) in steps.indexed)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 4.49.r,
                child: Column(
                  children: [
                    Container(
                      width: 3.21.r,
                      height: 3.21.r,
                      margin: EdgeInsets.only(top: 1.28.r),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: toneColors(s.s('tone')).$1),
                    ),
                    if (i < steps.length - 1) Expanded(child: Container(width: 1.5, color: P.line)),
                  ],
                ),
              ),
              SizedBox(width: 3.21.w),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 1.78.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.s('text') ?? '', style: P.title.copyWith(fontSize: 4.2.sp)),
                      Text(
                        [s.s('by'), when(s.s('at'), 'd MMM yyyy, hh:mm a')].whereType<String>().join(' · '),
                        style: P.small,
                      ),
                      if (s.has('note')) Text(s.s('note')!, style: P.body.copyWith(fontSize: 3.61.sp)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// The customer's PDF on the screen, with the phone's share and print sheet.
class QuotePdfView extends StatefulWidget {
  const QuotePdfView({super.key, required this.id, required this.title, required this.name});

  final int id;
  final String title, name;

  @override
  State<QuotePdfView> createState() => _QuotePdfViewState();
}

class _QuotePdfViewState extends State<QuotePdfView> {
  late Future<Uint8List> _file = _load();

  Future<Uint8List> _load() => ParcApi.file('/costing/quotations/${widget.id}/document.pdf');

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: SafeArea(
      child: FutureBuilder<Uint8List>(
        future: _file,
        builder: (context, snap) {
          final data = snap.connectionState == ConnectionState.done ? snap.data : null;
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 1.48.h),
                child: Row(
                  children: [
                    RoundIcon(Icons.arrow_back_ios_new_rounded, tooltip: 'Back', onTap: () => AppRoutes.pop()),
                    SizedBox(width: 3.85.w),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: P.h1.copyWith(fontSize: 6.41.sp),
                      ),
                    ),
                    if (data != null)
                      RoundIcon(
                        Icons.ios_share_rounded,
                        tooltip: 'Share or save',
                        onTap: () => Printing.sharePdf(bytes: data, filename: widget.name),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: snap.connectionState != ConnectionState.done
                    ? const Center(child: CircularProgressIndicator(color: P.goldDeep))
                    : data == null
                    ? SingleChildScrollView(
                        child: Message(
                          snap.error is ParcError ? '${snap.error}' : 'The PDF could not be opened.',
                          icon: Icons.error_outline_rounded,
                          action: 'Try again',
                          onAction: () => setState(() => _file = _load()),
                        ),
                      )
                    : SfPdfViewer.memory(data),
              ),
            ],
          );
        },
      ),
    ),
  );
}
