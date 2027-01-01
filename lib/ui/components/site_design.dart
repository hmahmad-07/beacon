import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/extensions/routes.dart';
import '../../core/extensions/sizer.dart';
import '../../core/models/project_model.dart';
import '../../core/resources/resources.dart';
import '../parc/motion.dart';

export 'site_widgets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Site design kit
//
// The building blocks of the Home, Site Home and Department screens, shared
// by every module screen so each site looks the same everywhere and uses its
// own colour (Paani blue, Corporate Canteen orange, Al Azeem brown, ...).
//
// A module's first screen wraps itself in [SiteScope]. Every screen opened
// from there with `context.pushSite(...)` keeps the same site colour, and
// Material widgets (buttons, switches, date pickers, loaders, refresh
// spinners) follow it through the scoped theme.
// ─────────────────────────────────────────────────────────────────────────────

/// Lightens (positive [delta]) or darkens (negative) a colour.
Color siteShade(Color color, double delta) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();
}

/// Dark partner of a site colour, for the night hero.
Color siteNight(Color accent) => siteShade(accent, -0.26);

/// Site colour for a shop ID (POS-0003 → Paani blue). Unknown or empty IDs
/// fall back to the app's navy.
Color siteAccentForShop(String? shopId) {
  final id = (shopId ?? '').trim().toLowerCase();
  if (id.isEmpty) return AppColor.night;
  for (final project in AppProject.all) {
    if (project.id.toLowerCase() == id) return project.accent;
  }
  return AppColor.night;
}

/// Logo asset for a shop ID, when the site is a known project.
String? siteAssetForShop(String? shopId) {
  final id = (shopId ?? '').trim().toLowerCase();
  if (id.isEmpty) return null;
  for (final project in AppProject.all) {
    if (project.id.toLowerCase() == id) return project.asset;
  }
  return null;
}

/// Theme for screens inside one site: the site colour becomes the primary
/// colour, so stock Material widgets pick it up.
ThemeData siteThemeData(ThemeData base, Color accent) {
  final soft = accent.withValues(alpha: 0.14);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      onPrimary: AppColor.white,
      secondary: accent,
      primaryContainer: soft,
      onPrimaryContainer: accent,
      secondaryContainer: soft,
      onSecondaryContainer: accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: 0.25),
      selectionHandleColor: accent,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: AppColor.white,
        elevation: 0,
        shape: const StadiumBorder(),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: AppColor.white,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: BorderSide(color: accent.withValues(alpha: 0.5)),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: accent),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: AppColor.white,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4.49.r),
        borderSide: BorderSide(color: accent, width: AppSize.stroke),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? accent : AppColor.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? accent.withValues(alpha: 0.35)
            : AppColor.line,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? accent : null,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? accent : AppColor.muted,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: accent,
      checkmarkColor: AppColor.white,
    ),
    tabBarTheme: base.tabBarTheme.copyWith(
      labelColor: accent,
      indicatorColor: accent,
    ),
    datePickerTheme: base.datePickerTheme.copyWith(
      headerBackgroundColor: accent,
      headerForegroundColor: AppColor.white,
      todayBorder: BorderSide(color: accent),
    ),
  );
}

/// Carries the current site colour down a screen's widget tree.
class SiteScope extends InheritedWidget {
  const SiteScope({super.key, required this.accent, required super.child});

  final Color accent;

  /// The site colour, or the app navy outside a site.
  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SiteScope>()?.accent ??
      AppColor.night;

  static Color? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SiteScope>()?.accent;

  /// Puts [child] inside the site's colour and theme.
  static Widget wrap({required Color accent, required Widget child}) {
    return SiteScope(
      accent: accent,
      child: Builder(
        builder: (context) =>
            Theme(data: siteThemeData(Theme.of(context), accent), child: child),
      ),
    );
  }

  @override
  bool updateShouldNotify(SiteScope oldWidget) => oldWidget.accent != accent;
}

// ───────────────────────────── Surfaces ─────────────────────────────

/// Shadow used by every white card.
List<BoxShadow> get siteCardShadow => AppShadow.card;

/// Press-to-shrink tap wrapper.
class SitePressable extends StatefulWidget {
  const SitePressable({
    super.key,
    required this.onTap,
    required this.child,
    this.scale = 0.97,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double scale;

  @override
  State<SitePressable> createState() => _SitePressableState();
}

class _SitePressableState extends State<SitePressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Motion.press,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// White rounded card with the soft shadow.
class SiteCard extends StatelessWidget {
  const SiteCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.radius = 20,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: margin,
      padding: padding ?? EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: color ?? AppColor.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: siteCardShadow,
        border: border,
      ),
      child: child,
    );
    return onTap == null ? card : SitePressable(onTap: onTap, child: card);
  }
}

/// Small rounded label (counts, statuses, chips).
class SitePill extends StatelessWidget {
  const SitePill(
    this.text, {
    super.key,
    required this.bg,
    required this.fg,
    this.icon,
    this.fontSize,
  });

  /// Tinted pill in [color].
  factory SitePill.tint(String text, Color color, {IconData? icon}) =>
      SitePill(text, bg: color.withValues(alpha: 0.12), fg: color, icon: icon);

