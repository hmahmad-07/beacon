import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/extensions/sizer.dart';
import '../../core/utils/json_x.dart';
import 'motion.dart';
import '../../core/resources/resources.dart';

/// The pieces every list of the app is made of: a soft icon square, a tile
/// with title, note and value, small chips with an icon, action pills, and
/// groups of tiles with a line between them.

/// Icon on a soft square of its colour.
class TileIcon extends StatelessWidget {
  const TileIcon(this.icon, {super.key, this.tone = 'gold', this.color, double? size}) : _size = size;

  final IconData icon;
  final String tone;

  /// Instead of a tone.
  final Color? color;
  final double? _size;

  @override
  Widget build(BuildContext context) {
    final size = _size ?? 11.2.r;
    final (fg, bg) = color == null ? toneColors(tone) : (color!, color!.withValues(alpha: .12));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, size: size * .5, color: fg),
    );
  }
}

/// One line of a list: something at the left, title and note, a value or
/// anything else at the right.
class AppTile extends StatelessWidget {
  const AppTile({
    super.key,
    required this.title,
    this.leading,
    this.note,
    this.value,
    this.valueNote,
    this.trailing,
    this.below,
    this.onTap,
    this.titleLines = 2,
    this.noteLines = 2,
    this.quiet = false,
  });

  final String title;
  final Widget? leading, trailing, below;
  final String? note, value, valueNote;
  final VoidCallback? onTap;
  final int titleLines, noteLines;

  /// The title is only a label ("Phone") and [value] is what matters.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final head = Row(
      children: [
        if (leading != null) ...[leading!, SizedBox(width: 3.53.w)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: titleLines,
                overflow: TextOverflow.ellipsis,
                style: quiet
                    ? AppText.body.copyWith(fontSize: 3.9.sp, height: 1.3)
                    : AppText.title.copyWith(fontSize: 4.2.sp, height: 1.3),
              ),
              if (note != null && note!.isNotEmpty) ...[
                SizedBox(height: 0.2.h),
                Text(note!, maxLines: noteLines, overflow: TextOverflow.ellipsis, style: AppText.small),
              ],
            ],
          ),
        ),
        if (value != null) ...[
          SizedBox(width: 2.56.w),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 42.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppText.title.copyWith(
                    fontSize: 4.05.sp,
                    height: 1.3,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (valueNote != null) Text(valueNote!, style: AppText.small.copyWith(fontSize: 3.03.sp)),
              ],
            ),
          ),
        ],
        if (trailing != null) ...[SizedBox(width: 2.56.w), trailing!],
        if (onTap != null && trailing == null) ...[
          SizedBox(width: 1.6.w),
          Icon(CupertinoIcons.chevron_right, size: 4.17.r, color: AppColor.muted),
        ],
      ],
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(3.85.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 1.33.h),
        child: below == null ? head : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head, below!]),
      ),
    );
  }
}

/// Tiles under each other with a line between them; the line starts where the
/// text starts, as in the phone's own lists.
class TileGroup extends StatelessWidget {
  const TileGroup(this.children, {super.key, this.inset = true});

  final List<Widget> children;

  /// Whether the tiles have an icon at the left.
  final bool inset;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, c) in children.indexed) ...[
        if (i > 0) Divider(height: 1, thickness: 1, color: AppColor.line, indent: inset ? 11.2.r + 3.53.w : 0),
        c,
      ],
    ],
  );
}

/// Small rounded chip with an icon: "09:27 AM", "Retail", "3m 00s".
class InfoChip extends StatelessWidget {
  const InfoChip(this.icon, this.text, {super.key, this.tone});

