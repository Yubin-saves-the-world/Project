import 'dart:convert';

import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/auth/data/token_store.dart';
import 'package:fe/features/community/presentation/my_reports_page.dart';
import 'package:fe/features/correction/presentation/correction_page.dart';
import 'package:fe/features/diet/presentation/diet_page.dart';
import 'package:fe/features/marketplace/presentation/partner_page.dart';
import 'package:fe/features/profile/presentation/pages/allergy_page.dart';
import 'package:fe/features/profile/presentation/pages/profile_history_page.dart';
import 'package:fe/features/workout/presentation/pages/workout_stats_page.dart';
import 'package:fe/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeServer {
  final calls = <String>[];
  final correctionDone = <int>{};
  bool withAnalysis = false;
  final allergies = <Map<String, dynamic>>[];
  bool dietCreated = false;

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );

  http.Response _error(String code, int status) => _json({
    'code': code,
    'message': code,
    'status': status,
    'fields': null,
  }, status);

  Future<http.Response> handle(http.Request q) async {
    final path = q.url.path;
    calls.add('${q.method} $path');
    if (path == '/api/users/me/allergies' && q.method == 'GET')
      return _json({'items': allergies});
    if (path == '/api/users/me/allergies' && q.method == 'POST') {
      final item = (jsonDecode(q.body) as Map)['item'] as String;
      if (allergies.any((a) => a['item'] == item))
        return _error('ALLERGY_DUPLICATED', 409);
      allergies.add({
        'allergy_id': allergies.length + 1,
        'item': item,
        'created_at': '2026-12-01T09:00:00+09:00',
      });
      return _json(allergies.last, 201);
    }
    if (path.startsWith('/api/users/me/allergies/') && q.method == 'DELETE') {
      allergies.removeWhere(
        (a) => '${a['allergy_id']}' == path.split('/').last,
      );
      return http.Response('', 204);
    }
    if (path == '/api/users/me/profile/history') {
      return _json({
        'items': [
          _profile(72.0, '2026-12-01T09:00:00+09:00'),
          _profile(73.5, '2026-11-20T09:00:00+09:00'),
        ],
        'page': 1,
        'page_size': 50,
        'total': 2,
      });
    }
    if (path == '/api/correction-exercises') {
      final issue = q.url.queryParameters['target_issue'];
      Map<String, dynamic> item(int id, String issue, String name, int? hold) =>
          {
            'correction_id': id,
            'target_issue': issue,
            'name': name,
            'duration_or_reps': '10회 × 2세트',
            'media_url': null,
            'hold_seconds': hold,
            'minutes': 3,
            'done_today': correctionDone.contains(id),
          };
      return _json({
        'analysis_id': withAnalysis ? 31 : null,
        'diagnosis': withAnalysis
            ? [
                {
                  'issue': 'shoulder_tilt',
                  'label': '어깨 기울기',
                  'value_deg': -3.1,
                  'previous_deg': 4.0,
                  'level': 'caution',
                },
                {
                  'issue': 'pelvis_tilt',
                  'label': '골반 기울기',
                  'value_deg': 1.2,
                  'previous_deg': null,
                  'level': 'good',
                },
              ]
            : [],
        'items': issue != null
            ? [item(4, issue, '친 턱', 5)]
            : withAnalysis
            ? [item(1, 'shoulder_tilt', '벽 천사', null)]
            : [],
        'today': [
          item(1, 'shoulder_tilt', '벽 천사', null),
          item(2, 'pelvis_tilt', '글루트 브릿지', null),
          item(4, 'neck_forward', '친 턱', 5),
        ],
        'today_minutes': 9,
        'week_done_days': correctionDone.isEmpty ? 0 : 1,
      });
    }
    if (path.endsWith('/done') &&
        path.startsWith('/api/correction-exercises/')) {
      final id = int.parse(path.split('/')[3]);
      q.method == 'PUT' ? correctionDone.add(id) : correctionDone.remove(id);
      return _json({
        'correction_id': id,
        'done_today': q.method == 'PUT',
        'week_done_days': correctionDone.isEmpty ? 0 : 1,
      });
    }
    if (path == '/api/correction-exercises/4') {
      return _json({
        'correction_id': 4,
        'target_issue': 'neck_forward',
        'name': '친 턱',
        'duration_or_reps': '10회 × 2세트',
        'media_url': null,
        'method': '턱을 뒤로 당겨 5초 유지합니다.',
        'steps': ['정면을 봅니다.', '턱을 뒤로 당깁니다.', '5초 유지합니다.'],
        'caution': '고개를 숙이지 않습니다.',
        'hold_seconds': 5,
        'minutes': 2,
        'done_today': correctionDone.contains(4),
      });
    }
    if (path == '/api/diet-plans' && q.method == 'GET') {
      if (!dietCreated) return _error('DIET_NOT_FOUND', 404);
      return _json({
        'plan_id': 1,
        'date': '2026-12-01',
        'target_kcal': 2400,
        'carb_g': 300,
        'protein_g': 150,
        'fat_g': 67,
        'meals': [
          {
            'meal_type': 'breakfast',
            'total_kcal': 600,
            'items': [
              {
                'diet_item_id': 1,
                'food_name': '현미밥',
                'amount': '1공기',
                'kcal': 300,
                'product': null,
              },
            ],
          },
        ],
      });
    }
    if (path == '/api/body-analyses') {
      return _json({
        'items': [
          {'analysis_id': 9, 'status': 'failed'},
          {'analysis_id': 7, 'status': 'done'},
        ],
        'page': 1,
        'total': 2,
      });
    }
    if (path == '/api/diet-plans' && q.method == 'POST') {
      expect((jsonDecode(q.body) as Map)['analysis_id'], 7);
      dietCreated = true;
      return _json({'analysis_id': 7, 'plans': []}, 201);
    }
    if (path == '/api/streaks')
      return _json({
        'current_streak': 3,
        'longest_streak': 5,
        'last_workout_date': '2026-12-01',
      });
    if (path == '/api/workout-logs/stats') {
      return _json({
        'workout_days': 2,
        'log_count': 3,
        'total_volume_kg': 1250.5,
        'volume_trend': [
          {'date': '2026-11-30', 'volume_kg': 600},
          {'date': '2026-12-01', 'volume_kg': 650.5},
        ],
        'by_part': [
          {'target_part': 'chest', 'count': 2},
        ],
        'best_weights': [
          {'exercise_id': 1, 'name': '벤치프레스', 'max_weight_kg': 60},
        ],
      });
    }
    if (path == '/api/missions/current')
      return _error('NO_ACTIVE_MISSION', 404);
    if (path == '/api/partner-products') {
      return _json({
        'items': [
          {
            'product_id': 1,
            'name': '닭가슴살',
            'price': 2500,
            'category': 'food',
            'partner_name': '시연용 푸드샵',
            'nutrition': {
              'kcal': 120,
              'carb_g': 0,
              'protein_g': 23,
              'fat_g': 2,
            },
            'link_url': 'https://example.com',
            'is_ad_labeled': true,
          },
        ],
        'page': 1,
        'page_size': 50,
        'total': 1,
      });
    }
    if (path == '/api/reports') {
      return _json({
        'items': [
          {
            'report_id': 1,
            'target_type': 'post',
            'target_id': 3,
            'reason': 'spam',
            'detail': null,
            'status': 'pending',
            'created_at': '2026-12-01T09:00:00+09:00',
          },
        ],
        'page': 1,
        'page_size': 50,
        'total': 1,
      });
    }
    return _error('NOT_FOUND', 404);
  }

  Map<String, dynamic> _profile(double weight, String at) => {
    'profile_id': 1,
    'height_cm': 175,
    'weight_kg': weight,
    'age': 18,
    'gender': 'male',
    'goal_type': 'muscle',
    'weekly_frequency': 5,
    'experience_level': 'over1y',
    'measured_at': at,
  };
}

