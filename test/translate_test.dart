// AI 변환(mock) 테스트 — 조합 카드의 말투 · 관계 · 언어에 따라 결과가 달라지는지,
// 그리고 변환 → 기록에 저장(POST) → 비교 화면이 서버 없이 도는지 확인한다.
import 'package:final_starter/data/translation_service.dart';
import 'package:final_starter/main.dart';
import 'package:final_starter/models/combo.dart';
import 'package:final_starter/models/translation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const meetingZh = '明天的会我可能去不了，抱歉';

void main() {
  test('입력 언어 어림: 한글 → ko, 한자 → zh, 그 밖 → en', () {
    expect(detectLang('내일 회의'), 'ko');
    expect(detectLang(meetingZh), 'zh');
    expect(detectLang('See you tomorrow'), 'en');
  });

  test('같은 문장이라도 카드마다 말투가 다르다 (후배 반말 · 교수님 메일 · 클라이언트 대안 제시)', () async {
    final junior = await instantAi.translate(meetingZh, fourCombos[0]);
    final professor = await instantAi.translate(meetingZh, fourCombos[1]);
    final client = await instantAi.translate(meetingZh, fourCombos[2]);

    expect(junior.text, contains('미안'));
    expect(professor.text, startsWith('교수님'));
    expect(client.text, contains('Thursday')); // 대안 시간 제안
    expect(junior.isPreset, isTrue); // 화면에 "미리 준비한 답" 표시
  });

  test('입력과 결과 언어가 같으면 말투 다듬기 모드, 용어집은 메모로 안내', () async {
    final r = await instantAi.translate('내일 회의 못 갈 것 같아요, 죄송해요', sampleCombos[0]);
    expect(r.isRewrite, isTrue);
    expect(r.note, contains('같은 언어'));
    expect(r.note, contains('총회, 집행부'));
  });

  test('mock에 준비되지 않은 문장은 오류로 알려 준다', () async {
    expect(
      instantAi.translate('오늘 날씨 어때?', sampleCombos[0]),
      throwsA(isA<PresetNotFound>()),
    );
  });

  test('중국어로 입력하면 설명도 중국어로 한 줄 더 보여 준다 (사용자 B 리뷰 반영)', () async {
    final zh = await instantAi.translate(meetingZh, fourCombos[1]);
    expect(zh.note, contains('中文说明'));
    final ko = await instantAi.translate('내일 회의 못 갈 것 같아요, 죄송해요', sampleCombos[0]);
    expect(ko.note, isNot(contains('中文说明')));
  });

  test('한 단어만 겹치는 다른 문장에는 엉뚱한 답 대신 예문을 안내한다 (실기기에서 찾음)', () async {
    expect(
      instantAi.translate('请你发一下通知谢谢', sampleCombos[0]),
      throwsA(isA<PresetNotFound>()),
    );
  });

  testWidgets('변환 → 결과 카드 → 기록에 저장하면 POST /history가 불린다', (tester) async {
    final repo = FakeRepository(seed: sampleCombos);
    await tester.pumpWidget(AppRoot(repository: repo, translator: instantAi));
    await tester.pumpAndSettle();

    await tester.tap(find.text('FSU 단톡방'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, meetingZh));
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-translate')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('result-text')), findsOneWidget);
    expect(find.textContaining('AI 생성 예시'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('btn-save-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn-save-history')));
    await tester.pumpAndSettle();

    expect(repo.history.single.input, meetingZh);
    expect(find.text('저장됨'), findsOneWidget);
  });

  testWidgets('비교 화면: 한 문장을 고정한 3장으로 한 번에 바꾼다', (tester) async {
    await tester.pumpWidget(
      AppRoot(repository: FakeRepository(seed: fourCombos), translator: instantAi),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chip-pinned')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-compare-input')), meetingZh);
    await tester.tap(find.byKey(const Key('btn-compare')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('result-text')), findsNWidgets(3));
  });

  testWidgets('기록 화면: 저장한 기록을 최근순으로 보여 준다', (tester) async {
    final repo = FakeRepository(
      seed: sampleCombos,
      history: [
        HistoryEntry(
          id: '1',
          comboLabel: '수업 메일 · 교수님 · 한국어 · 아주 격식',
          input: meetingZh,
          output: '교수님, 안녕하세요.',
          createdAt: DateTime(2026, 12, 22, 14, 5),
        ),
      ],
    );
    await tester.pumpWidget(AppRoot(repository: repo, translator: instantAi));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 기록'));
    await tester.pumpAndSettle();

    expect(find.text('교수님, 안녕하세요.'), findsOneWidget);
  });

  test('Combo JSON: 서버 숫자 id · 빠진 칸 · 틀린 언어 처리', () {
    final ok = Combo.fromJson({
      'id': 7,
      'scene': 'FSU 단톡방',
      'relation': '후배',
      'lang': 'ko',
      'formality': 9,
    });
    expect(ok!.id, '7');
    expect(ok.formality, 4); // 0~4 밖이면 끝값으로
    expect(ok.pinned, isFalse);
    expect(Combo.fromJson({'id': 1, 'scene': 'x', 'relation': 'y', 'lang': 'fr'}), isNull);
  });
}
