## 2.0.2
* Added project, package, license, and SDK badges to the README.
* Updated playground instructions and API reference links.

## 2.0.1
* Renamed `example` project to `demo` and added it to `.pubignore`
* Created new simple `example` project
* Updated deprecated dependency imports

## 2.0.0

### Breaking changes

* Migrated requests and options from the DiceBear 9.x API to the 11.x HTTP API.
* Updated style-specific option names and allowed values to the 11.x schemas, and removed unsupported v9 options.
* Replaced legacy core option types and units with typed ranges, flip directions, and background fills. Core and style option constructors are no longer `const`.
* Raised the minimum supported versions to Dart 3.9 and Flutter 3.35.
* Deprecated `DiceBearBuilder` and `Avatar`; use `DiceBearRequest` for new code. The compatibility builder translates its legacy scale, radius, and flip values.

### Added and changed

* Expanded the style catalog to 69 concrete styles, with generated typed options and schema-based validation.
* Added weighted variants, numeric ranges, updated background controls, tags, and animation options.
* Resolve random styles once per request and reject typed options for a different style.
* Added `DiceBearHttpException` for unsuccessful HTTP responses and reject duplicate core and style parameters.
* Updated the playground to show raw responses automatically, reuse response bytes for previews, and support AVIF and SVG previews from JSON. Added request validation, error handling, and widget tests.
* Updated the README with a quick start, configuration reference, and 1.x migration guidance.
* Changed the package license from MIT NON-AI to standard MIT.

## 2.0.0-beta.4
* Replaced the MIT NON-AI license with the standard MIT license.
* Updated Flutter imports to avoid deprecated Material library imports.

## 2.0.0-beta.3
* Updated the README and playground for the DiceBear 11.x API.
* Displayed raw responses automatically using the same response as the preview.
* Added AVIF previews and previews of SVG embedded in JSON responses in the playground.
* Added playground tests for response handling and validation.

## 2.0.0-beta.2
* Merged changes from the main branch.

## 2.0.0-beta.1
* Contains breaking changes
* Migrated to the DiceBear 11.x HTTP API and its 69-style schema snapshot.
* Replaced v9 options with typed 11.x options, including ranges, weighted
  variants, backgrounds, tags, and animations.
* Resolved random styles once per request and rejected mismatched style options.
* Separated request, option, style, and legacy APIs; added schema-based tests.
* Preserved `DiceBearBuilder` as a deprecated compatibility wrapper. Its scale,
  radius, and flip values are translated to 11.x.
* Removed unsupported v9 options and raised the minimum to Dart 3.9 and Flutter
  3.35. See the migration guide in the README.

## 1.0.4
* Fixed missing options in `DiceBearToonHeadOptions`

## 1.0.3
* Fixed `backgroundRotation` validation

## 1.0.2
* Reduces the generated random seed length from 200 to 16 characters

## 1.0.1
* Updated README.md

## 1.0.0
* Updated to use latest dice bear API 9.x
* Contains breaking changes

## 0.1.7
* Updated dependencies
* Added linux files for flutter example
* Code refactor

## 0.1.6
* Updated http version to 1.0.0

## 0.1.5
* Added new sprites:
  * `DiceBearSprite.avataaarsNeutral`
  * `DiceBearSprite.botttsNeutral`
  * `DiceBearSprite.funEmoji`
  * `DiceBearSprite.icons`
  * `DiceBearSprite.lorelei`
  * `DiceBearSprite.loreleiNeutral`
* Added input field in example app to set seed manually
* Fixed grammatical issues in README.md

## 0.1.4

* Fixed backgroundColor not working

## 0.1.3

* Updated README.md

## 0.1.2

* Updated README.md

## 0.1.1

* Updated README.md and added DiceBearSprite enum examples

## 0.1.0

* Updated README.md

## 0.0.4

* Updated README.md
* Added DiceBearBuilder.withRandomSeed()
* Updated example project

## 0.0.3

* Using DiceBear API v5.x to fix an issue with
  some [SVG renderings](https://github.com/ZaifSenpai/dice_bear/issues/1)

## 0.0.2-beta

* Updated structure of package to use Builder
* Updated example project to use the package and show a random avatar

## 0.0.1-beta

* Versioned to beta and published on pub.dev

## 0.0.1

* TODO: Describe initial release.