  /// Solid pill in [color] with white text.
  factory SitePill.solid(String text, Color color, {IconData? icon}) =>
      SitePill(text, bg: color, fg: AppColor.white, icon: icon);

  final String text;
  final Color bg, fg;
  final IconData? icon;
  final double? fontSize;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(6.41.r),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 3.6.w, color: fg),
          SizedBox(width: 1.4.w),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize ?? 3.sp,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Square icon tile with the site gradient and glow.
class SiteIconBadge extends StatelessWidget {
  const SiteIconBadge(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.radius = 16,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = color ?? context.siteAccent;
    final box = size ?? 12.w;
    return Container(
      height: box,
      width: box,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [siteShade(base, 0.12), siteShade(base, -0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: AppShadow.glow(base, alpha: 0.32, drop: 4),
      ),
      child: Icon(icon, color: AppColor.white, size: box * 0.5),
    );
  }
}

// ───────────────────────────── Headers ─────────────────────────────

// ───────────────────────────── Content ─────────────────────────────

/// Figure card: tinted icon, big value and a label.
class SiteStatTile extends StatelessWidget {
  const SiteStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.caption,
    this.onTap,
    this.dense = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final String? caption;
  final VoidCallback? onTap;

  /// Smaller version for three tiles in a row.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.siteAccent;
    if (!dense) return _wide(c);
    return SiteCard(
      onTap: onTap,
      radius: dense ? 18 : 22,
      padding: dense
          ? EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.6.h)
          : EdgeInsets.all(3.6.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SiteIconBadge(
            icon,
            color: c,
            size: dense ? 10.26.r : 12.18.r,
            radius: 3.85.r,
          ),
          (dense ? 1.1 : 1.4).height,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: dense ? 4.4.sp : 5.4.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.ink,
              ),
            ),
          ),
          0.3.height,
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: dense ? 2.7.sp : 3.sp,
              color: AppColor.muted,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          if (caption != null) ...[
            0.3.height,
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 2.7.sp, color: c),
            ),
          ],
        ],
      ),
    );
  }

  /// Two in a row: the icon at the left, as in the other modules.
  Widget _wide(Color c) => SiteCard(
    onTap: onTap,
    padding: EdgeInsets.fromLTRB(3.85.w, 1.78.h, 3.21.w, 1.78.h),
    child: Row(
      children: [
        SiteIconBadge(icon, color: c, size: 10.9.r, radius: 3.53.r),
        SizedBox(width: 3.21.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: AppText.title.copyWith(
                    fontSize: 5.6.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.small.copyWith(fontSize: 3.03.sp, height: 1.25),
              ),
              if (caption != null)
                Text(
                  caption!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.small.copyWith(
                    fontSize: 2.7.sp,
                    color: c,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Round avatar with a site-coloured ring; shows initials when there is no
/// photo.
class SiteAvatar extends StatelessWidget {
  const SiteAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size,
    this.color,
  });

  final String name;
  final String? imageUrl;
  final double? size;
  final Color? color;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return '?';
    final list = parts.toList();
    final first = list.first[0];
    final last = list.length > 1 ? list.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.siteAccent;
    final s = size ?? 12.w;
    final fallback = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [siteShade(c, 0.12), c],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColor.white,
          fontWeight: FontWeight.w800,
          fontSize: s * 0.34,
        ),
      ),
    );
    final url = imageUrl?.trim() ?? '';
    return Container(
      width: s,
      height: s,
      padding: EdgeInsets.all(s * 0.05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: c.withValues(alpha: 0.35),
          width: AppSize.stroke,
        ),
      ),
      child: ClipOval(
        child: url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

// ───────────────────────────── Motion ─────────────────────────────

/// Opens [page] in [accent]'s site colour (for code that has the colour but
/// not a context inside the site).
Future<dynamic>? pushInSite(Color accent, Widget page) =>
    AppRoutes.push(SiteScope.wrap(accent: accent, child: page));

/// Two-option (or more) segmented switch in the site colour.
class SiteSegmented extends StatelessWidget {
  const SiteSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.icons,
  });

  final List<String> labels;
  final List<IconData>? icons;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(1.w),
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(AppSize.pill),
        boxShadow: siteCardShadow,
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: Motion.change,
                  padding: EdgeInsets.symmetric(vertical: 1.1.h),
                  decoration: BoxDecoration(
                    gradient: i == selected ? Section.parc.fill : null,
                    borderRadius: BorderRadius.circular(AppSize.pill),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icons != null && i < icons!.length) ...[
                        Icon(
                          icons![i],
                          size: 4.w,
                          color: i == selected
                              ? AppColor.white
                              : AppColor.muted,
                        ),
                        1.5.width,
                      ],
                      Flexible(
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 3.1.sp,
                            fontWeight: FontWeight.w700,
                            color: i == selected
                                ? AppColor.white
                                : AppColor.ink2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

extension SiteContext on BuildContext {
  /// The colour of the site this screen belongs to.
  Color get siteAccent => SiteScope.of(this);

  /// Opens [page] in the same site colour as this screen.
  Future<dynamic>? pushSite(Widget page) {
    final accent = SiteScope.maybeOf(this);
    if (accent == null) return AppRoutes.push(page);
    return AppRoutes.push(SiteScope.wrap(accent: accent, child: page));
  }
}
