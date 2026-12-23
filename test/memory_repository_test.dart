// 데모 모드(서버 없음) Repository 테스트 — GitHub Pages 데모 사이트가 쓰는 메모리 목록이
// GET · POST · PATCH를 json-server처럼 흉내 내는지 확인한다.
import 'package:final_starter/data/memory_repository.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/combo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('메모리 Repository: 읽기 → 추가(POST) → 수정(PATCH)', () async {
    final repo = MemoryRepository();

    // GET: 처음 데이터 4개 (server/db.seed.json과 같음)
    final first = await repo.fetchCombos();
    expect(first.length, 4);

    // POST: 새 id가 붙어서 돌아오고, 다시 읽으면 5개
    final created = await repo.createCombo(
      const Combo(id: '', scene: '동아리 단톡', relation: '동기', lang: 'ko'),
    );
    expect(created.id, isNotEmpty);
    expect((await repo.fetchCombos()).length, 5);

    // PATCH: 같은 id의 값이 바뀐다
    await repo.updateCombo(created.copyWith(formality: 1));
    final after = await repo.fetchCombos();
    expect(after.firstWhere((c) => c.id == created.id).formality, 1);
  });

  testWidgets('데모 모드 앱: 서버 없이 목록이 보인다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: MemoryRepository(), translator: instantAi),
    );
    await tester.pumpAndSettle();

    expect(find.text('FSU 단톡방'), findsOneWidget);
    expect(find.text('위챗 친구 단톡'), findsOneWidget);
  });
}
