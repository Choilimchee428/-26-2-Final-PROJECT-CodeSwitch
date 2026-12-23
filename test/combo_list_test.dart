// 목록 화면 4상태 + 고정(Provider 공유) 테스트 — 가짜 Repository를 넣어 서버 없이 돈다.
import 'package:final_starter/main.dart';
import 'package:final_starter/viewmodels/combo_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('데이터 상태: 목록이 보이고, 변환 화면에서 누른 고정이 목록 숫자에도 반영된다', (tester) async {
    final repo = FakeRepository(seed: sampleCombos);
    await tester.pumpWidget(AppRoot(repository: repo, translator: instantAi));
    await tester.pumpAndSettle();

    expect(find.text('FSU 단톡방'), findsOneWidget);
    expect(find.text('수업 메일'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget); // 서버에 저장된 고정 1장

    // 변환 화면으로 이동 → 고정
    await tester.tap(find.text('수업 메일'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('비교에 고정'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('고정 해제'), findsOneWidget);
    expect(repo.combos[1].pinned, isTrue); // 서버(가짜)에 PATCH로 저장됨

    // 뒤로 → 목록 위 숫자도 바뀌어 있다 (Provider로 같은 상태 공유)
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets('고정은 3장까지: 넘으면 안내가 뜨고 고정되지 않는다', (tester) async {
    final repo = FakeRepository(seed: fourCombos);
    await tester.pumpWidget(AppRoot(repository: repo, translator: instantAi));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('비교에 고정')); // 고정 안 한 1장
    await tester.pumpAndSettle();

    expect(find.textContaining('최대 3장'), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    expect(repo.updated, isEmpty);
  });

  testWidgets('빈 상태: 서버가 빈 배열을 주면 안내가 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeRepository(), translator: instantAi),
    );
    await tester.pumpAndSettle();

    expect(find.text('아직 만든 조합 카드가 없습니다.'), findsOneWidget);
  });

  testWidgets('오류 상태: 실패하면 다시 시도 버튼이 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeRepository(fail: true), translator: instantAi),
    );
    await tester.pumpAndSettle();

    expect(find.text('정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });

  testWidgets('데모 스위치 empty: 데이터가 있어도 빈 상태를 일부러 볼 수 있다', (tester) async {
    await tester.pumpWidget(
      AppRoot(
        repository: FakeRepository(seed: sampleCombos),
        translator: instantAi,
        demoState: DemoState.empty,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('아직 만든 조합 카드가 없습니다.'), findsOneWidget);
  });
}
