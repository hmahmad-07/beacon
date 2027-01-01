import 'package:flutter/cupertino.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/extensions/sizer.dart';
import '../../core/extensions/routes.dart';
import '../../core/network/parc_api.dart';
import '../../core/utils/json_x.dart';
import '../components/custom_appbar.dart';
import 'loading.dart';
import 'motion.dart';
import 'theme.dart';

export 'tiles.dart';

/// Cream page with soft gold, blue and rose curves behind the content.
class CreamBackdrop extends StatelessWidget {
  const CreamBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: P.cream,
    child: CustomPaint(painter: const _CurvesPainter(), child: child),
  );
}

class _CurvesPainter extends CustomPainter {
  const _CurvesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    Paint fill(Color a, Color b, Rect r) => Paint()
      ..shader = LinearGradient(colors: [a, b], begin: Alignment.topRight, end: Alignment.bottomLeft).createShader(r);

    final top = Path()
      ..moveTo(w * .42, 0)
      ..cubicTo(w * .55, 70, w * .86, 40, w, 190)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(top, fill(const Color(0x59F0CC6C), const Color(0x0DF0CC6C), top.getBounds()));
    final inner = Path()
      ..moveTo(w * .66, 0)
      ..cubicTo(w * .72, 44, w * .93, 30, w, 112)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(inner, fill(const Color(0x4DE8A98A), const Color(0x0DE8A98A), inner.getBounds()));
    canvas.drawPath(
      Path()
        ..moveTo(w * .36, 0)
        ..cubicTo(w * .52, 92, w * .84, 56, w, 226),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x66D4A843),
    );
    final left = Path()
      ..moveTo(0, size.height * .52)
      ..cubicTo(34, size.height * .6, 8, size.height * .72, 40, size.height * .84)
      ..cubicTo(60, size.height * .92, 20, size.height, 0, size.height)
      ..close();
    canvas.drawPath(left, fill(const Color(0x241C91B5), const Color(0x0A1C91B5), left.getBounds()));
  }

  @override
  bool shouldRepaint(_CurvesPainter oldDelegate) => false;
}

/// White rounded card with a soft shadow. Shrinks a little when pressed.
class ParcCard extends StatelessWidget {
  const ParcCard({super.key, required this.child, this.onTap, this.padding, this.margin, this.edge});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding, margin;

  /// Thin colour strip on the left, e.g. the unit's colour.
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(6.41.r);
    return Padding(
      padding: margin ?? EdgeInsets.only(bottom: 1.78.h),
      child: PressScale(
        on: onTap != null,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: radius, boxShadow: P.shadow),
          child: Material(
            color: P.card,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                decoration: edge == null
                    ? null
                    : BoxDecoration(
                        border: Border(
                          left: BorderSide(color: edge!, width: 1.28.r),
                        ),
                      ),
                padding: padding ?? EdgeInsets.all(4.49.r),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark hero of the dashboard, with gold, blue and rose glows.
class NightHero extends StatelessWidget implements Flush {
  const NightHero({super.key, required this.child, this.colors, this.padding});

  final Widget child;

  /// Unit colours (main, dark) for a person's page; the PARC night otherwise.
  final (Color, Color)? colors;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    Widget glow(Color color, double alpha, Alignment at, double radius) => Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: at,
            radius: radius,
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7.69.r),
        border: Border.all(color: P.gold.withValues(alpha: .28)),
        gradient: LinearGradient(
          colors: c == null ? [P.night, P.night2] : [Color.lerp(c.$2, P.night, .35)!, P.night2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [BoxShadow(color: Color(0x33070A12), blurRadius: 24, offset: Offset(0, 12))],
      ),
      child: Stack(
        children: [
          glow(c?.$1 ?? const Color(0xFFE5B952), .34, const Alignment(1.1, -1.2), 1.1),
          glow(const Color(0xFF1C91B5), .24, const Alignment(-1.1, 1.3), 1),
          if (c == null) glow(const Color(0xFFE0115F), .15, const Alignment(.7, 1.5), .9),
          const Positioned.fill(child: Sheen()),
          Padding(padding: padding ?? EdgeInsets.all(5.77.r), child: child),
        ],
      ),
    );
  }
}

/// Small pill on the dark hero.
class HeroPill extends StatelessWidget {
  const HeroPill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 3.53.w, vertical: 0.74.h),
    decoration: BoxDecoration(
      color: P.goldLight.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: P.goldLight.withValues(alpha: .35)),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: P.goldLight, fontSize: 3.03.sp, fontWeight: FontWeight.w700),
    ),
  );
}

