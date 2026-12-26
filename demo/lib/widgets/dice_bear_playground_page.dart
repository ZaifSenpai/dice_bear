import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dice_bear/dice_bear.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;

import 'code_box.dart';
import 'control_card.dart';
import 'slider_input.dart';

class DiceBearPlaygroundPage extends StatefulWidget {
  const DiceBearPlaygroundPage({super.key});

  @override
  State<DiceBearPlaygroundPage> createState() => _DiceBearPlaygroundPageState();
}

@Preview(name: 'DiceBear playground', size: Size(1200, 800))
Widget diceBearPlaygroundPreview() =>
    const MaterialApp(home: DiceBearPlaygroundPage());

class _DiceBearPlaygroundPageState extends State<DiceBearPlaygroundPage> {
  final TextEditingController _seedController = TextEditingController(
    text: 'flutter_user',
  );
  final TextEditingController _backgroundPrimaryController =
      TextEditingController(text: '3ecaf5');
  final TextEditingController _backgroundSecondaryController =
      TextEditingController(text: 'f9f1d1');
  final TextEditingController _initialsTextColorController =
      TextEditingController(text: '2a2a2a');
  final TextEditingController _pixelClothingColorController =
      TextEditingController(text: 'fbf5e6');

  final List<DiceBearStyle> _styles = DiceBearStyle.values.toList(
    growable: false,
  );

  final Random _random = Random();

  DiceBearStyle _style = DiceBearStyle.adventurer;
  DiceBearFormat _format = DiceBearFormat.svg;
  DiceBearFill _backgroundType = DiceBearFill.solid;
  DiceBearStyle _randomStyle = DiceBearStyleRandom.randomStyle();

  bool _flip = false;
  bool _useSecondaryBackgroundColor = false;

  int _rotate = 0;
  int _scale = 100;
  int _radius = 8;
  int _size = 256;
  int _translateX = 0;
  int _translateY = 0;

  String _adventurerEyes = 'variant01';
  String _adventurerMouth = 'variant10';
  bool _adventurerGlasses = true;
  int _adventurerGlassesProbability = 60;

  bool _pixelAccessory = true;
  bool _pixelBeard = false;
  bool _pixelHat = false;
  int _pixelAccessoryProbability = 80;

  String _initialsLetters = 'double';

