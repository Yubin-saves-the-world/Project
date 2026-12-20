import 'package:flutter_test/flutter_test.dart';
import 'package:fe/features/body_analysis/data/analysis_pending_store.dart';
import 'package:fe/features/body_analysis/data/models/analysis_input.dart';
import 'package:fe/features/body_analysis/data/models/body_analysis.dart';
import 'package:fe/features/body_analysis/presentation/analysis_dependencies.dart';
import 'package:fe/features/body_analysis/presentation/analysis_input_view_model.dart';
import 'package:fe/features/body_analysis/presentation/pages/analysis_history_page.dart';
import 'package:fe/features/body_analysis/presentation/pages/analysis_run_page.dart';
import 'package:fe/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../../fakes/fake_analysis_repository.dart';
import '../../fakes/fake_onboarding_repository.dart';
import '../../fakes/fake_profile_photo_repositories.dart';

class TextRepository extends FakeAnalysisRepository {
  String? input;
  @override
  Future<AnalysisTicket> startText({required String text, int? goalId}) async {
    input = text;
    return const AnalysisTicket(32);
  }
}

void main() {
  test('글 분석은 공백·길이를 검증하고 사진 업로드 없이 요청하며 중복 시작을 막는다', () async {
    final repository = TextRepository();
    final photos = FakePhotoRepository();
    final pending = MemoryAnalysisPendingStore();
    final model = AnalysisInputViewModel(
      AnalysisDependencies(
        repository: repository,
        photos: photos,
        picker: FakePhotoPicker(),
        pending: pending,
        preparer: FakePhotoPreparer(),
      ),
    );
    addTearDown(model.dispose);
    model.setMethod(AnalysisMethod.text);
    model.setText('   ');
    expect(await model.finish(prepareAnalysis: true), isFalse);
    model.setText('a' * 501);
    expect(await model.finish(prepareAnalysis: true), isFalse);
    model.setText('  어깨가 자주 뻐근해요.  ');
    expect(await model.finish(prepareAnalysis: true), isTrue);
    expect(repository.input, '어깨가 자주 뻐근해요.');
    expect(repository.starts, 0);
    expect(photos.uploads, 0);
    expect(await pending.read(), 32);
    repository.input = null;
    expect(await model.finish(prepareAnalysis: true), isTrue);
    expect(repository.input, isNull);
  });
  test('글 분석 응답의 요약을 보존하며 사진 측정값을 생성하지 않는다', () {
    final result = BodyAnalysis.fromJson({
      'analysis_id': 32,
      'status': 'done',
      'created_at': '2026-10-28T10:00:00Z',
      'source': 'text',
      'text_summary': '어깨 주변의 긴장을 줄이는 운동이 필요해요.',
      'measures': null,
      'balance_score': null,
      'body_type': null,
      'judgements': [],
    });
    expect(result.source, 'text');
    expect(result.textSummary, '어깨 주변의 긴장을 줄이는 운동이 필요해요.');
    expect(result.score, isNull);
    expect(result.measures.values.every((value) => value == null), isTrue);
  });
  testWidgets('메모는 결과와 기록에서 체형 분석 점수로 보이지 않는다', (tester) async {
    final memo = {
      'analysis_id': 32,
      'status': 'done',
      'created_at': '2026-10-28T10:00:00Z',
      'source': 'text',
    };
    final repository = FakeAnalysisRepository()
      ..response = BodyAnalysis.fromJson({
        ...memo,
        'text_summary': '어깨가 자주 뻐근해요.',
        'measures': null,
        'judgements': [],
      })
      ..records = [AnalysisSummary.fromJson(memo)];
    final dependencies = AnalysisDependencies(
      repository: repository,
      photos: FakePhotoRepository(),
      picker: FakePhotoPicker(),
      pending: MemoryAnalysisPendingStore(),
      preparer: FakePhotoPreparer(),
    );
    Future<void> show(Widget page) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: page),
      );
      await tester.pumpAndSettle();
    }

    await show(AnalysisRunPage(id: 32, dependencies: dependencies));
    expect(find.text('몸 상태 메모'), findsOneWidget);
    expect(find.text('어깨가 자주 뻐근해요.'), findsOneWidget);
    expect(find.text('점수 산출 불가'), findsNothing);
    expect(find.text('맞춤 루틴 만들기'), findsNothing);
    await show(AnalysisHistoryPage(dependencies: dependencies));
    expect(find.text('몸 상태 메모'), findsOneWidget);
    expect(find.text('점수 산출 불가'), findsNothing);
  });
}