enum ButtonLook { gold, dark, outline, light }

/// Fully rounded button.
class PillButton extends StatelessWidget {
  const PillButton(
    this.label, {
    super.key,
    required this.onTap,
    this.icon,
    this.trailing,
    this.look = ButtonLook.gold,
    this.busy = false,
    this.wide = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon, trailing;
  final ButtonLook look;
  final bool busy, wide;

  @override
  Widget build(BuildContext context) {
    final fg = switch (look) {
      ButtonLook.gold => const Color(0xFF1A1205),
      ButtonLook.dark => Colors.white,
      ButtonLook.outline => Colors.white,
      ButtonLook.light => P.ink,
    };
    return PressScale(
      on: onTap != null && !busy,
      child: AnimatedOpacity(
        duration: Motion.of(context, Motion.change),
        opacity: onTap == null && !busy ? .55 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: switch (look) {
              ButtonLook.gold => P.goldFill,
              ButtonLook.dark => Section.parc.fill,
              _ => null,
            },
            color: switch (look) {
              ButtonLook.outline => Colors.white.withValues(alpha: .08),
              ButtonLook.light => Colors.white,
              _ => null,
            },
            border: switch (look) {
              ButtonLook.dark => Border.all(color: P.gold.withValues(alpha: .5)),
              ButtonLook.outline => Border.all(color: Colors.white.withValues(alpha: .24)),
              ButtonLook.light => Border.all(color: P.line),
              _ => null,
            },
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: busy ? null : onTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: wide ? 16.67.r : 14.1.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.77.w),
                  child: Row(
                    mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (busy) AppSpinner(color: fg) else if (icon != null) Icon(icon, size: 5.77.r, color: fg),
                      if (busy || icon != null) SizedBox(width: 2.56.w),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fg, fontSize: wide ? 4.81.sp : 4.2.sp, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (trailing != null) ...[SizedBox(width: 1.92.w), Icon(trailing, size: 5.45.r, color: fg)],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks the app bar: the round buttons inside it have a line, no shadow.
class OnBar extends InheritedWidget {
  const OnBar({super.key, required super.child});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<OnBar>() != null;

  @override
  bool updateShouldNotify(OnBar oldWidget) => false;
}

/// White round icon button.
class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, {super.key, required this.onTap, this.tooltip, this.busy = false});

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bar = OnBar.of(context);
    final size = bar ? 13.5.r : 14.1.r;
    return Tooltip(
      message: tooltip ?? '',
      child: PressScale(
        on: onTap != null && !busy,
        scale: .9,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: bar ? null : P.shadow),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(side: BorderSide(color: P.line)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: busy ? null : onTap,
              child: SizedBox(
                width: size,
                height: size,
                child: busy
                    ? const Center(child: AppSpinner())
                    : Icon(icon, size: 6.1.r, color: onTap == null ? P.line : P.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter chip. The chosen one is dark, like the first category in the design.
class ParcChip extends StatelessWidget {
  const ParcChip(this.label, {super.key, required this.on, required this.onTap, this.logo, this.count});

  final String label;
  final bool on;
  final VoidCallback onTap;
  final String? logo;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(right: 2.56.w),
    child: Semantics(
      selected: on,
      button: true,
      child: PressScale(
        scale: .95,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.change),
          curve: Motion.curve,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: on
                ? Section.parc.fill
                : const LinearGradient(
                    colors: [Colors.white, Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            border: Border.all(color: on ? P.gold.withValues(alpha: .6) : P.line),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 1.33.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (logo != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(1.6.r),
                        child: Image.asset(logo!, width: 5.77.r, height: 5.77.r),
                      ),
                      SizedBox(width: 2.24.w),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 3.61.sp,
                        fontWeight: FontWeight.w700,
                        color: on ? Colors.white : P.ink2,
                      ),
                    ),
                    if (count != null) ...[
                      SizedBox(width: 1.92.w),
                      Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 3.61.sp,
                          fontWeight: FontWeight.w800,
                          color: on ? P.goldLight : P.goldText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A row of chips that scrolls sideways to the edge of the screen.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 12.82.r,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 5.77.w),
      children: children,
    ),
  );
}

/// Coloured status word.
class ToneTag extends StatelessWidget {
  const ToneTag(this.text, {super.key, this.tone});

  ToneTag.of(J tag, {super.key}) : text = tag.s('text') ?? '', tone = tag.s('tone');

  final String text;
  final String? tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = toneColors(tone);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.88.w, vertical: 0.59.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: fg.withValues(alpha: .16)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 2.74.sp, height: 1.2, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// The unit's logo and short name.
class SiteTag extends StatelessWidget {
  const SiteTag(this.site, {super.key});

  final J site;

  @override
  Widget build(BuildContext context) {
    if (site.isEmpty) return const SizedBox.shrink();
    final brand = unitBrand(site.s('key'));
    return Container(
      padding: EdgeInsets.fromLTRB(1.28.w, 0.44.h, 2.88.w, 0.44.h),
      decoration: BoxDecoration(color: brand.main.withValues(alpha: .09), borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (brand.logo != null)
            ClipOval(
              child: Image.asset(brand.logo!, width: 5.13.r, height: 5.13.r),
            ),
          SizedBox(width: 1.6.w),
          Text(
            site.s('label') ?? '',
            style: TextStyle(fontSize: 2.74.sp, fontWeight: FontWeight.w700, color: Color.lerp(brand.main, P.ink, .35)),
          ),
        ],
      ),
    );
  }
}

/// A photo from the server.
class NetPhoto extends StatelessWidget {
  const NetPhoto(this.url, {super.key, this.fit = BoxFit.cover, this.fallback, this.needsLogin = false});

  final String url;
  final BoxFit fit;
  final Widget? fallback;

  /// True for files that need the login (app icons).
  final bool needsLogin;

  @override
  Widget build(BuildContext context) {
    final empty =
        fallback ??
        ColoredBox(
          color: const Color(0xFFEDEAE2),
          child: Icon(CupertinoIcons.photo, color: P.muted, size: 5.77.r),
        );
    if (kIsWeb) {
      return Image.network(
        url,
        fit: fit,
        headers: needsLogin ? ParcApi.authHeaders : null,
        webHtmlElementStrategy: needsLogin ? WebHtmlElementStrategy.never : WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => empty,
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      httpHeaders: needsLogin ? ParcApi.authHeaders : null,
      memCacheWidth: 900,
      placeholder: (_, _) => const ColoredBox(color: Color(0xFFEDEAE2)),
      errorWidget: (_, _, _) => empty,
    );
  }
}

/// Person photo, or their first letter.
class Avatar extends StatelessWidget {
  const Avatar(this.person, {super.key, double? size, this.ring = false}) : _size = size;

  final J person;
  final double? _size;
  double get size => _size ?? 14.1.r;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final brand = unitBrand(person.j('site').s('key'));
    final name = person.s('name') ?? '?';
    final letter = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [brand.main, brand.dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          name[0].toUpperCase(),
          style: TextStyle(color: Colors.white, fontSize: size * .4, fontWeight: FontWeight.w800),
        ),
      ),
    );
    final url = person.s('photo');
    return Container(
      width: size,
      height: size,
      padding: ring ? EdgeInsets.all(0.8.r) : EdgeInsets.zero,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: ring ? P.goldFill : null),
      child: ClipOval(
        child: SizedBox.expand(child: url == null ? letter : NetPhoto(url, fallback: letter)),
      ),
    );
  }
}

/// Small photos in a row. Tap one to see it full screen.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip(this.photos, {super.key, double? size}) : _size = size;

  final List<String> photos;
  final double? _size;
  double get size => _size ?? 19.87.r;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 2.56.r,
    runSpacing: 2.56.r,
    children: [
      for (final (i, url) in photos.indexed)
        Semantics(
          button: true,
          label: 'Photo ${i + 1}',
          child: GestureDetector(
            onTap: () => AppRoutes.push(PhotoView(photos: photos, start: i)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3.85.r),
              child: SizedBox(width: size, height: size, child: NetPhoto(url)),
            ),
          ),
        ),
    ],
  );
}

/// Photos three in a row, over the whole width.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid(this.photos, {super.key});

  final List<String> photos;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => PhotoStrip(photos, size: (box.maxWidth - 2.56.r * 2) / 3 - .1));
}