  bool _loadingRawResponse = false;
  String? _rawResponse;
  String? _rawResponseError;
  Uri? _rawResponseUri;
  Uint8List? _imageBytes;
  String? _previewError;
  Timer? _requestTimer;
  http.Client? _activeClient;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _scheduleResponse(immediate: true);
  }

  @override
  void dispose() {
    _requestGeneration++;
    _requestTimer?.cancel();
    _activeClient?.close();
    _seedController.dispose();
    _backgroundPrimaryController.dispose();
    _backgroundSecondaryController.dispose();
    _initialsTextColorController.dispose();
    _pixelClothingColorController.dispose();
    super.dispose();
  }

  DiceBearRequest<DiceBearStyleOptions> _buildRequest() {
    final styleOptions = _buildStyleOptions();
    final backgroundColors = <String>[
      _cleanColor(_backgroundPrimaryController.text),
    ];

    if (_useSecondaryBackgroundColor) {
      backgroundColors.add(_cleanColor(_backgroundSecondaryController.text));
    }

    return DiceBearRequest<DiceBearStyleOptions>(
      style: _style == DiceBearStyle.random ? _randomStyle : _style,
      format: _format,
      coreOptions: DiceBearCoreOptions(
        seed: _seedController.text.trim(),
        flip: [_flip ? DiceBearFlip.horizontal : DiceBearFlip.none],
        rotate: DiceBearRange.value(_rotate),
        scale: DiceBearRange.value(_scale / 100),
        borderRadius: DiceBearRange.value(_radius),
        size: _size,
        backgroundColor: backgroundColors,
        backgroundColorFill: [_backgroundType],
        translateX: DiceBearRange.value(_translateX),
        translateY: DiceBearRange.value(_translateY),
      ),
      styleOptions: styleOptions,
    );
  }

  DiceBearStyleOptions? _buildStyleOptions() {
    switch (_style) {
      case DiceBearStyle.adventurer:
        return DiceBearAdventurerOptions(
          eyesVariant: DiceBearVariants([_adventurerEyes]),
          mouthVariant: DiceBearVariants([_adventurerMouth]),
          glassesVariant: DiceBearVariants(['variant02']),
          glassesProbability: _adventurerGlasses
              ? _adventurerGlassesProbability
              : 0,
        );
      case DiceBearStyle.pixelArt:
        return DiceBearPixelArtOptions(
          accessoriesVariant: DiceBearVariants(['variant01']),
          accessoriesProbability: _pixelAccessory
              ? _pixelAccessoryProbability
              : 0,
          beardVariant: DiceBearVariants(['variant03']),
          beardProbability: _pixelBeard ? 100 : 0,
          hatVariant: DiceBearVariants(['variant04']),
          hatProbability: _pixelHat ? 100 : 0,
          eyesVariant: DiceBearVariants(['variant10']),
          mouthVariant: DiceBearVariants(['happy03']),
          clothingColor: <String>[
            _cleanColor(_pixelClothingColorController.text),
          ],
        );
      case DiceBearStyle.initials:
        return DiceBearInitialsOptions(
          lettersVariant: DiceBearVariants([_initialsLetters]),
          textColor: <String>[_cleanColor(_initialsTextColorController.text)],
        );
      default:
        return null;
    }
  }

  void _updateRequest(VoidCallback update) {
    setState(update);
    _scheduleResponse();
  }

  void _scheduleResponse({bool immediate = false}) {
    _requestTimer?.cancel();
    _activeClient?.close();
    _activeClient = null;
    final generation = ++_requestGeneration;
    final request = _buildRequest();
    Uri? uri;
    try {
      uri = request.uri;
    } on ArgumentError {
      // The validation error is displayed alongside the current request.
    }

    setState(() {
      _loadingRawResponse = uri != null;
      _rawResponse = null;
      _rawResponseError = null;
      _rawResponseUri = uri;
      _imageBytes = null;
      _previewError = null;
    });

    if (uri != null) {
      _requestTimer = Timer(
        immediate ? Duration.zero : const Duration(milliseconds: 350),
        () => _fetchRawResponse(request, uri!, generation),
      );
    }
  }

  Future<void> _fetchRawResponse(
    DiceBearRequest<DiceBearStyleOptions> request,
    Uri uri,
    int generation,
  ) async {
    final client = http.Client();
    _activeClient = client;
    try {
      final response = await client.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw DiceBearHttpException(uri, response.statusCode, response.body);
      }

      final bytes = response.bodyBytes;
      final text =
          request.format == DiceBearFormat.svg ||
              request.format == DiceBearFormat.json
          ? utf8.decode(bytes)
          : base64Encode(bytes);
      Uint8List? imageBytes = bytes;
      String? previewError;
      if (request.format == DiceBearFormat.json) {
        try {
          final json = jsonDecode(text);
          final svg = json is Map ? json['svg'] : null;
          if (svg is! String || svg.isEmpty) {
            throw const FormatException('JSON response does not contain SVG.');
          }
          imageBytes = Uint8List.fromList(utf8.encode(svg));
        } on FormatException catch (error) {
          imageBytes = null;
          previewError = 'Unable to render avatar: ${error.message}';
        }
      }
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _rawResponse = text;
        _imageBytes = imageBytes;
        _previewError = previewError;
        _loadingRawResponse = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _rawResponseError = error.toString();
        _loadingRawResponse = false;
      });
    } finally {
      client.close();
      if (identical(_activeClient, client)) _activeClient = null;
    }
  }

  void _randomizeSeed() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final generated = List.generate(
      12,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();

    _updateRequest(() {
      _seedController.text = generated;
    });
  }

  String _cleanColor(String value) {
    final cleaned = value.trim().replaceAll('#', '').toLowerCase();
    return cleaned;
  }

  String _buildRequestSummary(DiceBearRequest<DiceBearStyleOptions> request) {
    final buffer = StringBuffer()
      ..writeln('style: ${request.style.name}')
      ..writeln('format: ${request.format.name}')
      ..writeln('uri: ${request.uri}')
      ..writeln('')
      ..writeln('queryParameters:');

    request.queryParameters.forEach((key, value) {
      buffer.writeln('  $key: $value');
    });

    return buffer.toString();
  }

  Widget _buildPreview(String? validationError) {
    if (validationError != null) {
      return Text(
        validationError,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    if (_loadingRawResponse) return const CircularProgressIndicator();
    if (_rawResponseError != null) {
      return const Text('Unable to load avatar.', textAlign: TextAlign.center);
    }
    if (_previewError != null) {
      return Text(_previewError!, textAlign: TextAlign.center);
    }
    final bytes = _imageBytes;
    if (bytes == null) return const SizedBox.shrink();
    if (_format == DiceBearFormat.svg || _format == DiceBearFormat.json) {
      return SvgPicture.memory(
        bytes,
        width: 240,
        height: 240,
        semanticsLabel: 'Generated avatar',
        placeholderBuilder: (_) => const CircularProgressIndicator(),
        errorBuilder: (_, error, _) => Text('Unable to render avatar: $error'),
      );
    }
    if (_format == DiceBearFormat.avif) {
      return AvifImage.memory(
        bytes,
        width: 240,
        height: 240,
        fit: BoxFit.contain,
        semanticLabel: 'Generated avatar',
        errorBuilder: (_, error, _) => Text('Unable to render avatar: $error'),
      );
    }
    return Image.memory(
      bytes,
      width: 240,
      height: 240,
      fit: BoxFit.contain,
      semanticLabel: 'Generated avatar',
      errorBuilder: (_, error, _) => Text('Unable to render avatar: $error'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = _buildRequest();
    String? validationError;
    String? requestSummary;
    try {
      requestSummary = _buildRequestSummary(request);
    } on ArgumentError catch (error) {
      validationError = error.toString();
    }

    final controlPanel = ControlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Avatar Playground',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _seedController,
                  decoration: const InputDecoration(
                    labelText: 'Seed',
                    hintText: 'Enter deterministic seed',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _updateRequest(() {}),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _randomizeSeed,
                child: const Text('Random Seed'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DiceBearStyle>(
            key: ValueKey<DiceBearStyle>(_style),
            initialValue: _style,
            decoration: const InputDecoration(
              labelText: 'Style',
              border: OutlineInputBorder(),
            ),
            items: _styles
                .map(
                  (style) => DropdownMenuItem<DiceBearStyle>(
                    value: style,
                    child: Text(style.name),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              _updateRequest(() {
                _style = value;
                if (value == DiceBearStyle.random) {
                  _randomStyle = DiceBearStyleRandom.randomStyle();
                }
              });
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Format (radio)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: DiceBearFormat.values
                .map(
                  (format) => ChoiceChip(
                    label: Text(format.name),
                    selected: _format == format,
                    onSelected: (_) {
                      _updateRequest(() {
                        _format = format;
                      });
                    },
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 12),
          Text('Core options', style: Theme.of(context).textTheme.titleMedium),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Flip horizontally'),
            value: _flip,
            onChanged: (value) => _updateRequest(() => _flip = value ?? false),
          ),
          SliderInput(
            label: 'Rotate',
            value: _rotate.toDouble(),
            min: 0,
            max: 360,
            divisions: 36,
            onChanged: (value) => _updateRequest(() => _rotate = value.round()),
          ),
          SliderInput(
            label: 'Scale',
            value: _scale.toDouble(),
            min: 0,
            max: 200,
            divisions: 20,
            onChanged: (value) => _updateRequest(() => _scale = value.round()),
          ),
          SliderInput(
            label: 'Radius',
            value: _radius.toDouble(),
            min: 0,
            max: 50,
            divisions: 25,
            onChanged: (value) => _updateRequest(() => _radius = value.round()),
          ),
          SliderInput(
            label: 'Translate X',
            value: _translateX.toDouble(),
            min: -100,
            max: 100,
            divisions: 40,
            onChanged: (value) =>
                _updateRequest(() => _translateX = value.round()),
          ),
          SliderInput(
            label: 'Translate Y',
            value: _translateY.toDouble(),
            min: -100,
            max: 100,
            divisions: 40,
            onChanged: (value) =>
                _updateRequest(() => _translateY = value.round()),
          ),
          SliderInput(
            label: 'Size',
            value: _size.toDouble(),
            min: 64,
            max: 256,
            divisions: 12,
            onChanged: (value) => _updateRequest(() => _size = value.round()),
          ),
          const SizedBox(height: 12),
          Text('Background', style: Theme.of(context).textTheme.titleMedium),
          RadioGroup<DiceBearFill>(
            groupValue: _backgroundType,
            onChanged: (value) {
              _updateRequest(() {
                _backgroundType = value ?? _backgroundType;
              });
            },
            child: Column(
              children: const <Widget>[
                RadioListTile<DiceBearFill>(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Solid'),
                  value: DiceBearFill.solid,
                ),
                RadioListTile<DiceBearFill>(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Linear Gradient'),
                  value: DiceBearFill.linear,
                ),
                RadioListTile<DiceBearFill>(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Radial Gradient'),
                  value: DiceBearFill.radial,
                ),
              ],
            ),
          ),
          TextField(
            controller: _backgroundPrimaryController,
            decoration: const InputDecoration(
              labelText: 'Primary background color (hex)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _updateRequest(() {}),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use secondary background color'),
            value: _useSecondaryBackgroundColor,
            onChanged: (value) => _updateRequest(
              () => _useSecondaryBackgroundColor = value ?? false,
            ),
          ),
          if (_useSecondaryBackgroundColor)
            TextField(
              controller: _backgroundSecondaryController,
              decoration: const InputDecoration(
                labelText: 'Secondary background color (hex)',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _updateRequest(() {}),
            ),
          const SizedBox(height: 16),
          Text(
            'Style-specific controls',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          _buildStyleControls(),
        ],
      ),
    );

    final outputPanel = ControlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Preview & Output',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SizedBox(
              width: 260,
              height: 260,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _buildPreview(validationError),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (requestSummary != null) CodeBox(text: requestSummary),
          const SizedBox(height: 12),
          if (_loadingRawResponse) const LinearProgressIndicator(),
          if (_rawResponseUri != null &&
              (_rawResponse != null || _rawResponseError != null))
            SelectableText.rich(
              TextSpan(
                text: 'Response for: ',
                children: [
                  TextSpan(
                    text: _rawResponseUri.toString(),
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      color: Colors.pink.shade700,
                    ),
                  ),
                ],
              ),
            ),
          if (_rawResponseError != null)
            Text(
              _rawResponseError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_rawResponseError != null)
            TextButton(
              onPressed: () => _scheduleResponse(immediate: true),
              child: const Text('Retry'),
            ),
          if (_rawResponse != null) ...[
            Text(
              _format == DiceBearFormat.svg || _format == DiceBearFormat.json
                  ? 'Raw response'
                  : 'Raw response (base64)',
            ),
            CodeBox(text: _rawResponse!, maxHeight: 260),
          ],
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('dice_bear example playground')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 1100) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: controlPanel,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                    child: outputPanel,
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                controlPanel,
                const SizedBox(height: 16),
                outputPanel,
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStyleControls() {
    switch (_style) {
      case DiceBearStyle.adventurer:
        return Column(
          children: <Widget>[
            DropdownButtonFormField<String>(
              key: ValueKey<String>('adventurer-eyes-$_adventurerEyes'),
              initialValue: _adventurerEyes,
              decoration: const InputDecoration(
                labelText: 'Eyes variant',
                border: OutlineInputBorder(),
              ),
              items: List.generate(26, (index) {
                final value =
                    'variant${(index + 1).toString().padLeft(2, '0')}';
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }),
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                _updateRequest(() {
                  _adventurerEyes = value;
                });
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('adventurer-mouth-$_adventurerMouth'),
              initialValue: _adventurerMouth,
              decoration: const InputDecoration(
                labelText: 'Mouth variant',
                border: OutlineInputBorder(),
              ),
              items: List.generate(30, (index) {
                final value =
                    'variant${(index + 1).toString().padLeft(2, '0')}';
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }),
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                _updateRequest(() {
                  _adventurerMouth = value;
                });
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include glasses'),
              value: _adventurerGlasses,
              onChanged: (value) =>
                  _updateRequest(() => _adventurerGlasses = value ?? false),
            ),
            if (_adventurerGlasses)
              SliderInput(
                label: 'Glasses probability',
                value: _adventurerGlassesProbability.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (value) => _updateRequest(
                  () => _adventurerGlassesProbability = value.round(),
                ),
              ),
          ],
        );
      case DiceBearStyle.pixelArt:
        return Column(
          children: <Widget>[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add accessory'),
              value: _pixelAccessory,
              onChanged: (value) =>
                  _updateRequest(() => _pixelAccessory = value ?? false),
            ),
            if (_pixelAccessory)
              SliderInput(
                label: 'Accessory probability',
                value: _pixelAccessoryProbability.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (value) => _updateRequest(
                  () => _pixelAccessoryProbability = value.round(),
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add beard'),
              value: _pixelBeard,
              onChanged: (value) =>
                  _updateRequest(() => _pixelBeard = value ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add hat'),
              value: _pixelHat,
              onChanged: (value) =>
                  _updateRequest(() => _pixelHat = value ?? false),
            ),
            TextField(
              controller: _pixelClothingColorController,
              decoration: const InputDecoration(
                labelText: 'Clothing color (hex)',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _updateRequest(() {}),
            ),
          ],
        );
      case DiceBearStyle.initials:
        return Column(
          children: <Widget>[
            DropdownButtonFormField<String>(
              key: ValueKey<String>(_initialsLetters),
              initialValue: _initialsLetters,
              decoration: const InputDecoration(
                labelText: 'Initials',
                border: OutlineInputBorder(),
              ),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem<String>(
                  value: 'single',
                  child: Text('Single'),
                ),
                DropdownMenuItem<String>(
                  value: 'double',
                  child: Text('Double'),
                ),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                _updateRequest(() {
                  _initialsLetters = value;
                });
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _initialsTextColorController,
              decoration: const InputDecoration(
                labelText: 'Text color (hex)',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _updateRequest(() {}),
            ),
          ],
        );
      default:
        return const Text(
          'This style uses shared core options only. Switch to Adventurer, PixelArt, or Initials to see typed style options in action.',
        );
    }
  }
}
