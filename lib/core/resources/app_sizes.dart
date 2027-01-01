/// Measures that do not grow with the phone: hairlines, full rounding and the
/// width of text on a wide screen. Everything else uses sizer.dart
/// (`.w .h .r .sp`).
abstract final class AppSize {
  /// Both ends round, whatever the height.
  static const pill = 99.0;

  static const hairline = 1.0, stroke = 1.5, border = 2.0;

  /// The widest a button, a sheet and a form become on a tablet.
  static const buttonMax = 460.0, sheetMax = 560.0;

  /// The smallest thing a finger can hit, as Apple asks for.
  static const tap = 44.0;

  /// The web app's frame in a wide browser.
  static const webShadow = 24.0;

  /// The longer side of a photo that is sent to the server, in pixels.
  static const photo = 1200.0;

  /// The way of a day on the map.
  static const mapLine = 3;

  /// The height of an iPhone's wheel.
  static const wheel = 216.0;

  /// From this width on, tiles stand three in a row.
  static const wide = 560.0;

  /// The mark on the phone's own launch screen, which the first page goes on
  /// with (launch_background.xml, LaunchScreen.storyboard).
  static const launchMark = 118.0;
}
