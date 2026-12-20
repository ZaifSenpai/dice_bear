import 'dart:collection';
import 'dart:convert';

import 'package:flutter/painting.dart';

import 'style_schemas.dart';
import 'styles.dart';

final _schemas = (jsonDecode(diceBearSchemaJson) as Map<String, dynamic>);
final _colorPattern = RegExp(
  r'^#?(?:[a-fA-F0-9]{3}|[a-fA-F0-9]{4}|[a-fA-F0-9]{6}|[a-fA-F0-9]{8})$',
);
const _universalOptions = <String, Map<String, Object>>{
  'tags': {'type': 'enum', 'list': true, 'open': true},
  'animation': {'type': 'boolean'},
  'animationSpeed': {'type': 'range', 'min': 0.1, 'max': 10},
  'animationDelay': {'type': 'range', 'min': -3600, 'max': 3600},
  'animationRespectReducedMotion': {'type': 'boolean'},
};

/// A fixed number or an inclusive range selected using the avatar seed.
class DiceBearRange {
  /// Creates a fixed value.
  const DiceBearRange.value(this.min) : max = null;

  /// Creates an inclusive range.
  const DiceBearRange.between(this.min, num this.max);

  /// The fixed value or lower bound.
  final num min;

  /// The upper bound, or `null` for a fixed value.
  final num? max;
}

/// A selection of style variants, optionally with relative weights.
class DiceBearVariants {
  /// Creates an unweighted selection.
  DiceBearVariants(List<String> values)
    : values = List<String>.unmodifiable(values),
      weights = null;

  /// Creates a weighted selection.
  DiceBearVariants.weighted(Map<String, num> weights)
    : weights = Map<String, num>.unmodifiable(weights),
      values = null;

  /// The unweighted variants, if specified.
  final List<String>? values;

  /// The weights by variant, if specified.
  final Map<String, num>? weights;
}

/// A direction in which an avatar can be flipped.
enum DiceBearFlip {
  /// Leaves the avatar unchanged.
  none,

  /// Flips horizontally.
  horizontal,

  /// Flips vertically.
  vertical,

  /// Flips both horizontally and vertically.
  both,
}

/// A background fill type.
enum DiceBearFill {
  /// Uses a solid color.
  solid,

  /// Uses a linear gradient.
  linear,

  /// Uses a radial gradient.
  radial,
}

/// The ordering of colors in a palette.
enum DiceBearColorOrder {
  /// Selects colors in seed-dependent order.
  random,

  /// Retains the supplied color order.
  fixed,
}

/// Options supported for every DiceBear style.
class DiceBearCoreOptions {
  /// Creates core options for an avatar.
  DiceBearCoreOptions({
    this.seed,
    this.size,
    List<DiceBearFlip>? flip,
    this.scale,
    this.borderRadius,
    this.rotate,
    this.translateX,
    this.translateY,
    List<String>? backgroundColor,
    List<DiceBearFill>? backgroundColorFill,
    this.backgroundColorFillStops,
    this.backgroundColorAngle,
    this.backgroundColorOrder,
    List<String>? tags,
    this.animation,
    this.animationSpeed,
    this.animationDelay,
    this.animationRespectReducedMotion,
  }) : flip = flip == null ? null : List.unmodifiable(flip),
       tags = tags == null ? null : List.unmodifiable(tags),
       backgroundColor = backgroundColor == null
           ? null
           : List.unmodifiable(backgroundColor),
       backgroundColorFill = backgroundColorFill == null
           ? null
           : List.unmodifiable(backgroundColorFill);

  /// The seed used to generate the avatar.
  final String? seed;

  /// The output size in pixels.
  final int? size;

  /// The permitted flip directions.
  final List<DiceBearFlip>? flip;

  /// The scale factor, where one is the original size.
  final DiceBearRange? scale;

  /// The border radius as a percentage.
  final DiceBearRange? borderRadius;

  /// The rotation in degrees.
  final DiceBearRange? rotate;

  /// The horizontal translation as a percentage.
  final DiceBearRange? translateX;

