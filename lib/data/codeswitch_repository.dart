// Repository — json-server와 이야기하는 곳은 여기뿐이다. 화면은 이 파일을 모른다.
// 테스트에서는 FakeRepository(test/fakes.dart)로, 데모 사이트에서는 MemoryRepository로 바꿔 끼운다.
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/combo.dart';
import '../models/translation.dart';

/// 화면·ViewModel이 기대하는 약속(인터페이스). 구현은 바꿔 끼울 수 있다.
abstract class CodeSwitchRepository {
  Future<List<Combo>> fetchCombos(); // GET   /combos
  Future<Combo> createCombo(Combo draft); // POST  /combos
  Future<Combo> updateCombo(Combo combo); // PATCH /combos/{id}
  Future<List<HistoryEntry>> fetchHistory(); // GET   /history
  Future<HistoryEntry> addHistory(HistoryEntry entry); // POST /history
}

/// json-server(GET · POST · PATCH)를 쓰는 실제 구현
class HttpCodeSwitchRepository implements CodeSwitchRepository {
  final _client = http.Client();
  static const _timeout = Duration(seconds: 5);
  static const _json = {'Content-Type': 'application/json; charset=utf-8'};

  Uri _uri(String path) => Uri.parse('$apiBase/$path');

  /// GET /combos — await로 응답을 기다린 뒤 JSON → Combo 목록
  @override
  Future<List<Combo>> fetchCombos() async {
    final list = await _getList('combos');
    // 형식이 틀린 항목(null)은 빼고 목록을 만든다
    final combos = <Combo>[];
    for (final item in list) {
      final combo = Combo.fromJson(item);
      if (combo != null) combos.add(combo);
    }
    return combos;
  }

  /// POST /combos — 새 조합 카드 쓰기 (json-server가 id를 붙여 돌려준다)
  @override
  Future<Combo> createCombo(Combo draft) async {
    final res = await _client
        .post(_uri('combos'), headers: _json, body: jsonEncode(draft.toJson()))
        .timeout(_timeout);
    final combo = Combo.fromJson(_decode(res));
    if (combo == null) throw const FormatException('응답 형식이 다릅니다');
    return combo;
  }

  /// PATCH /combos/{id} — 수정 · 고정(pinned) 바꾸기
  @override
  Future<Combo> updateCombo(Combo combo) async {
    final res = await _client
        .patch(
          _uri('combos/${combo.id}'),
          headers: _json,
          body: jsonEncode(combo.toJson()),
        )
        .timeout(_timeout);
    final saved = Combo.fromJson(_decode(res));
    if (saved == null) throw const FormatException('응답 형식이 다릅니다');
    return saved;
  }

  /// GET /history?_sort=createdAt&_order=desc — 최근 기록이 위로 (json-server 0.17 정렬 옵션)
  @override
  Future<List<HistoryEntry>> fetchHistory() async {
    final list = await _getList('history?_sort=createdAt&_order=desc');
    final entries = <HistoryEntry>[];
    for (final item in list) {
      final entry = HistoryEntry.fromJson(item);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  /// POST /history — 사용자가 "기록에 저장"을 눌렀을 때만 부른다
  @override
  Future<HistoryEntry> addHistory(HistoryEntry entry) async {
    final res = await _client
        .post(_uri('history'), headers: _json, body: jsonEncode(entry.toJson()))
        .timeout(_timeout);
    final saved = HistoryEntry.fromJson(_decode(res));
    if (saved == null) throw const FormatException('응답 형식이 다릅니다');
    return saved;
  }

  Future<List<Object?>> _getList(String path) async {
    final res = await _client.get(_uri(path)).timeout(_timeout);
    final decoded = _decode(res);
    if (decoded is! List) throw const FormatException('배열이 아닙니다');
    return decoded;
  }

  /// 상태 코드 확인 + 한글이 깨지지 않도록 bytes를 UTF-8로 직접 디코딩
  Object? _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw http.ClientException('HTTP ${res.statusCode}', res.request?.url);
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }
}
