# dice_bear

A Flutter package for creating and rendering avatars with the [DiceBear 11.x HTTP API](https://www.dicebear.com/integrations/http-api/). Build a typed request, render it directly, or fetch image bytes and JSON.

[![pub.dev version](https://img.shields.io/pub/v/dice_bear?logo=dart&label=pub.dev)](https://pub.dev/packages/dice_bear)
[![pub points](https://img.shields.io/pub/points/dice_bear)](https://pub.dev/packages/dice_bear/score)
[![pub likes](https://img.shields.io/pub/likes/dice_bear)](https://pub.dev/packages/dice_bear)
[![GitHub stars](https://img.shields.io/github/stars/ZaifSenpai/dice_bear?logo=github)](https://github.com/ZaifSenpai/dice_bear)
[![License](https://img.shields.io/github/license/ZaifSenpai/dice_bear)](LICENSE)
[![Dart SDK](https://img.shields.io/badge/Dart-3.9%2B-0175C2?logo=dart&logoColor=white)](#requirements)
[![Flutter SDK](https://img.shields.io/badge/Flutter-3.35%2B-02569B?logo=flutter&logoColor=white)](#requirements)

## Features

- Typed request and core options.
- 69 concrete DiceBear styles, with generated typed options for each style.
- SVG, PNG, JPEG, WebP, AVIF, and JSON endpoints.
- Validated ranges, colors, variants, and style-specific options.
- Fetch helpers with injectable HTTP clients and explicit HTTP errors.

## Requirements

The package requires Dart 3.9 and Flutter 3.35 or later. The Material UI quick-start example below uses the standalone `material_ui` package, which requires Flutter 3.47 and Dart 3.13 or later; `material_ui` is not a dependency of `dice_bear`.

## Installation

Add the package to your Flutter project:

```sh
flutter pub add dice_bear
```

To use the Material UI widgets in the quick-start example, add the UI package too:

```sh
flutter pub add material_ui
```

Android apps must allow network access. Ensure `android/app/src/main/AndroidManifest.xml` contains:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## Quick start

Create a request and render it with `toImage()`:

```dart
import 'package:dice_bear/dice_bear.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: AvatarPage()));

class AvatarPage extends StatelessWidget {
  const AvatarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final avatar = DiceBearRequest<DiceBearStyleOptions>(
      style: DiceBearStyle.adventurer,
      coreOptions: DiceBearCoreOptions(seed: 'Ada'),
    );

    return Scaffold(
      body: Center(
        child: avatar.toImage(
          width: 128,
          height: 128,
          semanticsLabel: "Ada's avatar",
        ),
      ),
    );
  }
}
```

`toImage()` makes a network image widget; it does not fetch bytes through `fetchBytes()`. Use `request.uri` when you need the URL without rendering an image.

## Configure a request

`DiceBearRequest<T>` accepts a required `style`, an optional `format` (SVG by default), optional `coreOptions`, and optional matching `styleOptions`. The style options type `T` should be the generated class for the requested style.

```dart
final request = DiceBearRequest<DiceBearPixelArtOptions>(
  style: DiceBearStyle.pixelArt,
  format: DiceBearFormat.svg,
  coreOptions: DiceBearCoreOptions(
    seed: 'Ada',
    size: 128,
    scale: const DiceBearRange.value(1),
    backgroundColor: ['b6e3f4', 'c0aede'],
    backgroundColorFill: [DiceBearFill.linear],
  ),
  styleOptions: DiceBearPixelArtOptions(
    hairVariant: DiceBearVariants(['long01', 'short01']),
    hairColor: ['724133'],
    accessoriesProbability: 50,
  ),
);
```

### Core options

Every option is optional. `null` values are omitted from the request. Values and bounds are validated when query parameters or the request URI are generated.

| `DiceBearCoreOptions` parameter | Type | Meaning |
| --- | --- | --- |
| `seed` | `String?` | Input used to generate a repeatable avatar. |
| `size` | `int?` | Requested output size in pixels. |
| `flip` | `List<DiceBearFlip>?` | Allowed flip directions: `none`, `horizontal`, `vertical`, or `both`. |
| `scale` | `DiceBearRange?` | Avatar scale; `1` is the original size. |
| `borderRadius` | `DiceBearRange?` | Corner radius as a percentage. |
| `rotate` | `DiceBearRange?` | Rotation in degrees. |
| `translateX`, `translateY` | `DiceBearRange?` | Horizontal and vertical translation percentages. |
| `backgroundColor` | `List<String>?` | Hex color palette. Supports 3, 4, 6, or 8 hex digits, with an optional `#`. |
| `backgroundColorFill` | `List<DiceBearFill>?` | Fill type: `solid`, `linear`, or `radial`. |
| `backgroundColorFillStops` | `DiceBearRange?` | Number of gradient stops. |
| `backgroundColorAngle` | `DiceBearRange?` | Gradient angle in degrees. |
| `backgroundColorOrder` | `DiceBearColorOrder?` | Palette ordering: `random` or `fixed`. |
| `tags` | `List<String>?` | Tags used to filter style variants. |
| `animation` | `bool?` | Whether supported animations are enabled. |
| `animationSpeed` | `DiceBearRange?` | Animation speed multiplier. |
| `animationDelay` | `DiceBearRange?` | Animation start offset in seconds. |
| `animationRespectReducedMotion` | `bool?` | Whether animation respects reduced-motion preferences. |

Use `DiceBearRange.value(value)` for a fixed numeric value or `DiceBearRange.between(min, max)` for a seed-selected inclusive range. The schema validates each option's supported range.

`DiceBearVariants(values)` selects among variants. For weighted selection, use `DiceBearVariants.weighted({'long01': 4, 'short01': 1})`. Color palettes are lists of hex strings; style-specific fill, stop, angle, and order options are available where the style schema supports them.

`DiceBearCoreOptions.fromColor(color)` converts a Flutter `Color` to a DiceBear hex color list, preserving transparency.

### Styles and style-specific options

The package includes 69 concrete styles: `adventurer`, `adventurerNeutral`, `avataaars`, `avataaarsNeutral`, `bears`, `bigEars`, `bigEarsNeutral`, `bigSmile`, `blobs`, `bottts`, `botttsNeutral`, `cameo`, `cats`, `clay`, `constellation`, `critters`, `croodles`, `croodlesNeutral`, `cutouts`, `disco`, `dogs`, `dylan`, `funEmoji`, `gaze`, `gaze3d`, `glass`, `glyphs`, `icons`, `identicon`, `initialFace`, `initials`, `jonna`, `jonnaKids`, `landscape`, `lineFace`, `loops`, `lorelei`, `loreleiNeutral`, `marbles`, `micah`, `miniavs`, `moods`, `notionists`, `notionistsNeutral`, `openPeeps`, `patchwork`, `personas`, `pixelArt`, `pixelArtNeutral`, `pixelbot`, `planets`, `rings`, `shadows`, `shapeFace`, `shapeGrid`, `shapes`, `skyline`, `slice`, `sprouts`, `squircles`, `stack`, `stripes`, `thumbs`, `toonHead`, `triangles`, `voxelArt`, `voxelBot`, `waves`, and `weave`.

Each concrete style has a generated options class named `DiceBear<Style>Options`, such as `DiceBearAdventurerOptions` or `DiceBearPixelArtOptions`. Constructor parameters and their types are style-specific; see the generated [style options API reference](https://pub.dev/documentation/dice_bear/2.0.2/dice_bear/) or the [export list](lib/src/style_options.dart). Pass options for the same style as `style`; a mismatch throws `ArgumentError`.

`DiceBearStyle.random` resolves to one concrete style when the request is created. The selected style remains stable for that request. Do not pass a typed style options object with `DiceBearStyle.random`, because its style cannot be inferred before resolution.

For an option not represented in the generated schema, use `DiceBearRawStyleOptions`. It checks supported value shapes but does not verify option names or values against a style schema:

```dart
final request = DiceBearRequest<DiceBearRawStyleOptions>(
  style: DiceBearStyle.pixelArt,
  styleOptions: DiceBearRawStyleOptions({
    'hairVariant': DiceBearVariants(['short01']),
  }),
);
```

## Output formats

`DiceBearFormat` supports `svg`, `png`, `jpg`, `webp`, `avif`, and `json`. The public API caps raster responses at 256 × 256 pixels.

`request.toImage()` renders SVG with `flutter_svg` and raster formats with Flutter's `Image.network`. AVIF decoding depends on the platform image decoder; add a compatible AVIF decoder if your target does not support it. `toImage()` throws `StateError` for JSON because JSON is not an image format.

Only SVG output can contain animation. Playback depends on the SVG renderer and platform.

## Fetch image bytes or JSON

Fetch image bytes from an asynchronous function:

```dart
final bytes = await request.fetchBytes();
```

For JSON, create the request with `format: DiceBearFormat.json` and call `fetchJson()`:

```dart
final jsonRequest = DiceBearRequest<DiceBearStyleOptions>(
  style: DiceBearStyle.adventurer,
  format: DiceBearFormat.json,
  coreOptions: DiceBearCoreOptions(seed: 'Ada'),
);
final avatarJson = await jsonRequest.fetchJson();
final svg = avatarJson['svg'] as String;
```

`fetchJson()` returns the decoded JSON object; use the `svg` entry when you need the SVG source. Render that SVG with `flutter_svg` if desired.

Both fetch methods accept an optional `http.Client`. The request closes the client it creates internally, but does not close a client supplied by the caller. Non-successful responses throw `DiceBearHttpException`, which exposes the requested URI, status code, and response body. `fetchBytes()` rejects JSON requests, and `fetchJson()` rejects non-JSON requests.

## Demo app

The [`demo/`](demo/) directory contains a playground for trying styles, formats, and options. Run it with:

```sh
cd demo
flutter pub get
flutter run
```

The playground uses the public API and requires network access.

## Migrating from 1.x

Version 2.0 targets DiceBear 11.x and contains breaking changes:

| 1.x | 2.0 |
| --- | --- |
| `scale: 100` | `scale: const DiceBearRange.value(1)` |
| `radius: 10` | `borderRadius: const DiceBearRange.value(10)` |
| `flip: true` | `flip: [DiceBearFlip.horizontal]` |
| `backgroundType: [DiceBearBackgroundType.gradientLinear]` | `backgroundColorFill: [DiceBearFill.linear]` |
| `hair: ['long01']` | `hairVariant: DiceBearVariants(['long01'])` |
| `backgroundRotation` | `backgroundColorAngle` |

Use the generated 11.x style options classes because option names and allowed values changed. Unsupported v9 parameters such as `clip` and `randomizeIds` were removed. `DiceBearBuilder` remains available as a deprecated compatibility wrapper; its scale, radius, and flip values are translated to 11.x equivalents.

## Privacy and licenses

Seeds and options are sent to DiceBear's public service when the request is fetched or rendered. Avoid including sensitive information in a seed. DiceBear styles may have separate licenses or attribution requirements; check the [DiceBear style licenses](https://www.dicebear.com/licenses/).

This package is distributed under the MIT license.

## Maintaining generated style models

`tool/dicebear_11_options.json` is the captured `/11.x/<style>/options.json` catalog. After updating the snapshot from DiceBear's public metadata endpoints, regenerate and format the models:

```sh
dart run tool/generate_styles.dart
dart format lib/src/styles.dart lib/src/style_schemas.dart lib/src/style_options.dart lib/src/style_options
flutter test
```

Live API checks are opt-in:

```sh
flutter test --dart-define=DICEBEAR_LIVE_TESTS=true test/dice_bear_test.dart
```