  /// The vertical translation as a percentage.
  final DiceBearRange? translateY;

  /// The background colors.
  final List<String>? backgroundColor;

  /// The permitted background fill types.
  final List<DiceBearFill>? backgroundColorFill;

  /// The number of gradient stops.
  final DiceBearRange? backgroundColorFillStops;

  /// The background gradient angle in degrees.
  final DiceBearRange? backgroundColorAngle;

  /// The background color ordering.
  final DiceBearColorOrder? backgroundColorOrder;

  /// The tags used to filter avatar variants.
  final List<String>? tags;

  /// Whether supported animations play.
  final bool? animation;

  /// The animation playback speed.
  final DiceBearRange? animationSpeed;

  /// The animation start offset in seconds.
  final DiceBearRange? animationDelay;

  /// Whether animations respect the viewer's reduced-motion preference.
  final bool? animationRespectReducedMotion;

  /// Converts a Flutter color to a DiceBear color, preserving transparency.
  static List<String> fromColor(Color color) {
    final argb = color.toARGB32();
    final rgba = ((argb & 0x00ffffff) << 8) | ((argb >> 24) & 0xff);
    final value = (argb >> 24) == 0xff ? rgba >> 8 : rgba;
    return [value.toRadixString(16).padLeft((argb >> 24) == 0xff ? 6 : 8, '0')];
  }

  /// Converts the options to validated HTTP query parameters.
  Map<String, String> toQueryParameters() =>
      serializeDiceBearOptions(DiceBearStyle.adventurer, {
        'seed': seed,
        'size': size,
        'flip': flip?.map((value) => value.name).toList(),
        'scale': scale,
        'borderRadius': borderRadius,
        'rotate': rotate,
        'translateX': translateX,
        'translateY': translateY,
        'backgroundColor': backgroundColor,
        'backgroundColorFill': backgroundColorFill
            ?.map((value) => value.name)
            .toList(),
        'backgroundColorFillStops': backgroundColorFillStops,
        'backgroundColorAngle': backgroundColorAngle,
        'backgroundColorOrder': backgroundColorOrder?.name,
        'tags': tags,
        'animation': animation,
        'animationSpeed': animationSpeed,
        'animationDelay': animationDelay,
        'animationRespectReducedMotion': animationRespectReducedMotion,
      });
}

/// The common contract for options belonging to a DiceBear style.
abstract class DiceBearStyleOptions {
  /// Creates options for [style], copying mutable collections.
  DiceBearStyleOptions(this.style, {required Map<String, Object?> values})
    : values = Map<String, Object?>.unmodifiable(
        values.map(
          (key, value) => MapEntry(
            key,
            value is List<String> ? List<String>.unmodifiable(value) : value,
          ),
        ),
      );

  /// The associated style, or `null` for raw options.
  final DiceBearStyle? style;

  /// The immutable option values.
  final Map<String, Object?> values;

  /// Converts the options to validated HTTP query parameters.
  Map<String, String> toQueryParameters() =>
      serializeDiceBearOptions(style, values);
}

/// Custom query parameters for options not represented by the snapshot.
///
/// Raw options validate their value shapes but do not validate option names or
/// allowed values against a style schema.
class DiceBearRawStyleOptions extends DiceBearStyleOptions {
  /// Creates raw style options.
  DiceBearRawStyleOptions(Map<String, Object?> values)
    : super(null, values: values);
}

/// Serializes options using the captured 11.x schema when [style] is provided.
Map<String, String> serializeDiceBearOptions(
  DiceBearStyle? style,
  Map<String, Object?> values,
) {
  final schema = style == null
      ? null
      : _schemas[style.value] as Map<String, dynamic>?;
  if (style != null && schema == null) {
    throw ArgumentError.value(style, 'style', 'Must be a concrete style.');
  }
  final result = SplayTreeMap<String, String>();
  for (final entry in values.entries) {
    final value = entry.value;
    if (value == null) continue;
    final descriptor = schema == null
        ? null
        : (schema[entry.key] as Map<String, dynamic>?) ??
              _universalOptions[entry.key];
    if (schema != null && descriptor == null) {
      throw ArgumentError.value(
        entry.key,
        'option',
        'Not supported by $style.',
      );
    }
    result[entry.key] = _serializeValue(entry.key, value, descriptor);
  }
  return Map<String, String>.unmodifiable(result);
}