  final IconData icon;
  final String text;
  final String? tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = tone == null ? (AppColor.ink2, AppColor.chip) : toneColors(tone);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.56.w, vertical: 0.67.h),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(3.21.r)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 4.01.r, color: tone == null ? AppColor.goldDeep : fg),
          SizedBox(width: 1.6.w),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(fontSize: 3.03.sp, height: 1.25, fontWeight: FontWeight.w600, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chips that go to the next line when there is no room.
class ChipWrap extends StatelessWidget {
  const ChipWrap(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 1.92.r, runSpacing: 1.92.r, children: children);
}

/// Something to do, in its colour: "Open in Maps", "Call".
class ActionPill extends StatelessWidget {
  const ActionPill(this.icon, this.label, {super.key, required this.onTap, this.tone = 'info', this.wide = false});

  final IconData icon;
  final String label, tone;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = toneColors(tone);
    return CupertinoButton(
      padding: EdgeInsets.symmetric(horizontal: 3.85.w, vertical: wide ? 1.48.h : 0.89.h),
      minimumSize: Size.zero,
      color: bg,
      borderRadius: BorderRadius.circular(3.85.r),
      onPressed: onTap,
      child: Row(
        mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 4.65.r, color: fg),
          SizedBox(width: 1.92.w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(fontSize: 3.53.sp, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// What somebody wrote, set apart from the facts.
class RemarkBox extends StatelessWidget {
  const RemarkBox(this.text, {super.key, this.label});

  final String text;
  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(horizontal: 3.53.w, vertical: 1.18.h),
    decoration: BoxDecoration(color: AppColor.chip, borderRadius: BorderRadius.circular(3.85.r)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 0.2.h),
          child: Icon(CupertinoIcons.text_bubble_fill, size: 4.17.r, color: AppColor.goldDeep),
        ),
        SizedBox(width: 2.24.w),
        Expanded(
          child: Text(
            label == null ? text : '$label: $text',
            style: AppText.body.copyWith(fontSize: 3.61.sp, height: 1.35),
          ),
        ),
      ],
    ),
  );
}

/// A tile that opens to show what is in it ("2 products").
class FoldTile extends StatefulWidget {
  const FoldTile({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    required this.child,
    this.open = false,
  });

  final IconData icon;
  final String title;
  final String? value;
  final Widget child;
  final bool open;

  @override
  State<FoldTile> createState() => _FoldTileState();
}

class _FoldTileState extends State<FoldTile> {
  late bool _open = widget.open;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColor.goldSoft.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(4.49.r),
    ),
    child: Column(
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            borderRadius: BorderRadius.circular(4.49.r),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3.53.w, vertical: 1.33.h),
              child: Row(
                children: [
                  Icon(widget.icon, size: 5.13.r, color: AppColor.goldDeep),
                  SizedBox(width: 2.56.w),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(fontSize: 3.77.sp),
                    ),
                  ),
                  if (widget.value != null) ...[
                    SizedBox(width: 1.92.w),
                    Text(
                      widget.value!,
                      style: AppText.title.copyWith(fontSize: 4.05.sp, color: AppColor.goldText),
                    ),
                  ],
                  SizedBox(width: 1.92.w),
                  AnimatedRotation(
                    turns: _open ? .5 : 0,
                    duration: Motion.of(context, Motion.change),
                    child: Icon(CupertinoIcons.chevron_down, size: 4.17.r, color: AppColor.goldText),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.of(context, Motion.change),
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(padding: EdgeInsets.fromLTRB(3.53.w, 0, 3.53.w, 0.89.h), child: widget.child)
              : const SizedBox(width: double.infinity),
        ),
      ],
    ),
  );
}

/// Products of an order: icon, name, how many, and the amount.
class ProductTiles extends StatelessWidget {
  const ProductTiles(this.items, {super.key});

  final List<J> items;

