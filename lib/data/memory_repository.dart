// 메모리 Repository — 서버 없이 도는 데모 사이트(GitHub Pages)용.
// test/fakes.dart의 가짜와 같은 방식: List에 넣고 빼며 GET · POST · PATCH를 흉내 낸다.
// 수업 과제의 "json-server에서 읽고 쓰기"는 HttpCodeSwitchRepository로 한다. 이 파일은 데모 전용이다.
import '../models/combo.dart';
import '../models/translation.dart';
import 'codeswitch_repository.dart';

class MemoryRepository implements CodeSwitchRepository {
  MemoryRepository({List<Combo>? seed}) : _combos = [...(seed ?? demoCombos)];

  final List<Combo> _combos;
  final List<HistoryEntry> _history = [];
  int _nextId = 100;

  // 진짜 서버처럼 조금 기다린다 → 로딩 상태가 잠깐 보인다
  static const _latency = Duration(milliseconds: 400);

  @override
  Future<List<Combo>> fetchCombos() async {
    await Future<void>.delayed(_latency);
    return List.of(_combos); // 복사본을 준다 (화면이 원본을 직접 못 바꾸게)
  }

  @override
  Future<Combo> createCombo(Combo draft) async {
    await Future<void>.delayed(_latency);
    // 서버가 id를 붙여 주는 것처럼 여기서 붙인다
    final saved = Combo(
      id: '${_nextId++}',
      scene: draft.scene,
      relation: draft.relation,
      lang: draft.lang,
      formality: draft.formality,
      glossary: draft.glossary,
      pinned: draft.pinned,
    );
    _combos.add(saved);
    return saved;
  }

  @override
  Future<Combo> updateCombo(Combo combo) async {
    await Future<void>.delayed(_latency);
    final i = _combos.indexWhere((c) => c.id == combo.id);
    if (i < 0) throw Exception('id ${combo.id}인 조합이 없습니다');
    _combos[i] = combo;
    return combo;
  }

  @override
  Future<List<HistoryEntry>> fetchHistory() async {
    await Future<void>.delayed(_latency);
    return _history.reversed.toList(); // 최근 기록이 위로
  }

  @override
  Future<HistoryEntry> addHistory(HistoryEntry entry) async {
    await Future<void>.delayed(_latency);
    final saved = HistoryEntry(
      id: '${_nextId++}',
      comboLabel: entry.comboLabel,
      input: entry.input,
      output: entry.output,
      createdAt: entry.createdAt,
    );
    _history.add(saved);
    return saved;
  }
}

/// 처음 데이터 (server/db.seed.json과 같은 내용)
/// 발표 데모: 고정한 3장 = "한 문장 → 세 정체성"
const demoCombos = [
  Combo(
    id: '1',
    scene: 'FSU 단톡방',
    relation: '후배',
    lang: 'ko',
    formality: 0,
    glossary: '총회, 집행부',
    pinned: true,
  ),
  Combo(
    id: '2',
    scene: '수업 메일',
    relation: '교수님',
    lang: 'ko',
    formality: 4,
    pinned: true,
  ),
  Combo(
    id: '3',
    scene: 'FDE 클라이언트 Slack',
    relation: '클라이언트',
    lang: 'en',
    formality: 3,
    glossary: 'PoC, deploy',
    pinned: true,
  ),
  Combo(
    id: '4',
    scene: '위챗 친구 단톡',
    relation: '친구',
    lang: 'zh',
    formality: 0,
  ),
];
