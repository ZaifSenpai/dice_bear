import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

import 'options.dart';
import 'request.dart';
import 'styles.dart';

/// Compatibility builder for the pre-11.x package API.
@Deprecated('Use DiceBearRequest instead.')
class DiceBearBuilder {
  /// Creates a legacy builder.
  DiceBearBuilder({
    this.sprite = DiceBearStyle.random,
    this.seed = '',
    this.backgroundColor,
    this.radius = 0,
    this.size,
    this.scale = 100,
    this.flip = false,
    this.rotate = 0,
    this.translateX = 0,
    this.translateY = 0,
  });

  /// Creates a legacy builder with a random seed.
  DiceBearBuilder.withRandomSeed({
    this.sprite = DiceBearStyle.random,
    this.backgroundColor,
    this.radius = 0,
    this.size,
    this.scale = 100,
    this.flip = false,
    this.rotate = 0,
    this.translateX = 0,
    this.translateY = 0,
  }) : seed = _randomSeed();

  /// The requested style.
  final DiceBearStyle sprite;

  /// The avatar seed.
  final String seed;

  /// The background color.
  final Color? backgroundColor;

  /// The border radius.
  final int radius;

  /// The output size.
  final int? size;

  /// The legacy percentage scale, where 100 means original size.
  final int scale;

  /// Whether to flip horizontally.
  final bool flip;

  /// The rotation in degrees.
  final int rotate;

  /// The horizontal translation.
  final int translateX;

  /// The vertical translation.
  final int translateY;

  /// Builds an avatar using equivalent 11.x options.
  Avatar build() {
    final request = DiceBearRequest<DiceBearRawStyleOptions>(
      style: sprite,
      coreOptions: DiceBearCoreOptions(
        seed: seed,
        backgroundColor: backgroundColor == null
            ? null
            : DiceBearCoreOptions.fromColor(backgroundColor!),
        borderRadius: DiceBearRange.value(radius),
        size: size,
        scale: DiceBearRange.value(scale / 100),
        flip: [flip ? DiceBearFlip.horizontal : DiceBearFlip.none],
        rotate: DiceBearRange.value(rotate),
        translateX: DiceBearRange.value(translateX),
        translateY: DiceBearRange.value(translateY),
      ),
    );
    return Avatar._(request.uri);
  }
}

/// Compatibility wrapper for an SVG avatar.
@Deprecated('Use DiceBearRequest instead.')
class Avatar {
  Avatar._(this.svgUri);

  /// The SVG URI.
  final Uri svgUri;

  /// Fetches the SVG bytes.
  ///
  /// HTTP failures are surfaced as [DiceBearHttpException].
  Future<Uint8List?> asRawSvgBytes() async {
    final response = await http.get(svgUri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DiceBearHttpException(svgUri, response.statusCode, response.body);
    }
    return response.bodyBytes;
  }

  /// Builds an SVG network image.
  Widget toImage({
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
    Alignment alignment = Alignment.center,
    bool matchTextDirection = false,
    bool allowDrawingOutsideViewBox = false,
    WidgetBuilder? placeholderBuilder,
    String? semanticsLabel,
    bool excludeFromSemantics = false,
    Clip clipBehavior = Clip.hardEdge,
    SvgTheme? theme,
  }) => SvgPicture.network(
    svgUri.toString(),
    key: key,
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    matchTextDirection: matchTextDirection,
    allowDrawingOutsideViewBox: allowDrawingOutsideViewBox,
    placeholderBuilder: placeholderBuilder,
    semanticsLabel: semanticsLabel,
    excludeFromSemantics: excludeFromSemantics,
    clipBehavior: clipBehavior,
    theme: theme,
  );

  @override
  bool operator ==(Object other) => other is Avatar && svgUri == other.svgUri;

  @override
  int get hashCode => svgUri.hashCode;
}

String _randomSeed() {
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final random = Random();
  return String.fromCharCodes(
    Iterable.generate(
      16,
      (_) => chars.codeUnitAt(random.nextInt(chars.length)),
    ),
  );
}