String _serializeValue(
  String name,
  Object value,
  Map<String, dynamic>? descriptor,
) {
  final type = descriptor?['type'] as String?;
  if (value is DiceBearRange) {
    if (type != null && type != 'range') {
      throw ArgumentError.value(value, name, 'Expected $type.');
    }
    final numbers = [value.min, if (value.max != null) value.max!];
    for (final number in numbers) {
      _validateNumber(name, number, descriptor);
      if (name.endsWith('FillStops') && number != number.roundToDouble()) {
        throw ArgumentError.value(number, name, 'Must be an integer.');
      }
    }
    if (value.max != null && value.min > value.max!) {
      throw ArgumentError.value(
        value,
        name,
        'Lower bound exceeds upper bound.',
      );
    }
    return numbers.join(',');
  }
  if (value is DiceBearVariants) {
    if (descriptor != null && descriptor['weighted'] != true) {
      throw ArgumentError.value(
        value,
        name,
        'Does not support weighted variants.',
      );
    }
    final variants = value.values;
    if (variants != null) {
      return _serializeList(name, variants, descriptor);
    }
    final weights = value.weights!;
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, name, 'Must not be empty.');
    }
    return weights.entries
        .map((entry) {
          _validateString(name, entry.key, descriptor);
          if (!entry.value.isFinite || entry.value < 0) {
            throw ArgumentError.value(
              entry.value,
              name,
              'Weight must be nonnegative.',
            );
          }
          return '${entry.key}:${entry.value}';
        })
        .join(',');
  }
  if (value is List<String>) {
    if (descriptor != null && descriptor['list'] != true) {
      throw ArgumentError.value(value, name, 'Does not accept a list.');
    }
    return _serializeList(name, value, descriptor);
  }
  if (value is String) {
    if (type != null && type != 'string' && type != 'enum') {
      throw ArgumentError.value(value, name, 'Expected $type.');
    }
    if (type == 'enum') _validateString(name, value, descriptor);
    return value;
  }
  if (value is num) {
    if (type != null && type != 'number') {
      throw ArgumentError.value(value, name, 'Expected $type.');
    }
    _validateNumber(name, value, descriptor);
    return value.toString();
  }
  if (value is bool && (type == null || type == 'boolean')) {
    return value.toString();
  }
  throw ArgumentError.value(value, name, 'Unsupported option value.');
}

String _serializeList(
  String name,
  List<String> values,
  Map<String, dynamic>? descriptor,
) {
  if (values.isEmpty) {
    throw ArgumentError.value(values, name, 'Must not be empty.');
  }
  for (final value in values) {
    _validateString(name, value, descriptor);
  }
  return values.join(',');
}

void _validateString(
  String name,
  String value,
  Map<String, dynamic>? descriptor,
) {
  if (value.trim().isEmpty || value.contains(',')) {
    throw ArgumentError.value(
      value,
      name,
      'Must be nonempty and contain no comma.',
    );
  }
  final type = descriptor?['type'];
  if (type == 'color' && !_colorPattern.hasMatch(value)) {
    throw ArgumentError.value(value, name, 'Must be a hex color.');
  }
  if (type == 'enum' && descriptor?['open'] != true) {
    final allowed = descriptor?['values'] as List<dynamic>;
    if (!allowed.contains(value)) {
      throw ArgumentError.value(value, name, 'Not supported by this style.');
    }
  }
}

void _validateNumber(String name, num value, Map<String, dynamic>? descriptor) {
  final min = descriptor?['min'] as num?;
  final max = descriptor?['max'] as num?;
  if (!value.isFinite ||
      (min != null && value < min) ||
      (max != null && value > max)) {
    throw ArgumentError.value(value, name, 'Must be between $min and $max.');
  }
}
