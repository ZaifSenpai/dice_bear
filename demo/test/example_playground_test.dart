import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dice_bear/dice_bear.dart';
import 'package:example/widgets/dice_bear_playground_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"></svg>';

Future<void> _showPlayground(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    const RepaintBoundary(
      key: Key('playground'),
      child: MaterialApp(home: DiceBearPlaygroundPage()),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('selects the response URL with a mouse drag', (tester) async {
    await http.runWithClient(() async {
      await _showPlayground(tester);
      await tester.pumpAndSettle();
      final response = find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            (widget.textSpan?.toPlainText().startsWith('Response for:') ??
                false),
      );
      await tester.ensureVisible(response);
      await tester.pumpAndSettle();

      final editable = find.descendant(
        of: response,
        matching: find.byType(EditableText),
      );
      final renderEditable = tester
          .state<EditableTextState>(editable)
          .renderEditable;
      final start = renderEditable.localToGlobal(
        renderEditable
            .getLocalRectForCaret(const TextPosition(offset: 14))
            .center,
      );
      final end = renderEditable.localToGlobal(
        renderEditable
            .getLocalRectForCaret(const TextPosition(offset: 24))
            .center,
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('playground')),
      );
      Future<ByteData> pixels() async {
        final data = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          } finally {
            image.dispose();
          }
        });
        return data!;
      }

      await tester.tapAt(start, kind: ui.PointerDeviceKind.mouse);
      await tester.pump();
      final before = await pixels();
      final gesture = await tester.startGesture(
        start,
        kind: ui.PointerDeviceKind.mouse,
      );
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();

      final controller = tester.widget<EditableText>(editable).controller;
      expect(
        controller.selection.textInside(controller.text),
        startsWith('https://a'),
      );
      final after = await pixels();
      final width = boundary.size.width.toInt();
      var changed = false;
      for (var y = start.dy.toInt() - 3; y <= start.dy.toInt() + 3; y++) {
        for (var x = start.dx.toInt() + 3; x < end.dx.toInt() - 3; x++) {
          final offset = (y * width + x) * 4;
          if (before.getUint32(offset) != after.getUint32(offset)) {
            changed = true;
            break;
          }
        }
        if (changed) break;
      }
      expect(changed, isTrue, reason: 'Selection highlight must be visible');
    }, () => MockClient((_) async => http.Response(_svg, 200)));
  });

  testWidgets('automatically shares one response for preview and raw output', (
    tester,
  ) async {
    final requests = <Uri>[];
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pumpAndSettle();

        expect(requests, hasLength(1));
        expect(find.byType(SvgPicture), findsOneWidget);
        expect(find.textContaining(_svg), findsOneWidget);
        expect(find.text('Fetch raw output'), findsNothing);
        expect(find.textContaining('Response for:'), findsOneWidget);
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return http.Response.bytes(utf8.encode(_svg), 200);
      }),
    );
  });

  testWidgets('validates colors and debounces typed style requests', (
    tester,
  ) async {
    final requests = <Uri>[];
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pumpAndSettle();

        final color = find.widgetWithText(
          TextField,
          'Primary background color (hex)',
        );
        await tester.enterText(color, 'invalid');
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('backgroundColor'), findsOneWidget);
        expect(find.textContaining(_svg), findsNothing);
        expect(requests, hasLength(1));

        await tester.enterText(color, '3ecaf5');
        final style = find.byType(DropdownButtonFormField<DiceBearStyle>);
        tester.widget<DropdownButtonFormField<DiceBearStyle>>(style).onChanged!(
          DiceBearStyle.pixelArt,
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(requests, hasLength(2));
        expect(requests.last.path, endsWith('/pixel-art/svg'));
        expect(
          find.textContaining('accessoriesVariant: variant01'),
          findsOneWidget,
        );

        tester.widget<DropdownButtonFormField<DiceBearStyle>>(style).onChanged!(
          DiceBearStyle.initials,
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(requests.last.path, endsWith('/initials/svg'));
        expect(find.textContaining('lettersVariant: double'), findsOneWidget);
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return http.Response.bytes(utf8.encode(_svg), 200);
      }),
    );
  });

  testWidgets('ignores stale responses and displays exact JSON', (
    tester,
  ) async {
    final svgResponse = Completer<http.Response>();
    final jsonResponse = Completer<http.Response>();
    final requests = <Uri>[];
    final json = '${jsonEncode({'svg': _svg, 'message': 'latest'})}\n';
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        expect(requests.single.path, endsWith('/svg'));
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'json'))
            .onSelected!(true);
        await tester.pump(const Duration(milliseconds: 400));
        expect(requests.last.path, endsWith('/json'));
        expect(requests, hasLength(2));
        jsonResponse.complete(http.Response.bytes(utf8.encode(json), 200));
        await tester.pump();
        await tester.pump();
        expect(find.textContaining(json), findsOneWidget);
        expect(find.textContaining('/11.x/adventurer/json'), findsWidgets);
        final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
        expect(
          utf8.decode((picture.bytesLoader as SvgBytesLoader).bytes),
          _svg,
        );

        svgResponse.complete(http.Response.bytes(utf8.encode(_svg), 200));
        await tester.pumpAndSettle();
        expect(find.textContaining(json), findsOneWidget);
        expect(find.textContaining(_svg), findsNothing);
      },
      () => MockClient((request) {
        requests.add(request.url);
        return request.url.path.endsWith('/json')
            ? jsonResponse.future
            : svgResponse.future;
      }),
    );
  });

  for (final body in ['{"message":"missing svg"}', '{"svg":123}', '{']) {
    testWidgets('keeps raw JSON visible when preview is invalid: $body', (
      tester,
    ) async {
      await http.runWithClient(
        () async {
          await _showPlayground(tester);
          await tester.pumpAndSettle();
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'json'))
              .onSelected!(true);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.textContaining(body), findsOneWidget);
          expect(
            find.textContaining('Unable to render avatar:'),
            findsOneWidget,
          );
          expect(find.byType(SvgPicture), findsNothing);
        },
        () => MockClient(
          (request) async => request.url.path.endsWith('/json')
              ? http.Response(body, 200)
              : http.Response(_svg, 200),
        ),
      );
    });
  }

  testWidgets('shows errors and retries the current request', (tester) async {
    var count = 0;
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pumpAndSettle();
        expect(find.textContaining('rate limited'), findsOneWidget);
        expect(find.textContaining('Response for:'), findsOneWidget);

        await tester.ensureVisible(find.text('Retry'));
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(count, 2);
        expect(find.textContaining(_svg), findsOneWidget);
        expect(find.textContaining('rate limited'), findsNothing);
      },
      () => MockClient((_) async {
        count++;
        return count == 1
            ? http.Response('rate limited', 429)
            : http.Response.bytes(utf8.encode(_svg), 200);
      }),
    );
  });

  testWidgets('shows complete base64 for binary responses', (tester) async {
    const png =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8'
        '/x8AAwMCAO+/aX8AAAAASUVORK5CYII=';
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pumpAndSettle();
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'png'))
            .onSelected!(true);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(find.text('Raw response (base64)'), findsOneWidget);
        expect(find.textContaining(png), findsOneWidget);
        expect(find.byType(Image), findsWidgets);
      },
      () => MockClient(
        (request) async => request.url.path.endsWith('/png')
            ? http.Response.bytes(base64Decode(png), 200)
            : http.Response.bytes(utf8.encode(_svg), 200),
      ),
    );
  });

  testWidgets('uses AVIF response bytes for preview and raw output', (
    tester,
  ) async {
    final avifBytes = Uint8List(20);
    final requests = <Uri>[];
    await http.runWithClient(
      () async {
        await _showPlayground(tester);
        await tester.pumpAndSettle();
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'avif'))
            .onSelected!(true);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(requests, hasLength(2));
        expect(requests.last.path, endsWith('/avif'));
        final preview = tester.widget<AvifImage>(find.byType(AvifImage));
        expect((preview.image as MemoryAvifImage).bytes, avifBytes);
        expect(find.textContaining(base64Encode(avifBytes)), findsOneWidget);
        expect(find.textContaining('Unable to render avatar'), findsOneWidget);
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return request.url.path.endsWith('/avif')
            ? http.Response.bytes(avifBytes, 200)
            : http.Response.bytes(utf8.encode(_svg), 200);
      }),
    );
  });
}