  @override
  Widget build(BuildContext context) => TileGroup([
    for (final i in items)
      AppTile(
        leading: const TileIcon(CupertinoIcons.cube_box_fill, tone: 'info'),
        title: i.s('name') ?? '',
        value: money(i.n('amount')),
        below: Padding(
          padding: EdgeInsets.only(left: 11.2.r + 3.53.w, top: 0.59.h),
          child: ChipWrap([
            if (i.i('pcs') > 0) InfoChip(CupertinoIcons.number, '${money(i.n('pcs'))} pcs'),
            if (i.i('box') > 0) InfoChip(CupertinoIcons.archivebox, '${money(i.n('box'))} box'),
            if (i.i('foc') > 0) InfoChip(CupertinoIcons.gift, '${money(i.n('foc'))} free', tone: 'ok'),
            if (i.has('rate')) InfoChip(CupertinoIcons.tag, 'Rate ${rate(i.n('rate'))}'),
            if (i.has('avg')) InfoChip(CupertinoIcons.tag, 'Average ${rate(i.n('avg'))}'),
          ]),
        ),
      ),
  ]);
}

/// A fitting icon and colour for a fact, by its label.
(IconData, String) factLook(String label) {
  final l = label.toLowerCase();
  bool has(String words) => words.split('|').any(l.contains);
  return switch (l) {
    _ when has('phone|call') => (CupertinoIcons.phone_fill, 'ok'),
    _ when has('email') => (CupertinoIcons.envelope_fill, 'info'),
    _ when has('address|venue|place|site') => (CupertinoIcons.location_solid, 'info'),
    _ when has('employee code|code|number') => (CupertinoIcons.number, 'gold'),
    _ when has('owner|person|contact|reports to|staff|guest|inquiry') => (CupertinoIcons.person_fill, 'gold'),
    _ when has('department') => (CupertinoIcons.building_2_fill, 'gold'),
    _ when has('designation') => (CupertinoIcons.rosette, 'gold'),
    _ when has('remark|note') => (CupertinoIcons.text_bubble_fill, 'warn'),
    _ when has('margin|profit|discount|%|percent|tax|premium|uplift') => (CupertinoIcons.percent, 'ok'),
    _ when has('cost|price|advance|total|rounded|ingredients') => (CupertinoIcons.money_dollar_circle_fill, 'gold'),
    _ when has('security|encryption|lock') => (CupertinoIcons.lock_shield_fill, 'ok'),
    _ when has('debug|developer') => (CupertinoIcons.hammer_fill, 'warn'),
    _ when has('memory|storage') => (CupertinoIcons.memories, 'info'),
    _ when has('network|sync|check-in|checkin') => (CupertinoIcons.antenna_radiowaves_left_right, 'info'),
    _ when has('sim') => (CupertinoIcons.creditcard_fill, 'info'),
    _ when has('battery') => (CupertinoIcons.battery_100, 'ok'),
    _ when has('model|app') => (CupertinoIcons.device_phone_portrait, 'info'),
    _ when has('policy|dashboard') => (CupertinoIcons.doc_text_fill, 'gold'),
    _ when has('task|order|service') => (CupertinoIcons.square_list_fill, 'gold'),
    _ when has('login|received|enrolled|valid|time|date|day|history|event|usage|hour') => (
      CupertinoIcons.clock_fill,
      'info',
    ),
    _ => (CupertinoIcons.circle_grid_hex_fill, 'gold'),
  };
}

/// Facts about one thing. A short value stands at the right of its label; a
/// long one (an address, a remark) goes under it and may take the full width.
class Facts extends StatelessWidget {
  const Facts(this.rows, {super.key});

  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) => TileGroup([
    for (final (label, value) in rows)
      () {
        final (icon, tone) = factLook(label);
        final text = value ?? '–';
        final long = text.length > 22 || text.contains('@') || text.contains('\n') || label.length + text.length > 34;
        if (!long) {
          return AppTile(
            leading: TileIcon(icon, tone: tone),
            title: label,
            value: text,
            quiet: true,
          );
        }
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 1.33.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TileIcon(icon, tone: tone),
              SizedBox(width: 3.53.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.small),
                    SizedBox(height: 0.2.h),
                    Text(text, style: AppText.title.copyWith(fontSize: 4.05.sp, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        );
      }(),
  ]);
}
