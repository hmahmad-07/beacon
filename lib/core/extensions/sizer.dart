// Responsive class

import 'dart:math' as math;

import 'package:flutter/material.dart';

class SizeConfig {
  static late double screenWidth;
  static late double screenHeight;
  static late bool isMobile;
  static late bool isTablet;
  static late bool isDesktop;
  static late double scaleFactor;
  static late Orientation orientation;

  static void init(BuildContext context, {bool debug = false}) {
    screenWidth = MediaQuery.sizeOf(context).width;
    screenHeight = MediaQuery.sizeOf(context).height;
    orientation = MediaQuery.orientationOf(context);

    isMobile = screenWidth < 600;
    isTablet = screenWidth >= 600 && screenWidth < 1200;
    isDesktop = screenWidth >= 1200;

    if (isMobile) {
      scaleFactor = 0.8;
    } else if (isTablet) {
      scaleFactor = 1.0;
    } else if (isDesktop) {
      scaleFactor = 1.2;
    }

    if (orientation == Orientation.landscape) {
      scaleFactor *= 1.1;
    }

    if (isDesktop && screenWidth > 1800) {
      scaleFactor = 1.4;
    }

    scaleFactor = scaleFactor.clamp(0.8, 1.3);
  }

  /// Sizes grow with the screen up to a large phone; on a tablet or with the
  /// phone on its side they stop there, so text and cards don't become huge
  /// (or tiny) and the extra room goes to the content.
  static double get baseWidth =>
      math.min(screenWidth, screenHeight).clamp(280, 440).toDouble();
  static double get baseHeight => screenHeight.clamp(600, 950).toDouble();

  static int itemCount(int portrait, int landscape) {
    return orientation == Orientation.portrait ? portrait : landscape;
  }
}

extension SizeExtension on num {
  double get h => this * SizeConfig.baseHeight / 100 * SizeConfig.scaleFactor;
  double get w => this * SizeConfig.baseWidth / 100 * SizeConfig.scaleFactor;

  double get sp {
    final size = this * SizeConfig.baseWidth / 100 * SizeConfig.scaleFactor;
    // Small text is lifted towards 14 so nothing is too small to read
    // (7.5 becomes 10.4, 10 becomes 11.8); larger text keeps its size.
    return size > 0 && size < 14 ? 14 - (14 - size) * .55 : size;
  }

  double get r {
    return this * SizeConfig.baseWidth / 100 * SizeConfig.scaleFactor;
  }

  SizedBox get height => SizedBox(height: h);
  SizedBox get width => SizedBox(width: w);
}
