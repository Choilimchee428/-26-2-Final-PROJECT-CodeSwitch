// 폼 검증 테스트 — 잘못 입력하면 안내가 뜨고, 바르게 입력하면 POST(가짜)가 불리고 목록이 갱신된다.
import 'package:final_starter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Future<void> openForm(WidgetTester tester, FakeRepository repo) async {
  await tester.pumpWidget(AppRoot(repository: repo, translator: instantAi));
  await tester.pumpAndSettle();
  await tester.tap(find.text('조합 추가'));
  await tester.pumpAndSettle();
}

Future<void> pick(WidgetTester tester, String fieldKey, String item) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('btn-save')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('btn-save')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('빈 칸으로 저장하면 검증 안내가 뜨고 저장되지 않는다', (tester) async {
    final repo = FakeRepository(seed: sampleCombos);
    await openForm(tester, repo);

    await save(tester);
    expect(find.text('장면 이름을 입력하세요.'), findsOneWidget);
    expect(find.text('관계를 고르세요.'), findsOneWidget);
    expect(find.text('결과 언어를 고르세요.'), findsOneWidget);
    expect(repo.created, isEmpty);

    // 1글자는 너무 짧다
    await tester.enterText(find.byKey(const Key('field-scene')), '가');
    await save(tester);
    expect(find.text('장면 이름은 2자 이상이어야 합니다.'), findsOneWidget);
  });

  testWidgets('같은 장면 · 관계 · 언어 카드는 두 번 만들 수 없다', (tester) async {
    final repo = FakeRepository(seed: sampleCombos);
    await openForm(tester, repo);

    await tester.enterText(find.byKey(const Key('field-scene')), 'FSU 단톡방');
    await pick(tester, 'field-relation', '후배');
    await pick(tester, 'field-lang', '한국어');
    await save(tester);

    expect(find.text('같은 장면 · 관계 · 언어 카드가 이미 있어요.'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('바르게 입력하면 저장(POST) 후 목록에 새 카드가 보인다', (tester) async {
    final repo = FakeRepository(seed: sampleCombos);
    await openForm(tester, repo);

    await tester.enterText(find.byKey(const Key('field-scene')), '동아리 단톡');
    await pick(tester, 'field-relation', '동기');
    await pick(tester, 'field-lang', '한국어');
    await save(tester);

    expect(repo.created.single.scene, '동아리 단톡');
    expect(find.text('동아리 단톡'), findsOneWidget); // 목록으로 돌아와 갱신됨
  });
}
