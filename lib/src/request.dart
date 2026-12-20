import 'dart:collection';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'options.dart';
import 'styles.dart';

/// Output formats offered by the DiceBear HTTP API.
enum DiceBearFormat {
  /// SVG image.
  svg,

  /// PNG image.
  png,

  /// JPEG image.
  jpg,

  /// WebP image.
  webp,

  /// AVIF image.
  avif,

  /// JSON avatar metadata.
  json,
}

/// An unsuccessful response from the DiceBear HTTP API.
class DiceBearHttpException implements Exception {
  /// Creates an exception for a failed HTTP response.
  const DiceBearHttpException(this.uri, this.statusCode, this.body);

  /// The requested URI.
  final Uri uri;

  /// The HTTP response status.
  final int statusCode;

  /// The response body.
  final String body;

  @override
  String toString() => 'DiceBear request to $uri failed ($statusCode): $body';
}

/// A request to the DiceBear 11.x HTTP API.
class DiceBearRequest<T extends DiceBearStyleOptions> {
  /// Creates a request and resolves a random style once.
  ///
  /// Typed [styleOptions] must match [style]. Typed options cannot be used with
  /// [DiceBearStyle.random], because their style would be ambiguous.
  DiceBearRequest({
    required this.style,
    this.format = DiceBearFormat.svg,
    DiceBearCoreOptions? coreOptions,
    this.styleOptions,
  }) : coreOptions = coreOptions ?? DiceBearCoreOptions(),
       resolvedStyle = style == DiceBearStyle.random
           ? DiceBearStyleRandom.randomStyle()
           : style {
    final optionsStyle = styleOptions?.style;
    if (optionsStyle != null && optionsStyle != style) {
      throw ArgumentError.value(
        styleOptions,
        'styleOptions',
        'Options for ${optionsStyle.value} cannot be used with ${style.value}.',
      );
    }
  }

  /// The requested style, which may be random.
  final DiceBearStyle style;

  /// The concrete style selected when this request was created.
  final DiceBearStyle resolvedStyle;

  /// The requested output format.
  final DiceBearFormat format;

  /// The common avatar options.
  final DiceBearCoreOptions coreOptions;

  /// The style-specific options.
  final T? styleOptions;

  /// The merged, sorted HTTP query parameters.
  Map<String, String> get queryParameters {
    final core = coreOptions.toQueryParameters();
    final specific = styleOptions?.toQueryParameters() ?? <String, String>{};
    final duplicates = core.keys.toSet().intersection(specific.keys.toSet());
    if (duplicates.isNotEmpty) {
      throw ArgumentError('Options specified twice: ${duplicates.join(', ')}.');
    }
    return Map.unmodifiable(
      SplayTreeMap<String, String>()
        ..addAll(core)
        ..addAll(specific),
    );
  }

  /// The HTTP URI for this request.
  Uri get uri {
    final query = queryParameters;
    final listKeys = <String>{
      'flip',
      'scale',
      'borderRadius',
      'rotate',
      'translateX',
      'translateY',
      'backgroundColor',
      'backgroundColorFill',
      'backgroundColorFillStops',
      'backgroundColorAngle',
      'tags',
      'animationSpeed',
      'animationDelay',
      ...?styleOptions?.values.entries
          .where(
            (entry) =>
                entry.value is List<String> ||
                entry.value is DiceBearRange ||
                entry.value is DiceBearVariants,
          )
          .map((entry) => entry.key),
    };
    final encodedQuery = query.entries
        .map((entry) {
          var value = Uri.encodeQueryComponent(entry.value);
          if (listKeys.contains(entry.key)) {
            // The public API splits literal commas before decoding query values.
            value = value.replaceAll('%2C', ',');
          }
          return '${Uri.encodeQueryComponent(entry.key)}=$value';
        })
        .join('&');
    final base =
        'https://api.dicebear.com/11.x/${resolvedStyle.value}/${format.name}';
    return Uri.parse(encodedQuery.isEmpty ? base : '$base?$encodedQuery');
  }

  /// Fetches the image bytes, using [client] if supplied.
  ///
  /// Throws [StateError] for JSON requests and [DiceBearHttpException] for
  /// non-successful HTTP responses.
  Future<Uint8List> fetchBytes({http.Client? client}) async {
    if (format == DiceBearFormat.json) {
      throw StateError('Cannot fetch image bytes for JSON. Use fetchJson().');
    }
    return (await _fetch(client)).bodyBytes;
  }

  /// Fetches the JSON avatar metadata, using [client] if supplied.
  Future<Map<String, dynamic>> fetchJson({http.Client? client}) async {
    if (format != DiceBearFormat.json) {
      throw StateError('fetchJson() requires the JSON format.');
    }
    final decoded = jsonDecode((await _fetch(client)).body);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(
        'Expected a JSON object, got ${decoded.runtimeType}.',
      );
    }
    return decoded;
  }

  Future<http.Response> _fetch(http.Client? client) async {
    final actualClient = client ?? http.Client();
    try {
      final requestUri = uri;
      final response = await actualClient.get(requestUri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw DiceBearHttpException(
          requestUri,
          response.statusCode,
          response.body,
        );
      }
      return response;
    } finally {
      if (client == null) actualClient.close();
    }
  }
}

/// Utilities for selecting a random concrete avatar style.
extension DiceBearStyleRandom on DiceBearStyle {
  static final _random = Random();

  /// Selects one concrete style.
  static DiceBearStyle randomStyle() {
    final styles = DiceBearStyle.values;
    return styles[1 + _random.nextInt(styles.length - 1)];
  }
}
