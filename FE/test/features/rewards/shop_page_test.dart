import 'dart:convert';

import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/auth/data/token_store.dart';
import 'package:fe/features/rewards/presentation/shop_page.dart';
import 'package:fe/ui/core/widgets/kkanyang_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Server {
  _Server({this.balance = 400});

  int balance;
  final redeemKeys = <String>[];
  final freezeKeys = <String>[];
  int freezeOwned = 0;
  int freezeUsed = 0;
  final coupons = <Map<String, dynamic>>[];

  http.Response handle(http.Request request) {
    final path = request.url.path;
    if (path == '/api/shop/coupons' && request.method == 'GET') {
      return _json({
        'balance': balance,
        'items': [
          {
            'coupon_id': 1,
            'partner_name': '시연용 푸드샵',
            'title': '닭가슴살 10% 할인권',
            'discount_desc': '닭가슴살 전 품목 10% 할인',
            'valid_days': 30,
            'gem_cost': 150,
            'is_demo': true,
          },
        ],
      });
    }
    if (path == '/api/me/coupons' && request.method == 'GET') {
      return _json({'items': coupons});
    }
    if (path == '/api/shop/coupons/1/redeem' && request.method == 'POST') {
      redeemKeys.add(request.headers['Idempotency-Key'] ?? '');
      balance -= 150;
      coupons.add({
        'user_coupon_id': 9,
        'coupon_id': 1,
        'partner_name': '시연용 푸드샵',
        'title': '닭가슴살 10% 할인권',
        'discount_desc': '닭가슴살 전 품목 10% 할인',
        'is_demo': true,
        'status': 'available',
        'code': 'ABCD2345EFGH',
        'valid_until': '2099-01-01',
      });
      return _json({'user_coupon_id': 9, 'balance': balance}, 201);
    }
    if (path == '/api/me/streak-freeze/use' && request.method == 'POST') {
      freezeOwned--;
      freezeUsed++;
      return _json({'owned': freezeOwned, 'protected_dates': [], 'applied_date': '2026-11-25'});
    }
    if (path == '/api/shop/streak-freeze') {
      if (request.method == 'POST') {
        freezeKeys.add(request.headers['Idempotency-Key'] ?? '');
        balance -= 120;
        freezeOwned++;
        return _json({'owned': freezeOwned, 'balance': balance}, 201);
      }
      return _json({'price': 120, 'max_held': 2, 'owned': freezeOwned, 'balance': balance});
    }
    return http.Response('{}', 404);
  }

  http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});
}

Future<ApiClient> _client(_Server server) async {
  final store = MemoryTokenStore();
  await store.write('t');
  return ApiClient(
    baseUrl: 'http://test',
    client: MockClient((r) async => server.handle(r)),
    tokenStore: store,
  );
}

void main() {
  setUp(KkanyangLines.reset);

  testWidgets('상점은 잔액, 시연용 표시, 까냥 대사를 보여 준다', (tester) async {
    final server = _Server();
    final api = await _client(server);
    await tester.pumpWidget(MaterialApp(home: ShopPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('닭가슴살 10% 할인권'), findsOneWidget);
    expect(find.text('시연용'), findsWidgets);
    expect(find.text('400'), findsWidgets);
    expect(find.widgetWithText(FilledButton, '교환'), findsOneWidget);
    expect(find.textContaining('실제 업체와 제휴한 쿠폰이 아니며'), findsOneWidget);
  });

  testWidgets('무빗이 모자라면 교환 버튼이 눌리지 않는다', (tester) async {
    final server = _Server(balance: 30);
    final api = await _client(server);
    await tester.pumpWidget(MaterialApp(home: ShopPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, '무빗 부족'));
    expect(button.onPressed, isNull);
  });

  testWidgets('교환하면 요청 키와 함께 서버로 보내고 잔액이 줄어든다', (tester) async {
    final server = _Server();
    final api = await _client(server);
    await tester.pumpWidget(MaterialApp(home: ShopPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, '교환'),
      100,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)),
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, '교환'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, '교환'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('환불되지 않아요'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('교환')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(seconds: 1));

    expect(server.redeemKeys, hasLength(1));
    expect(server.redeemKeys.single, isNotEmpty);
    expect(server.balance, 250);
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pump();
    expect(find.text('250'), findsWidgets);
  });

  testWidgets('연속 보호권은 요청 키와 함께 사고 보유 수가 늘어난다', (tester) async {
    final server = _Server();
    final api = await _client(server);
    await tester.pumpWidget(MaterialApp(home: ShopPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('연속 보호권'), findsOneWidget);
    expect(find.textContaining('보유 0/2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('buy-freeze')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('구매하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(server.freezeKeys, hasLength(1));
    expect(server.freezeKeys.single, isNotEmpty);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('보유 1/2'), findsOneWidget);
  });

  testWidgets('산 보호권은 쿠폰함에 들어가고 사용을 눌러야만 쓰인다', (tester) async {
    final server = _Server()..freezeOwned = 1;
    final api = await _client(server);
    await tester.pumpWidget(MaterialApp(home: ShopPage(api: api)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(server.freezeUsed, 0);
    await tester.tap(find.text('내 쿠폰함'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('연속 보호권 1개'), findsOneWidget);
    expect(server.freezeUsed, 0);

    await tester.tap(find.byKey(const Key('use-freeze')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('사용하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(server.freezeUsed, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('연속 보호권 1개'), findsNothing);
  });
}
