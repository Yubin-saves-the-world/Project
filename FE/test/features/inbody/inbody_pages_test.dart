import 'dart:convert';
import 'dart:io';

import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/auth/data/token_store.dart';
import 'package:fe/features/inbody/data/text_recognizer.dart';
import 'package:fe/features/inbody/presentation/inbody_edit_page.dart';
import 'package:fe/features/inbody/presentation/inbody_page.dart';
import 'package:fe/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeRecognizer implements TextRecognizer {
  FakeRecognizer(this.lines, {this.available = true});
  final List<String> lines;
  @override
  final bool available;
  @override
  Future<List<String>> recognize(String imagePath) async => lines;
}

void main() {
  late List<http.BaseRequest> calls;
  late List<Map<String, dynamic>> records;
  late ApiClient api;
  late String imagePath;

  http.Response json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  setUp(() async {
    calls = [];
    records = [];
    final dir = Directory.systemTemp.createTempSync('inbody');
    imagePath = '${dir.path}/sheet.jpg';
    File(imagePath).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]);
    final tokens = MemoryTokenStore();
    await tokens.write('token');
    api = ApiClient(
      baseUrl: 'http://server.test',
      tokenStore: tokens,
      client: MockClient.streaming((req, stream) async {
        final bytes = await stream.toBytes();
        calls.add(req);
        final path = req.url.path;
        http.Response res;
        if (req.method == 'GET' && path == '/api/inbody') {
          res = json({'items': records});
        } else if (req.method == 'POST' && path == '/api/inbody') {
          final body = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
          final saved = {
            'inbody_id': records.length + 1,
            'measured_on': body['measured_on'],
            'source': body['source'],
            'has_photo': false,
            ...body,
          };
          records.insert(0, saved);
          res = json(saved, 201);
        } else if (req.method == 'PUT' && path.endsWith('/photo')) {
          expect(utf8.decode(bytes, allowMalformed: true), contains('name="image"'));
          records.first['has_photo'] = true;
          res = json(records.first);
        } else if (req.method == 'DELETE') {
          records.removeWhere((r) => '/api/inbody/${r['inbody_id']}' == path);
          res = http.Response('', 204);
        } else {
          res = json({'code': 'NOT_FOUND', 'message': 'x', 'status': 404}, 404);
        }
        return http.StreamedResponse(Stream.value(res.bodyBytes), res.statusCode, headers: res.headers);
      }),
    );
  });

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
    await tester.pumpAndSettle();
  }

  testWidgets('결과지 사진을 고르면 수치를 채우고 저장한 뒤 사진을 첨부한다', (tester) async {
    await open(
      tester,
      InbodyEditPage(
        api: api,
        recognizer: FakeRecognizer(['체중 72.3 kg (55.0~74.4)', '골격근량 33.1', '체지방률 19.6 %', '기초대사량 1,650 kcal']),
        pickImage: (_) async => imagePath,
      ),
    );
    await tester.tap(find.byKey(const Key('inbody-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('4개 항목을 읽었어요. 결과지와 같은지 꼭 확인해 주세요.'), findsOneWidget);
    expect(find.widgetWithText(TextField, '72.3'), findsOneWidget);
    expect(find.widgetWithText(TextField, '1650'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('inbody-save')));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('inbody-save')));
      for (var i = 0; i < 20 && !calls.any((r) => r.method == 'PUT'); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    final post = calls.whereType<http.Request>().firstWhere((r) => r.method == 'POST');
    final body = jsonDecode(post.body) as Map<String, dynamic>;
    expect(body['source'], 'photo');
    expect(body['weight_kg'], 72.3);
    expect(body['bmr_kcal'], 1650);
    expect(body.containsKey('body_fat_kg'), isFalse);
    expect(calls.any((r) => r.method == 'PUT' && r.url.path == '/api/inbody/1/photo'), isTrue);
    expect(records.first['has_photo'], isTrue);
  });

  testWidgets('체중이 없거나 범위를 벗어나면 입력칸 아래에 알리고 보내지 않는다', (tester) async {
    await open(tester, InbodyEditPage(api: api, recognizer: FakeRecognizer(const []), pickImage: (_) async => null));
    await tester.ensureVisible(find.byKey(const Key('inbody-save')));
    await tester.tap(find.byKey(const Key('inbody-save')));
    await tester.pumpAndSettle();
    expect(find.text('체중을(를) 입력해 주세요.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('inbody-weight_kg')), '70');
    await tester.enterText(find.byKey(const Key('inbody-body_fat_percent')), '90');
    await tester.tap(find.byKey(const Key('inbody-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('체지방률은(는) 2~70%'), findsOneWidget);
    expect(calls.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('자동 읽기를 못 하는 기기는 안내하고 직접 입력하게 한다', (tester) async {
    await open(
      tester,
      InbodyEditPage(api: api, recognizer: FakeRecognizer(const [], available: false), pickImage: (_) async => imagePath),
    );
    await tester.tap(find.byKey(const Key('inbody-camera')));
    await tester.pumpAndSettle();
    expect(find.textContaining('자동 읽기를 아직 지원하지 않아요'), findsOneWidget);
  });

  testWidgets('목록은 최근 측정과 지난 기록 대비 변화를 보여 주고 상세에서 삭제한다', (tester) async {
    records = [
      {'inbody_id': 2, 'measured_on': '2026-12-01', 'weight_kg': 72.0, 'skeletal_muscle_kg': 33.5, 'body_fat_percent': 19.0, 'source': 'photo', 'has_photo': false},
      {'inbody_id': 1, 'measured_on': '2026-11-01', 'weight_kg': 74.5, 'skeletal_muscle_kg': 33.0, 'body_fat_percent': 21.0, 'source': 'manual', 'has_photo': false},
    ];
    await open(tester, InbodyPage(api: api, recognizer: FakeRecognizer(const [])));
    expect(find.text('-2.5'), findsOneWidget);
    expect(find.text('+0.5'), findsOneWidget);
    expect(find.text('-2'), findsOneWidget);
    await tester.tap(find.text('2026.11.1'));
    await tester.pumpAndSettle();
    expect(find.text('직접 입력한 값'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inbody-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(records, hasLength(1));
    expect(find.text('2026.11.1'), findsNothing);
  });
}