class PhotoView extends StatefulWidget implements EdgeToEdge {
  const PhotoView({super.key, required this.photos, this.start = 0, this.needsLogin = false});

  final List<String> photos;
  final int start;

  /// Photos that only a signed-in person may see.
  final bool needsLogin;

  @override
  State<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends State<PhotoView> {
  late final PageController _pages = PageController(initialPage: widget.start);
  late final ValueNotifier<int> _at = ValueNotifier(widget.start);

  @override
  void dispose() {
    _pages.dispose();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: _at,
    builder: (context, at, pages) => Scaffold(
      backgroundColor: Colors.black,
      appBar: CustomAppBar(title: widget.photos.length == 1 ? 'Photo' : 'Photo ${at + 1} of ${widget.photos.length}'),
      body: pages,
    ),
    child: SafeArea(
      child: PageView(
        controller: _pages,
        onPageChanged: (i) => _at.value = i,
        children: [
          for (final url in widget.photos)
            InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: NetPhoto(url, fit: BoxFit.contain, needsLogin: widget.needsLogin),
              ),
            ),
        ],
      ),
    ),
  );
}

/// One number with its label.
class Stat {
  const Stat(this.value, this.label, {this.small, this.icon, this.tone, this.onTap});

  final String value, label;
  final String? small;
  final IconData? icon;
  final String? tone;
  final VoidCallback? onTap;
}

