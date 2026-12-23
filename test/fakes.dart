// 가짜 Repository — 서버 없이 테스트하기 위해 메모리 목록으로 흉내 낸다.
import 'package:final_starter/data/codeswitch_repository.dart';
import 'package:final_starter/data/translation_service.dart';
import 'package:final_starter/models/combo.dart';
import 'package:final_starter/models/translation.dart';

class FakeRepository implements CodeSwitchRepository {
  FakeRepository({
    List<Combo>? seed,
    List<HistoryEntry>? history,
    this.fail = false,
  }) : combos = [...?seed],
       history = [...?history];

  final List<Combo> combos;
  final List<HistoryEntry> history;
  final bool fail; // true면 GET이 실패한다 (오류 상태 테스트)
  final List<Combo> created = [];
  final List<Combo> updated = [];
  int _nextId = 100;

  @override
  Future<List<Combo>> fetchCombos() async {
    if (fail) throw Exception('가짜 서버 오류');
    return List.of(combos);
  }

  @override
  Future<Combo> createCombo(Combo draft) async {
    final saved = Combo(
      id: '${_nextId++}',
      scene: draft.scene,
      relation: draft.relation,
      lang: draft.lang,
      formality: draft.formality,
      glossary: draft.glossary,
      pinned: draft.pinned,
    );
    combos.add(saved);
    created.add(saved);
    return saved;
  }

  @override
  Future<Combo> updateCombo(Combo combo) async {
    final i = combos.indexWhere((c) => c.id == combo.id);
    combos[i] = combo;
    updated.add(combo);
    return combo;
  }

  @override
  Future<List<HistoryEntry>> fetchHistory() async {
    if (fail) throw Exception('가짜 서버 오류');
    return history.reversed.toList();
  }

  @override
  Future<HistoryEntry> addHistory(HistoryEntry entry) async {
    final saved = HistoryEntry(
      id: '${_nextId++}',
      comboLabel: entry.comboLabel,
      input: entry.input,
      output: entry.output,
      createdAt: entry.createdAt,
    );
    history.add(saved);
    return saved;
  }
}

/// 테스트용 AI: 기다리지 않는 mock
const instantAi = MockTranslationService(delay: Duration.zero);

const sampleCombos = [
  Combo(
    id: '1',
    scene: 'FSU 단톡방',
    relation: '후배',
    lang: 'ko',
    formality: 0,
    glossary: '총회, 집행부',
    pinned: true,
  ),
  Combo(id: '2', scene: '수업 메일', relation: '교수님', lang: 'ko', formality: 4),
];

/// 고정 3장 + 고정 안 한 1장 (비교 · 고정 한도 테스트)
const fourCombos = [
  Combo(id: '1', scene: 'FSU 단톡방', relation: '후배', lang: 'ko', formality: 0, pinned: true),
  Combo(id: '2', scene: '수업 메일', relation: '교수님', lang: 'ko', formality: 4, pinned: true),
  Combo(id: '3', scene: '클라이언트 Slack', relation: '클라이언트', lang: 'en', formality: 3, pinned: true),
  Combo(id: '4', scene: '위챗 친구 단톡', relation: '친구', lang: 'zh', formality: 0),
];
