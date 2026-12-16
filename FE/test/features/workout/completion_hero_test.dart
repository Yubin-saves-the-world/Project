import 'dart:io';
import 'dart:ui' as ui;

import 'package:fe/features/workout/presentation/widgets/completion_hero.dart';
import 'package:fe/ui/core/widgets/kkanyang_lines.dart';
import 'package:fe/ui/core/widgets/mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(CompletionTier tier, int? gems, {bool reduce = false, Key? key, Size size = const Size(393, 852)}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce, size: size),
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: Colors.white,
              child: CompletionHero(key: ValueKey(tier), tier: tier, gems: gems),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(KkanyangLines.reset);
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  testWidgets('받은 무빗이 0에서 올라가 최종값에 도달한다', (tester) async {
    await tester.pumpWidget(_host(CompletionTier.quiet, 12));
    expect(find.text('+0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    final shown = tester
        .widgetList<Text>(find.byWidgetPredicate((w) => w is Text && (w.data ?? '').startsWith('+')))
        .first
        .data!;
    expect(int.parse(shown.substring(1)), inInclusiveRange(1, 11));
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('+12'), findsOneWidget);
  });

  testWidgets('받은 무빗이 없으면 카운터를 보여 주지 않는다', (tester) async {
    await tester.pumpWidget(_host(CompletionTier.quiet, 0));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('이번에 받은 무빗'), findsNothing);
  });

  testWidgets('동작 줄이기가 켜져 있으면 처음부터 최종 모습이다', (tester) async {
    await tester.pumpWidget(_host(CompletionTier.record, 20, reduce: true));
    expect(find.text('+20'), findsOneWidget);
  });

  testWidgets('단계마다 다른 대사 묶음에서 고른다', (tester) async {
    for (final entry in {
      CompletionTier.quiet: 'doneQuiet',
      CompletionTier.routine: 'doneRoutine',
      CompletionTier.record: 'doneRecord',
    }.entries) {
      KkanyangLines.reset();
      await tester.pumpWidget(_host(entry.key, 5, reduce: true));
      final bubble = tester.widget<KkanyangBubble>(find.byType(KkanyangBubble));
      expect(bubble.text, KkanyangLines.pools[entry.value]!.first.text);
    }
  });

  testWidgets('작은 화면에서는 말풍선 없이 작게 보여 준다', (tester) async {
    await tester.pumpWidget(_host(CompletionTier.routine, 20, reduce: true, size: const Size(320, 640)));
    expect(find.byType(KkanyangBubble), findsNothing);
    expect(find.text('+20'), findsOneWidget);
    expect(tester.getSize(find.byType(CompletionHero)).height, lessThan(140));
  });

  testWidgets('시점별 화면을 이미지로 남긴다', (tester) async {
    final dir = Platform.environment['KKANYANG_SHOTS'];
    if (dir == null || dir.isEmpty) return;
    final out = Directory(dir)..createSync(recursive: true);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final tier in CompletionTier.values) {
      for (final ms in [900, 1400, 2200]) {
        final key = GlobalKey();
        KkanyangLines.reset();
        await tester.pumpWidget(_host(tier, 20, key: key));
        await tester.runAsync(() async {
          final ctx = tester.element(find.byType(CompletionHero));
          for (final n in [1, 2, 9, 11, 12, 19, 21, 24, 39, 40]) {
            await precacheImage(AssetImage(kkanyangAsset(n)), ctx);
          }
        });
        await tester.pump();
        await tester.pump(Duration(milliseconds: ms));
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${out.path}/${tier.name}_$ms.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
  });
}
