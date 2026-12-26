import 'dart:convert';
import 'dart:io';

import 'package:dice_bear/dice_bear.dart';
import 'package:dice_bear/src/options.dart' show serializeDiceBearOptions;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('DiceBear 11.x contract', () {
    final schemas =
        jsonDecode(File('tool/dicebear_11_options.json').readAsStringSync())
            as Map<String, dynamic>;

    test('routes every catalog style to its 11.x endpoint', () {
      final styles = DiceBearStyle.values
          .where((style) => style != DiceBearStyle.random)
          .toList();
      expect(styles.map((style) => style.value).toSet(), schemas.keys.toSet());
      for (final style in styles) {
        expect(
          DiceBearRequest<DiceBearRawStyleOptions>(style: style).uri.path,
          '/11.x/${style.value}/svg',
        );
      }
    });

    test('serializes a valid value for every published option', () {
      for (final style in DiceBearStyle.values.skip(1)) {
        final schema = schemas[style.value] as Map<String, dynamic>;
        for (final entry in schema.entries) {
          final descriptor = entry.value as Map<String, dynamic>;
          final value = _exampleValue(entry.key, descriptor);
          final result = serializeDiceBearOptions(style, {entry.key: value});
          expect(
            result,
            contains(entry.key),
            reason: '${style.value}:${entry.key}',
          );
        }
      }
    });

    test('serializes core, ranges, gradients, tags and animation', () {
      final options = DiceBearCoreOptions(
        seed: 'Ada & Bob',
        size: 4096,
        flip: [DiceBearFlip.horizontal, DiceBearFlip.vertical],
        scale: const DiceBearRange.between(0.5, 1.5),
        borderRadius: const DiceBearRange.value(50),
        rotate: const DiceBearRange.value(-360),
        translateX: const DiceBearRange.value(-1000),
        backgroundColor: ['#abc', '11223380'],
        backgroundColorFill: [DiceBearFill.linear],
        backgroundColorFillStops: const DiceBearRange.value(2),
        backgroundColorAngle: const DiceBearRange.between(-45, 45),
        backgroundColorOrder: DiceBearColorOrder.fixed,
        tags: ['hairLength:long', '!facialHair'],
        animation: true,
        animationSpeed: const DiceBearRange.value(0.5),
        animationDelay: const DiceBearRange.between(0, 3),
        animationRespectReducedMotion: false,
      );
      final request = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.pixelArt,
        coreOptions: options,
      );
      expect(request.uri.queryParameters, {
        'seed': 'Ada & Bob',
        'size': '4096',
        'flip': 'horizontal,vertical',
        'scale': '0.5,1.5',
        'borderRadius': '50',
        'rotate': '-360',
        'translateX': '-1000',
        'backgroundColor': '#abc,11223380',
        'backgroundColorFill': 'linear',
        'backgroundColorFillStops': '2',
        'backgroundColorAngle': '-45,45',
        'backgroundColorOrder': 'fixed',
        'tags': 'hairLength:long,!facialHair',
        'animation': 'true',
        'animationSpeed': '0.5',
        'animationDelay': '0,3',
        'animationRespectReducedMotion': 'false',
      });
    });

    test('serializes weighted variants and style-specific color options', () {
      final options = DiceBearPixelArtOptions(
        hairVariant: DiceBearVariants.weighted({'long01': 4, 'short01': 1}),
        accessoriesVariant: DiceBearVariants(['variant01', 'variant04']),
        accessoriesProbability: 50,
        hairColor: ['ff5733'],
        hairColorFill: ['linear'],
        hairColorFillStops: const DiceBearRange.between(2, 4),
        hairColorOrder: 'fixed',
      );
      expect(options.toQueryParameters(), {
        'hairVariant': 'long01:4,short01:1',
        'accessoriesVariant': 'variant01,variant04',
        'accessoriesProbability': '50',
        'hairColor': 'ff5733',
        'hairColorFill': 'linear',
        'hairColorFillStops': '2,4',
        'hairColorOrder': 'fixed',
      });
    });

    test('keeps list separators literal while encoding scalar seeds', () {
      final request = DiceBearRequest<DiceBearPixelArtOptions>(
        style: DiceBearStyle.pixelArt,
        coreOptions: DiceBearCoreOptions(
          seed: 'Ada,Bob & Eve',
          scale: const DiceBearRange.between(0.5, 1.5),
          backgroundColor: ['abc', 'def'],
        ),
        styleOptions: DiceBearPixelArtOptions(
          hairVariant: DiceBearVariants.weighted({'long01': 4, 'short01': 1}),
        ),
      );
      final url = request.uri.toString();
      expect(url, contains('seed=Ada%2CBob+%26+Eve'));
      expect(url, contains('scale=0.5,1.5'));
      expect(url, contains('backgroundColor=abc,def'));
      expect(url, contains('hairVariant=long01%3A4,short01%3A1'));
      expect(request.uri.queryParameters['seed'], 'Ada,Bob & Eve');
    });

    test('validates ranges, variant values, colors and enum fields', () {
      expect(
        () => DiceBearCoreOptions(
          scale: const DiceBearRange.value(10.1),
        ).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearCoreOptions(size: 4097).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearCoreOptions(
          rotate: const DiceBearRange.between(2, 1),
        ).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearCoreOptions(
          backgroundColorFillStops: const DiceBearRange.value(2.5),
        ).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearPixelArtOptions(
          mouthVariant: DiceBearVariants(['variant03']),
        ).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearPixelArtOptions(
          hairColorFill: ['gradientLinear'],
        ).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearPixelArtOptions(hairColor: ['xyz']).toQueryParameters(),
        throwsArgumentError,
      );
      expect(
        () => DiceBearPixelArtOptions(
          hairVariant: DiceBearVariants.weighted({'short01': -1}),
        ).toQueryParameters(),
        throwsArgumentError,
      );
    });

    test('preserves transparency when converting Flutter colors', () {
      expect(DiceBearCoreOptions.fromColor(const Color(0x80aabbcc)), [
        'aabbcc80',
      ]);
      expect(DiceBearCoreOptions.fromColor(const Color(0xffaabbcc)), [
        'aabbcc',
      ]);
    });

    test('copies mutable option inputs', () {
      final colors = ['abcdef'];
      final variants = ['long01'];
      final options = DiceBearPixelArtOptions(
        hairColor: colors,
        hairVariant: DiceBearVariants(variants),
      );
      colors[0] = '000000';
      variants[0] = 'short01';
      expect(options.toQueryParameters()['hairColor'], 'abcdef');
      expect(options.toQueryParameters()['hairVariant'], 'long01');
      expect(() => options.hairColor!.add('000000'), throwsUnsupportedError);
    });
  });

  group('Requests', () {
    test('renders images and rejects JSON widgets', () {
      final svg = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
      );
      final png = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
        format: DiceBearFormat.png,
      );
      final json = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
        format: DiceBearFormat.json,
      );
      expect(svg.toImage(semanticsLabel: 'Avatar'), isA<SvgPicture>());
      expect(png.toImage(semanticsLabel: 'Avatar'), isA<Image>());
      expect(json.toImage, throwsStateError);
    });

    test('resolves random style once per request', () {
      final request = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.random,
      );
      final path = request.uri.path;
      for (var i = 0; i < 50; i++) {
        expect(request.uri.path, path);
      }
      expect(path, isNot(contains('/random/')));
    });

    test('rejects mismatched style options', () {
      expect(
        () => DiceBearRequest<DiceBearPixelArtOptions>(
          style: DiceBearStyle.adventurer,
          styleOptions: DiceBearPixelArtOptions(),
        ),
        throwsArgumentError,
      );
      expect(
        () => DiceBearRequest<DiceBearPixelArtOptions>(
          style: DiceBearStyle.random,
          styleOptions: DiceBearPixelArtOptions(),
        ),
        throwsArgumentError,
      );
    });

    test('rejects duplicate core and raw parameters', () {
      final request = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
        coreOptions: DiceBearCoreOptions(seed: 'first'),
        styleOptions: DiceBearRawStyleOptions({'seed': 'second'}),
      );
      expect(() => request.uri, throwsArgumentError);
    });

    test('rejects unsupported raw values', () {
      final options = DiceBearRawStyleOptions({
        'unsupported': {'nested': 'value'},
      });
      expect(() => options.toQueryParameters(), throwsArgumentError);
    });

    test('fetches image bytes using the supplied client', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/11.x/bears/png');
        return http.Response.bytes([1, 2, 3], 200);
      });
      addTearDown(client.close);
      final request = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
        format: DiceBearFormat.png,
      );
      expect(await request.fetchBytes(client: client), [1, 2, 3]);
    });

    test('fetches JSON and surfaces HTTP and decoding errors', () async {
      final request = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.critters,
        format: DiceBearFormat.json,
      );
      final success = MockClient(
        (_) async => http.Response('{"seed":"Ada"}', 200),
      );
      final failure = MockClient(
        (_) async => http.Response('rate limited', 429),
      );
      final invalid = MockClient((_) async => http.Response('[]', 200));
      addTearDown(success.close);
      addTearDown(failure.close);
      addTearDown(invalid.close);
      expect(await request.fetchJson(client: success), {'seed': 'Ada'});
      await expectLater(
        request.fetchJson(client: failure),
        throwsA(
          isA<DiceBearHttpException>().having(
            (e) => e.statusCode,
            'status',
            429,
          ),
        ),
      );
      await expectLater(
        request.fetchJson(client: invalid),
        throwsFormatException,
      );
      await expectLater(request.fetchBytes(client: success), throwsStateError);
    });

    test('maps legacy builder units to the new contract', () {
      // ignore: deprecated_member_use
      final avatar = DiceBearBuilder(
        sprite: DiceBearStyle.toonHead,
        seed: 'legacy',
        scale: 110,
        flip: true,
        radius: 10,
      ).build();
      expect(avatar.svgUri.path, '/11.x/toon-head/svg');
      expect(avatar.svgUri.queryParameters['scale'], '1.1');
      expect(avatar.svgUri.queryParameters['flip'], 'horizontal');
      expect(avatar.svgUri.queryParameters['borderRadius'], '10');
    });
  });

  test(
    'live 11.x SVG, JSON and raster contracts',
    () async {
      final svg = DiceBearRequest<DiceBearPixelArtOptions>(
        style: DiceBearStyle.pixelArt,
        coreOptions: DiceBearCoreOptions(
          seed: 'contract-check',
          scale: const DiceBearRange.between(0.5, 1.5),
          backgroundColor: ['abc', 'def'],
        ),
        styleOptions: DiceBearPixelArtOptions(
          hairVariant: DiceBearVariants.weighted({'long01': 4, 'short01': 1}),
        ),
      );
      expect(utf8.decode(await svg.fetchBytes()), contains('<svg'));
      final json = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.critters,
        format: DiceBearFormat.json,
        coreOptions: DiceBearCoreOptions(seed: 'contract-check'),
      );
      expect(await json.fetchJson(), isNotEmpty);
      final png = DiceBearRequest<DiceBearRawStyleOptions>(
        style: DiceBearStyle.bears,
        format: DiceBearFormat.png,
        coreOptions: DiceBearCoreOptions(seed: 'contract-check', size: 128),
      );
      expect((await png.fetchBytes()).take(8).toList(), [
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
      ]);
    },
    skip: !const bool.fromEnvironment('DICEBEAR_LIVE_TESTS'),
  );
}

Object _exampleValue(String name, Map<String, dynamic> descriptor) {
  switch (descriptor['type']) {
    case 'string':
      return 'seed';
    case 'boolean':
      return true;
    case 'number':
      return descriptor['min'] as num? ?? 1;
    case 'range':
      return DiceBearRange.value(descriptor['min'] as num? ?? 0);
    case 'color':
      return ['abcdef'];
    case 'enum':
      final values = descriptor['values'] as List<dynamic>?;
      final value = values == null || values.isEmpty
          ? 'custom'
          : values.first as String;
      if (descriptor['weighted'] == true) return DiceBearVariants([value]);
      return descriptor['list'] == true ? <String>[value] : value;
    default:
      throw StateError('Unknown schema for $name: $descriptor');
  }
}