void main() {
  late FakeServer server;
  late ApiClient api;

  setUp(() async {
    server = FakeServer();
    final tokens = MemoryTokenStore();
    await tokens.write('token');
    api = ApiClient(
      baseUrl: 'http://server.test',
      tokenStore: tokens,
      client: MockClient(server.handle),
    );
  });

  Future<void> open(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
    await tester.pumpAndSettle();
  }

  testWidgets('알레르기를 추가하고 중복은 입력칸 아래에 알리고 삭제한다', (tester) async {
    await open(tester, AllergyPage(api: api));
    expect(find.text('등록한 음식이 없어요.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('allergy-input')), '땅콩');
    await tester.tap(find.byKey(const Key('allergy-add')));
    await tester.pumpAndSettle();
    expect(find.text('땅콩'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('allergy-input')), '땅콩');
    await tester.tap(find.byKey(const Key('allergy-add')));
    await tester.pumpAndSettle();
    expect(find.text('ALLERGY_DUPLICATED'), findsOneWidget);
    await tester.tap(find.byTooltip('땅콩 삭제'));
    await tester.pumpAndSettle();
    expect(find.text('등록한 음식이 없어요.'), findsOneWidget);
  });

  testWidgets('신체정보 기록은 최신순과 체중 변화를 보여 준다', (tester) async {
    await open(tester, ProfileHistoryPage(api: api));
    expect(find.text('175cm · 72kg · 18세'), findsOneWidget);
    expect(find.text('-1.5kg'), findsOneWidget);
  });

  testWidgets('분석 전 자세 교정은 안내와 기본 루틴, 항목별 운동을 보여 준다', (tester) async {
    await open(tester, CorrectionPage(api: api));
    expect(find.byKey(const Key('correction-no-analysis')), findsOneWidget);
    expect(find.text('오늘의 교정 · 약 9분'), findsOneWidget);
    expect(find.text('0 / 3'), findsOneWidget);
    expect(find.textContaining('기본 스트레칭'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('목 전방 기울기').last);
    await tester.pumpAndSettle();
    expect(find.text('10회 × 2세트'), findsWidgets);
  });

  testWidgets('분석 각도로 진단하고 체크하면 완료가 저장된다', (tester) async {
    server.withAnalysis = true;
    await open(tester, CorrectionPage(api: api));
    expect(find.byKey(const Key('diagnosis-shoulder_tilt')), findsOneWidget);
    expect(find.text('3.1°'), findsOneWidget);
    expect(find.text('주의'), findsOneWidget);
    expect(find.text('양호'), findsOneWidget);
    expect(find.text('지난 분석보다 0.9° 줄었어요'), findsOneWidget);
    expect(find.textContaining('주의가 필요한 자세부터'), findsOneWidget);

    await tester.tap(find.byKey(const Key('correction-check-1')));
    await tester.pumpAndSettle();
    expect(server.calls, contains('PUT /api/correction-exercises/1/done'));
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('최근 7일 중 1일 했어요.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('correction-check-1')));
    await tester.pumpAndSettle();
    expect(server.calls, contains('DELETE /api/correction-exercises/1/done'));
    expect(find.text('0 / 3'), findsOneWidget);
  });

  testWidgets('교정 상세는 단계·주의사항·버티기 타이머·완료 표시를 보여 준다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CorrectionDetailPage(api: api, id: 4)),
    );
    await tester.pumpAndSettle();
    expect(find.text('턱을 뒤로 당깁니다.'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('5초 동안 자세를 유지해요.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hold-toggle')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('일시정지'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('hold-left'))).data, '3');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('잘했어요! 필요하면 반대쪽도 해 주세요.'), findsOneWidget);
    expect(find.text('다시 하기'), findsOneWidget);

    await tester.tap(find.byKey(const Key('correction-done')));
    await tester.pumpAndSettle();
    expect(server.correctionDone, {4});
    expect(find.text('오늘 완료했어요 · 취소'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('correction-caution')), findsOneWidget);
  });

  testWidgets('식단이 없으면 최근 완료 분석으로 만든다', (tester) async {
    await open(tester, DietPage(api: api));
    await tester.tap(find.byKey(const Key('diet-create')));
    await tester.pumpAndSettle();
    expect(server.calls, contains('POST /api/diet-plans'));
    expect(find.text('목표 2400kcal'), findsOneWidget);
    expect(find.text('현미밥'), findsOneWidget);
  });

  testWidgets('운동 통계는 연속 운동일과 부위·최고 무게를 보여 준다', (tester) async {
    await open(tester, WorkoutStatsPage(api: api));
    expect(find.text('3일'), findsOneWidget);
    expect(find.text('1250.5kg'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('60kg'), 200);
    expect(find.text('가슴'), findsOneWidget);
    expect(find.text('60kg'), findsOneWidget);
  });

  testWidgets('제휴 혜택은 미션이 없어도 상품을 광고 표시와 함께 보여 준다', (tester) async {
    await open(tester, PartnerPage(api: api));
    expect(find.text('지금 진행 중인 미션이 없어요.'), findsOneWidget);
    expect(find.text('[광고·제휴] 닭가슴살'), findsOneWidget);
  });

  testWidgets('내 신고 내역은 대상·사유·상태를 보여 준다', (tester) async {
    await open(tester, MyReportsPage(api: api));
    expect(find.text('게시글 · 스팸·광고'), findsOneWidget);
    expect(find.text('검토 중'), findsOneWidget);
  });
}
