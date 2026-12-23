// ViewModel — 화면 여러 개가 같이 보는 상태(SSOT). 화면은 읽기만, 바꾸기는 여기 메서드로.
//   화면 1 목록 : combosFuture(4상태) · isPinned · pinnedCount
//   화면 2 변환 : isPinned · togglePinned → 목록 핀 · 개수, 화면 4 비교에도 바로 반영 (Provider 공유)
//   화면 3 폼   : save → 서버 쓰기(POST/PATCH) 후 load()로 목록 갱신
//   화면 4 비교 : pinnedCombos · translate
//   화면 5 기록 : fetchHistory · saveHistory
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../data/codeswitch_repository.dart';
import '../data/translation_service.dart';
import '../models/combo.dart';
import '../models/translation.dart';

/// 로딩·오류·빈 상태를 일부러 보기 위한 데모 스위치
enum DemoState {
  normal('정상'),
  slow('느리게(3초 로딩)'),
  error('오류 내기'),
  empty('빈 목록');

  const DemoState(this.label);
  final String label;

  static DemoState fromName(String name) => DemoState.values.firstWhere(
    (s) => s.name == name,
    orElse: () => DemoState.normal,
  );
}

class ComboViewModel extends ChangeNotifier {
  ComboViewModel(this._repo, this._translator, {DemoState? demoState})
    : _demoState = demoState ?? DemoState.fromName(demoStateFromDefine) {
    load();
  }

  final CodeSwitchRepository _repo;
  final TranslationService _translator;

  // ── 목록 (FutureBuilder가 이 Future 하나를 지켜본다) ──
  // 주의: build() 안에서 Future를 새로 만들면 다시 그릴 때마다 요청이 또 나간다.
  //       그래서 Future는 여기서 만들어 두고, 화면은 받아서 보기만 한다.
  late Future<List<Combo>> _combosFuture;
  Future<List<Combo>> get combosFuture => _combosFuture;

  /// 마지막으로 서버에서 읽은 목록 (화면 4 비교가 고정 카드를 고를 때 쓴다)
  List<Combo> _combos = const [];

  /// 서버에서 다시 읽기 (처음 · 다시 시도 · 저장 후)
  void load() {
    _combosFuture = _fetchWithDemo();
    notifyListeners();
  }

  Future<List<Combo>> _fetchWithDemo() async {
    switch (_demoState) {
      case DemoState.slow:
        await Future<void>.delayed(const Duration(seconds: 3));
      case DemoState.error:
        await Future<void>.delayed(const Duration(milliseconds: 300));
        throw Exception('데모: 일부러 낸 오류입니다 (☰ → 데모 상태 → 정상)');
      case DemoState.empty:
        return const [];
      case DemoState.normal:
        break;
    }
    final combos = await _repo.fetchCombos();
    // 서버에 저장된 고정(pinned) 값으로 공유 상태를 맞춘다
    _combos = combos;
    _pinned
      ..clear()
      ..addAll([
        for (final c in combos)
          if (c.pinned) c.id,
      ]);
    notifyListeners(); // 목록 위 핀 개수 · 화면 4가 새 값으로 다시 그려진다
    return combos;
  }

  // ── 데모 상태 ──
  DemoState _demoState;
  DemoState get demoState => _demoState;
  void setDemoState(DemoState s) {
    _demoState = s;
    load();
  }

  // ── 고정(pinned) — 서버에 PATCH로 저장하고, 화면 1 · 2 · 4가 같이 본다 ──
  static const maxPinned = 3; // 비교 화면에 한 번에 보기 좋은 수
  final Set<String> _pinned = {};
  bool isPinned(String id) => _pinned.contains(id);
  int get pinnedCount => _pinned.length;
  List<Combo> get pinnedCombos => [
    for (final c in _combos)
      if (_pinned.contains(c.id)) c,
  ];

  /// 고정 켜기/끄기: 화면에 먼저 반영하고(notify) → 서버에 PATCH → 실패하면 되돌린다.
  /// false를 돌려주면 이미 3장을 고정해서 더 고정할 수 없다는 뜻이다.
  Future<bool> togglePinned(Combo combo) async {
    final pin = !_pinned.contains(combo.id);
    if (pin && _pinned.length >= maxPinned) return false;
    _setPinned(combo.id, pin); // 이 한 줄로 목록 · 변환 · 비교 화면이 함께 다시 그려진다
    // 수정 화면에서 바뀌었을 수 있으니 목록에 있는 최신 카드를 기준으로 보낸다
    var current = combo;
    for (final c in _combos) {
      if (c.id == combo.id) current = c;
    }
    try {
      final saved = await _repo.updateCombo(current.copyWith(pinned: pin));
      _combos = [for (final c in _combos) c.id == saved.id ? saved : c];
    } catch (e) {
      _setPinned(combo.id, !pin); // 서버 저장 실패 → 원래대로
      rethrow;
    }
    return true;
  }

  void _setPinned(String id, bool pin) {
    if (pin) {
      _pinned.add(id);
    } else {
      _pinned.remove(id);
    }
    notifyListeners();
  }

  // ── 쓰기 (POST 새로 만들기 / PATCH 고치기) ──
  /// async/await: 서버 응답을 기다린 뒤 목록을 다시 읽는다.
  Future<Combo> save(Combo combo, {required bool isNew}) async {
    final saved = isNew
        ? await _repo.createCombo(combo)
        : await _repo.updateCombo(combo);
    load();
    return saved;
  }

  /// 같은 장면 · 관계 · 언어 조합이 이미 있는지 (폼 검증에서 쓴다)
  bool isDuplicate({
    required String scene,
    required String relation,
    required String lang,
    String? exceptId,
  }) {
    return _combos.any(
      (c) =>
          c.id != exceptId &&
          c.scene == scene &&
          c.relation == relation &&
          c.lang == lang,
    );
  }

  // ── AI 변환 ──
  Future<TranslationResult> translate(String input, Combo combo) =>
      _translator.translate(input.trim(), combo);

  // ── 기록 (화면 5) ──
  Future<List<HistoryEntry>> fetchHistory() => _repo.fetchHistory();

  /// 사용자가 "기록에 저장"을 눌렀을 때만 POST /history (자동으로 모으지 않는다)
  Future<HistoryEntry> saveHistory(
    Combo combo,
    String input,
    TranslationResult result,
  ) {
    return _repo.addHistory(
      HistoryEntry(
        id: '',
        comboLabel: '${combo.scene} · ${combo.summary}',
        input: input.trim(),
        output: result.text,
        createdAt: DateTime.now(),
      ),
    );
  }
}
