import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'options.dart';
import 'request.dart';

/// Flutter rendering for DiceBear requests.
extension DiceBearRequestWidget<T extends DiceBearStyleOptions>
    on DiceBearRequest<T> {
  /// Builds a network image widget for this request.
  ///
  /// SVG animation support depends on the Flutter SVG renderer.
  Widget toImage({
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
    Alignment alignment = Alignment.center,
    String? semanticsLabel,
    bool excludeFromSemantics = false,
    Clip clipBehavior = Clip.hardEdge,
    WidgetBuilder? placeholderBuilder,
    bool matchTextDirection = false,
    bool allowDrawingOutsideViewBox = false,
    SvgTheme? theme,
  }) {
    if (format == DiceBearFormat.json) {
      throw StateError('JSON is not an image format.');
    }
    if (format == DiceBearFormat.svg) {
      return SvgPicture.network(
        uri.toString(),
        key: key,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        semanticsLabel: semanticsLabel,
        excludeFromSemantics: excludeFromSemantics,
        clipBehavior: clipBehavior,
        placeholderBuilder: placeholderBuilder,
        matchTextDirection: matchTextDirection,
        allowDrawingOutsideViewBox: allowDrawingOutsideViewBox,
        theme: theme,
      );
    }
    return Image.network(
      uri.toString(),
      key: key,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      semanticLabel: semanticsLabel,
      excludeFromSemantics: excludeFromSemantics,
    );
  }
}