/// Number tiles, two in a row (three on wide screens).
class StatGrid extends StatelessWidget implements Flush {
  const StatGrid(this.stats, {super.key});

  final List<Stat> stats;

  static const _pairs = [
    (Color(0xFFE5B952), Color(0xFFA5741D)),
    (Color(0xFF38BDF8), Color(0xFF1D4ED8)),
    (Color(0xFF34D399), Color(0xFF047857)),
    (Color(0xFFFB7185), Color(0xFFBE123C)),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth > 560 ? 3 : 2;
      final width = (box.maxWidth - 3.21.r * (columns - 1)) / columns - .1;
      return Wrap(
        spacing: 3.21.r,
        runSpacing: 3.21.r,
        children: [
          for (final (i, s) in stats.indexed)
            SizedBox(
              width: width,
              child: Enter(index: i, scale: .94, child: _tile(s, _pairs[i % _pairs.length])),
            ),
        ],
      );
    },
  );

  Widget _tile(Stat s, (Color, Color) pair) => ParcCard(
    margin: EdgeInsets.zero,
    padding: EdgeInsets.fromLTRB(3.85.w, 1.78.h, 3.21.w, 1.78.h),
    onTap: s.onTap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: 17.31.r),
      child: Row(
        children: [
          if (s.icon != null) ...[
            Container(
              width: 10.9.r,
              height: 10.9.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3.53.r),
                gradient: LinearGradient(
                  colors: [pair.$1, pair.$2],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(s.icon, size: 5.77.r, color: Colors.white),
            ),
            SizedBox(width: 3.21.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: CountUp(
                    s.value,
                    builder: (context, value) => Text.rich(
                      TextSpan(
                        text: value,
                        children: [
                          if (s.small != null)
                            TextSpan(
                              text: s.small,
                              style: TextStyle(fontSize: 3.61.sp, fontWeight: FontWeight.w600, color: P.muted),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 6.09.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: s.tone == null ? P.ink : toneColors(s.tone).$1,
                      ),
                    ),
                  ),
                ),
                Text(
                  s.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: P.small.copyWith(fontSize: 3.03.sp, height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Section heading with an optional "See all".
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.note, this.more = 'See all', this.onMore, this.top});

  /// The same heading with other space above it. `entering` uses it so that a
  /// heading is as far from a card as from anything else.
  Heading.after(Heading h, this.top)
    : text = h.text,
      note = h.note,
      more = h.more,
      onMore = h.onMore,
      super(key: h.key);

  final double? top;

  final String text, more;
  final String? note;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top ?? 2.67.h, bottom: 1.48.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: P.h2),
              if (note != null) Text(note!, style: P.small),
            ],
          ),
        ),
        if (onMore != null)
          InkWell(
            onTap: onMore,
            borderRadius: BorderRadius.circular(99),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 1.92.w, vertical: 1.48.h),
              child: Row(
                children: [
                  Text(
                    more,
                    style: TextStyle(fontSize: 3.61.sp, fontWeight: FontWeight.w700, color: P.goldText),
                  ),
                  SizedBox(width: 0.96.w),
                  Icon(CupertinoIcons.arrow_right, size: 4.81.r, color: P.goldText),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Rounded icon in a section's colours.
class GradientIcon extends StatelessWidget {
  const GradientIcon(this.icon, {super.key, required this.section, this.accent, double? size}) : _size = size;

  final Color? accent;

  final IconData icon;
  final Section section;
  final double? _size;
  double get size => _size ?? 14.1.r;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: accent == null
          ? section.fill
          : LinearGradient(
              colors: [Color.lerp(accent, Colors.white, .22)!, accent!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      borderRadius: BorderRadius.circular(size * .32),
      boxShadow: [BoxShadow(color: section.dark.withValues(alpha: .28), blurRadius: 10, offset: const Offset(0, 5))],
    ),
    child: Icon(icon, size: size * .5, color: section == Section.admin ? const Color(0xFF1A1205) : Colors.white),
  );
}

/// Tile that opens a page; used in the section tabs.
class MenuTile {
  const MenuTile(this.icon, this.title, this.note, this.page);

  final IconData icon;
  final String title, note;
  final Widget Function() page;
}

class MenuGrid extends StatelessWidget implements Flush {
  const MenuGrid(this.tiles, {super.key, this.section = Section.parc, this.accent});

  final List<MenuTile> tiles;
  final Section section;

  /// A site's colour, instead of the section's.
  final Color? accent;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth > 560 ? 3 : 2;
      final width = (box.maxWidth - 3.21.r * (columns - 1)) / columns - .1;
      return Wrap(
        spacing: 3.21.r,
        runSpacing: 3.21.r,
        children: [
          for (final (i, t) in tiles.indexed)
            SizedBox(
              width: width,
              child: Enter(
                index: i + 1,
                scale: .94,
                child: ParcCard(
                  margin: EdgeInsets.zero,
                  onTap: () => AppRoutes.push(t.page()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientIcon(t.icon, section: section, accent: accent, size: 12.82.r),
                          const Spacer(),
                          Icon(CupertinoIcons.arrow_up_right, size: 5.77.r, color: P.goldDeep),
                        ],
                      ),
                      SizedBox(height: 1.78.h),
                      Text(t.title, style: P.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      SizedBox(height: 0.3.h),
                      SizedBox(
                        height: 10.26.r,
                        child: Text(
                          t.note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: P.small.copyWith(fontSize: 3.03.sp, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Horizontal bars, longest first: "Android 14 ▬▬▬ 6".
class Bars extends StatelessWidget {
  const Bars(this.rows, {super.key, required this.section, this.whole});

  /// The length of a full bar, e.g. 100 for percents; the longest row without it.
  final num? whole;

  final List<(String label, num value, String text)> rows;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final top = whole ?? rows.fold<num>(1, (m, r) => r.$2 > m ? r.$2 : m);
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 0.89.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: P.body.copyWith(fontSize: 3.61.sp),
                      ),
                    ),
                    Text(r.$3, style: P.title.copyWith(fontSize: 3.61.sp)),
                  ],
                ),
                SizedBox(height: 0.74.h),
                ProgressLine(r.$2 / top, colors: [section.light, section.dark]),
              ],
            ),
          ),
      ],
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(this.value, {super.key, this.colors, double? height}) : _height = height;

  final double value;
  final double? _height;
  double get height => _height ?? 2.24.r;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(color: const Color(0xFFEDEAE2), borderRadius: BorderRadius.circular(99)),
    child: Grow(
      value.clamp(0, 1).toDouble(),
      builder: (context, v) => FractionallySizedBox(
        widthFactor: v,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: LinearGradient(colors: colors ?? [P.goldLight, P.goldDeep]),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

/// Short sentences with a gold dot, like the dashboard's day notes.
class Notes extends StatelessWidget {
  const Notes(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final line in lines)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 0.59.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 1.92.r,
                height: 1.92.r,
                margin: EdgeInsets.only(top: 1.04.h, right: 3.21.w),
                decoration: const BoxDecoration(shape: BoxShape.circle, color: P.gold),
              ),
              Expanded(
                child: Text(line, style: P.body.copyWith(fontSize: 3.9.sp)),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Icon, sentence and an optional button, for empty lists and errors.
class Message extends StatelessWidget {
  const Message(this.text, {super.key, this.icon = CupertinoIcons.tray_fill, this.action, this.onAction});

  final String text;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 5.33.h, horizontal: 7.69.w),
    child: Enter(
      child: Column(
        children: [
          Container(
            width: 23.08.r,
            height: 23.08.r,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: P.goldSoft),
            child: Icon(icon, size: 10.26.r, color: P.goldDeep),
          ),
          SizedBox(height: 2.07.h),
          Text(text, textAlign: TextAlign.center, style: P.body),
          if (action != null) ...[
            SizedBox(height: 2.37.h),
            PillButton(action!, onTap: onAction, look: ButtonLook.dark, icon: CupertinoIcons.arrow_clockwise),
          ],
        ],
      ),
    ),
  );
}
