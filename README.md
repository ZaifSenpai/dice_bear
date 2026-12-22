# dice_bear

A Flutter wrapper for the [DiceBear 11.x HTTP API](https://www.dicebear.com/integrations/http-api/). Create avatar URLs, fetch images or JSON, and display SVG or raster images.

The package supports the 69 styles in its DiceBear 11.x schema snapshot, captured on December 21, 2026. It requires Dart 3.9 and Flutter 3.35 or later.

## Installation

```yaml
dependencies:
  dice_bear: ^2.0.0-beta.3
```

Run `flutter pub get`.

Android applications must declare internet access in `android/app/src/main/AndroidManifest.xml`:  

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

## Usage

Replace a Flutter app's `lib/main.dart` with this example:

```dart
import 'package:dice_bear/dice_bear.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: AvatarExample()));

class AvatarExample extends StatelessWidget {
  const AvatarExample({super.key});

  @override
  Widget build(BuildContext context) {
    final request = DiceBearRequest<DiceBearPixelArtOptions>(
      style: DiceBearStyle.pixelArt,
      coreOptions: DiceBearCoreOptions(
        seed: 'Ada',
        size: 128,
        scale: const DiceBearRange.value(1),
        backgroundColor: ['b6e3f4', 'c0aede'],
        backgroundColorFill: [DiceBearFill.linear],
      ),
      styleOptions: DiceBearPixelArtOptions(
        hairVariant: DiceBearVariants(['long01', 'short01']),
        accessoriesProbability: 50,
        hairColor: ['724133'],
      ),
    );

    return Scaffold(
      body: Center(
        child: request.toImage(
          width: 128,
          height: 128,
          semanticsLabel: "Ada's avatar",
        ),
      ),
    );
  }
}
```

Use `request.uri` to obtain the URL, or call `await request.fetchBytes()` from an asynchronous function to fetch image bytes. Network and HTTP errors should be handled by the calling application.

For weighted variants, use `DiceBearVariants.weighted({'long01': 4, 'short01': 1})`. Use `DiceBearRange.between(min, max)` for seed-selected ranges. Numeric bounds, colors, and style-specific variant names are validated when generating query parameters.

Every concrete `DiceBearStyle` has a corresponding options class. Typed options must match the request style; passing options for another style throws an `ArgumentError`. `DiceBearStyle.random` is resolved once per request and cannot be combined with typed options.

To pass a newer or custom API option not in the snapshot, use `DiceBearRawStyleOptions`. Raw options validate supported value shapes but do not validate names or allowed values:

```dart
final request = DiceBearRequest<DiceBearRawStyleOptions>(
  style: DiceBearStyle.pixelArt,
  styleOptions: DiceBearRawStyleOptions({
    'hairVariant': DiceBearVariants(['short01']),
  }),
);
```

## Formats and animation

Select `DiceBearFormat.svg`, `png`, `jpg`, `webp`, `avif`, or `json`. Use `fetchBytes()` for image formats and `fetchJson()` for JSON. Raster responses are capped at 256 × 256 pixels by the public API.

Raster previews from `toImage()` depend on Flutter's platform image decoder; AVIF may require a separate decoder. The playground uses `flutter_avif` for AVIF previews.

Set `animation`, `animationSpeed`, `animationDelay`, and `animationRespectReducedMotion` in `DiceBearCoreOptions`. Animated styles also expose their individual animation controls. Only SVG output can animate; actual playback depends on the SVG renderer and platform.

The public API does not support `idRandomization`, `fontFamily`, `fontWeight`, or `title`. See the [HTTP API documentation](https://www.dicebear.com/integrations/http-api/) for details, rate limits, and self-hosting.

Run the [playground](example/) to explore styles and inspect generated requests.

## Migrating from 1.x

Version ^2.0.0 targets DiceBear 11.x and includes breaking changes:

| 1.x | 2.0 |
| --- | --- |
| `scale: 100` | `scale: const DiceBearRange.value(1)` |
| `radius: 10` | `borderRadius: const DiceBearRange.value(10)` |
| `flip: true` | `flip: [DiceBearFlip.horizontal]` |
| `backgroundType: [DiceBearBackgroundType.gradientLinear]` | `backgroundColorFill: [DiceBearFill.linear]` |
| `hair: ['long01']` | `hairVariant: DiceBearVariants(['long01'])` |
| `backgroundRotation` | `backgroundColorAngle` |

Style option names and allowed variants also changed; use each style’s 11.x options class. Core and style option constructors are no longer `const` because they copy mutable inputs. Unsupported v9 parameters such as `clip` and `randomizeIds` were removed. The deprecated `DiceBearBuilder` converts its legacy scale, radius, and flip arguments to 11.x equivalents.

## Privacy and licenses

Requests, including seeds and options, are sent to DiceBear’s public service. Avoid putting sensitive data in a seed. DiceBear styles have different licenses and may require attribution; review the [style licenses](https://www.dicebear.com/licenses/) before use.

## Maintaining style models

`tool/dicebear_11_options.json` is the captured `/11.x/<style>/options.json` catalog. After updating the snapshot from DiceBear’s public metadata endpoints, regenerate and format the models:

```sh
dart run tool/generate_styles.dart
dart format lib/src/styles.dart lib/src/style_schemas.dart lib/src/style_options.dart lib/src/style_options
flutter test
```

Live API checks are opt-in:

```sh
flutter test --dart-define=DICEBEAR_LIVE_TESTS=true test/dice_bear_test.dart
```
