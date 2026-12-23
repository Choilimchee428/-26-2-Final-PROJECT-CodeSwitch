// 변환 결과와 기록 — 화면 2(변환) · 4(비교) · 5(기록)에서 같이 쓰는 데이터 모양

/// AI 변환 결과 한 개
class TranslationResult {
  const TranslationResult({
    required this.text,
    required this.note,
    this.alternatives = const [],
    this.isRewrite = false,
    this.isPreset = false,
  });

  final String text; // 바로 복사해서 보낼 문장
  final String note; // 문화 메모: 왜 이렇게 말하나
  final List<String> alternatives; // 다른 말투 후보
  final bool isRewrite; // 입력 언어 = 결과 언어 → 같은 언어 안에서 말투만 다듬기
  final bool isPreset; // true = 실제 AI가 아니라 미리 준비한 답 (화면에 표시)
}

/// server/db.json의 "history" 한 항목 — 사용자가 "기록에 저장"을 눌렀을 때만 POST
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.comboLabel,
    required this.input,
    required this.output,
    required this.createdAt,
  });

  final String id;
  final String comboLabel; // 예) "FSU 단톡방 · 후배 · 한국어 · 아주 편하게"
  final String input;
  final String output;
  final DateTime createdAt;

  static HistoryEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final comboLabel = json['comboLabel'];
    final input = json['input'];
    final output = json['output'];
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    if (id == null || comboLabel is! String) return null;
    if (input is! String || output is! String || createdAt == null) return null;
    return HistoryEntry(
      id: '$id',
      comboLabel: comboLabel,
      input: input,
      output: output,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
    'comboLabel': comboLabel,
    'input': input,
    'output': output,
    'createdAt': createdAt.toIso8601String(),
  };
}
