import 'package:flutter/cupertino.dart';

import '../../../core/controllers/api_query.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/charts.dart';
import '../../parc/filters.dart';
import '../../parc/motion.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/person_widgets.dart';
import 'whatsapp_parts.dart';
import '../../../core/network/api_paths.dart';

/// The chips of the company's numbers, when there is more than one.
Widget waNumbers(ApiQuery q, List<J> numbers) => OptionChips(q, 'number', [
  ('', 'All numbers', null),
  for (final n in numbers) ('${n.i('id')}', n.s('title') ?? '', null),
]);

/// First page of WhatsApp: who waits for an answer, how much is written and
/// how fast the company answers, then each number and its chats.
class WhatsAppView extends StatelessWidget {
  const WhatsAppView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.whatsapp,
    params: const {'days': '7'},
    fresh: true,
    title: 'WhatsApp',
    filters: (context, q) => [
      OptionChips(q, 'days', const [('1', 'Today', null), ('7', '7 days', null), ('30', '30 days', null)]),
    ],
    blocks: (context, q, d) {
      final numbers = d.l('numbers'), days = d.l('per_day'), waiting = d.l('waiting_chats');
      if (numbers.isEmpty) {
        return const [Message('No company number is connected yet.', icon: CupertinoIcons.chat_bubble_2)];
      }
      final hours = [for (final h in (d.raw['per_hour'] as List? ?? const [])) (h as num).toDouble()];
      void chats({String show = '', String number = ''}) => AppRoutes.push(ChatsView(show: show, number: number));
      return [
        _Hero(d, onTap: () => chats(show: 'waiting')),
        SizedBox(height: 2.07.h),
        StatGrid([
          Stat(money(d.n('received')), 'Messages received', icon: CupertinoIcons.arrow_down_left),
          Stat(money(d.n('sent')), 'Messages sent', icon: CupertinoIcons.arrow_up_right),
          Stat(money(d.n('chats')), 'Customers in touch', icon: CupertinoIcons.person_2_fill, onTap: chats),
          Stat(money(d.n('new')), 'New customers', icon: CupertinoIcons.person_badge_plus_fill),
        ]),
        const Heading('Chats'),
        MenuGrid(section: Section.whatsapp, [
          MenuTile(CupertinoIcons.chat_bubble_2_fill, 'All chats', 'The latest first', () => const ChatsView()),
          MenuTile(
            CupertinoIcons.clock_fill,
            'Waiting',
            d.i('waiting') == 0 ? 'Everyone is answered' : '${d.i('waiting')} without an answer',
            () => const ChatsView(show: 'waiting'),
          ),
        ]),
        if (days.length > 1) ...[
          const Heading('Messages day by day'),
          ParcCard(
            child: BarChart(
              color: AppColor.whatsapp,
              names: const ('Received', 'Sent'),
              text: money,
              bars: [
                for (final x in days)
                  ChartBar(
                    dayText(x.s('date'), days.length > 7 ? 'd' : 'EEE'),
                    x.i('received').toDouble(),
                    second: x.i('sent').toDouble(),
                    full: dayText(x.s('date'), 'EEEE, d MMMM'),
                  ),
              ],
            ),
          ),
        ],
        if (hours.length == 24 && hours.any((h) => h > 0)) ...[
          const Heading('When customers write'),
          ParcCard(
            child: BarChart(
              color: AppColor.whatsapp,
              text: (n) => '${money(n)} messages',
              bars: [
                for (final (h, n) in hours.indexed)
                  ChartBar(
                    _hour(h),
                    n,
                    full: '${_hour(h)} to ${_hour((h + 1) % 24)}',
                    highlight: n == hours.reduce((a, b) => a > b ? a : b),
                  ),
              ],
            ),
          ),
        ],
        if (waiting.isNotEmpty) ...[
          Heading('Waiting the longest', onMore: () => chats(show: 'waiting')),
          for (final c in waiting) WaChatTile(c),
        ],
        const Heading('Company numbers'),
        for (final n in numbers) _NumberCard(n, onTap: () => chats(number: '${n.i('id')}')),
      ];
    },
  );

  static String _hour(int h) => '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';
}

/// How many customers wait, and how fast they are usually answered.
class _Hero extends StatelessWidget implements Flush {
  const _Hero(this.d, {required this.onTap});

  final J d;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final soft = AppColor.white.withValues(alpha: .72);
    final waiting = d.i('waiting');
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: NightHero(
          colors: (AppColor.whatsappLight, AppColor.whatsappNight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Waiting for an answer', style: AppText.small.copyWith(color: soft)),
              SizedBox(height: .3.h),
              CountUp(
                '$waiting',
                builder: (context, text) => Text(
                  waiting == 0 ? 'Nobody' : '$text ${waiting == 1 ? 'customer' : 'customers'}',
                  style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 8.33.sp),
                ),
              ),
              Text(
                d.has('reply') ? 'Customers are usually answered in ${d.s('reply')}' : 'No answers in this period yet',
                style: AppText.body.copyWith(color: AppColor.white.withValues(alpha: .85)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A company number: who uses it, and its figures.
class _NumberCard extends StatelessWidget {
  const _NumberCard(this.n, {required this.onTap});

  final J n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final logo = unitBrand(n.j('site').s('key')).logo, holder = n.j('holder');
    return ParcCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              if (logo == null)
                GradientIcon(CupertinoIcons.chat_bubble_2_fill, section: Section.whatsapp, size: 12.18.r)
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(3.6.r),
                  child: Image.asset(logo, width: 12.18.r, height: 12.18.r, fit: BoxFit.cover),
                ),
              SizedBox(width: 3.4.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.s('title') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
                    Text(
                      [?n.s('phone'), ?holder.s('name')].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              if (n.s('status') != 'connected')
                const ToneTag('Not connected', tone: 'warn')
              else if (n.i('waiting') > 0)
                ToneTag('${n.i('waiting')} waiting', tone: 'warn'),
            ],
          ),
          SizedBox(height: 1.6.h),
          MiniStats([
            (money(n.n('received')), 'Received'),
            (money(n.n('sent')), 'Sent'),
            (money(n.n('chats')), 'Customers'),
            (n.s('reply') ?? '–', 'Usual reply'),
          ]),
        ],
      ),
    );
  }
}

/// Every chat of the company's numbers, the latest first.
class ChatsView extends StatelessWidget {
  const ChatsView({super.key, this.show = '', this.number = ''});

  final String show, number;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.chats,
    params: {if (show.isNotEmpty) 'show': show, if (number.isNotEmpty) 'number': number},
    fresh: true,
    title: 'Chats',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'Name, number or message'),
      OptionChips(q, 'show', const [('', 'All', null), ('waiting', 'Waiting for an answer', null)]),
      if ((q.data?.l('numbers').length ?? 0) > 1) waNumbers(q, q.data!.l('numbers')),
    ],
    empty: 'No chats here.',
    row: (context, c) => WaChatTile(c),
  );
}
