import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// The gradients of the app.
abstract final class AppGradient {
  static const gold = LinearGradient(
    colors: [AppColor.goldLight, AppColor.gold, AppColor.goldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// From the top left to the bottom right, as on every icon and tile.
  static LinearGradient slant(Color light, Color dark) =>
      LinearGradient(colors: [light, dark], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

/// The shadows of the app.
abstract final class AppShadow {
  /// Under every white card.
  static const card = [
    BoxShadow(color: AppColor.pressed, blurRadius: 18, offset: Offset(0, 8)),
    BoxShadow(color: AppColor.shadowNear, blurRadius: 3, offset: Offset(0, 1)),
  ];

  /// Under the dark cards.
  static const night = [BoxShadow(color: AppColor.nightShadow, blurRadius: 24, offset: Offset(0, 12))];

  /// On the first screens, whose ground is darker still.
  static const onNight = [BoxShadow(color: AppColor.shadow35, blurRadius: 24, offset: Offset(0, 12))];
  static const deep = [BoxShadow(color: AppColor.shadow40, blurRadius: 22, offset: Offset(0, 12))];

  /// The light of a coloured icon or button on the page.
  static List<BoxShadow> glow(Color color, {double alpha = .28, double blur = 10, double drop = 5}) => [
    BoxShadow(
      color: color.withValues(alpha: alpha),
      blurRadius: blur,
      offset: Offset(0, drop),
    ),
  ];
}
