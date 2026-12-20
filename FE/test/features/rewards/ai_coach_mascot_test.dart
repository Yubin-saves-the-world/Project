import 'dart:async';
import 'dart:convert';

import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/ai_coach/presentation/ai_coach_page.dart';
import 'package:fe/features/auth/data/token_store.dart';
import 'package:fe/ui/core/widgets/kkanyang_lines.dart';
import 'package:fe/ui/core/widgets/mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<ApiClient> _client(List<Map<String, dynamic>> messages) async {
  final store = MemoryTokenStore();
  await store.write('t');
  return ApiClient(
    baseUrl: 'http://test',
    client: MockClient(
      (r) async => http.Response(
        jsonEncode({'messages': messages}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    ),
    tokenStore: store,
  );
}

Map<String, dynamic> _msg(int id, String role, String content) => {
  'message_id': id,
  'role': role,
  'content': content,
  'created_at': '2026-11-26T10:00:00+09:00',
};

bool _hasPlain(WidgetTester tester, String text) => tester
    .widgetList<RichText>(find.byType(RichText))
    .any((w) => w.text.toPlainText().replaceAll('\u2060', '') == text);

void main() {
  setUp(KkanyangLines.reset);

  testWidgets('대화가 없으면 까냥의 첫 대사와 안내를 보여 준다', (tester) async {
    final api = await _client([]);
    await tester.pumpWidget(MaterialApp(home: AiCoachPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(KkanyangSaysTop), findsOneWidget);
    expect(find.textContaining('자세든 루틴이든 물어봐'), findsOneWidget);
  });

  testWidgets('통증 이야기 뒤의 답변에는 걱정하는 까냥이 붙는다', (tester) async {
    final api = await _client([
      _msg(1, 'user', '오늘 해봤는데 너무 아팠어'),
      _msg(2, 'assistant', '운동을 멈추고 쉬세요.'),
    ]);
    await tester.pumpWidget(MaterialApp(home: AiCoachPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final images = tester.widgetList<Kkanyang>(find.byType(Kkanyang));
    expect(images.map((k) => k.pose), contains(38));
  });

  testWidgets('통증 이야기가 아니면 걱정하는 까냥을 붙이지 않는다', (tester) async {
    final api = await _client([
      _msg(1, 'user', '오늘 어깨 운동 뭐 해?'),
      _msg(2, 'assistant', '가볍게 시작해 보세요.'),
    ]);
    await tester.pumpWidget(MaterialApp(home: AiCoachPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(Kkanyang), findsNothing);
    expect(find.byType(KkanyangAvatar), findsOneWidget);
  });

  testWidgets('보낸 글은 바로 올라가고 답변은 도착하는 대로 붙는다', (tester) async {
    final store = MemoryTokenStore();
    await store.write('t');
    final gate = Completer<void>();
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((r) async {
        const json = {'content-type': 'application/json; charset=utf-8'};
        if (r.method == 'GET') {
          return http.Response(jsonEncode({'messages': []}), 200, headers: json);
        }
        await gate.future;
        return http.Response(
          jsonEncode({
            'user_message': _msg(1, 'user', '안녕'),
            'assistant_message': _msg(2, 'assistant', '왔네.'),
          }),
          200,
          headers: json,
        );
      }),
      tokenStore: store,
    );
    await tester.pumpWidget(MaterialApp(home: AiCoachPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.enterText(find.byType(TextField), '안녕');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('안녕'), findsOneWidget);
    expect(_hasPlain(tester, '왔네.'), isFalse);

    gate.complete();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('안녕'), findsOneWidget);
    expect(_hasPlain(tester, '왔네.'), isTrue);
  });
}
