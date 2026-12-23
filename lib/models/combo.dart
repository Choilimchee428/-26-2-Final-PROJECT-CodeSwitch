// 데이터 모양 — server/db.json의 "combos" 한 항목 = 조합 카드 하나.
// 조합 카드 = 장면(scene) × 관계(relation) × 말할 언어(lang) × 말투 레벨(formality)
// 예) FSU 단톡방 × 후배 × 한국어 × 아주 편하게(반말)

class Combo {
  const Combo({
    required this.id,
    required this.scene,
    required this.relation,
    required this.lang,
    this.formality = 2,
    this.glossary = '',
    this.pinned = false,
  });

  /// json-server 0.17은 숫자 id, 1.x는 문자 id를 만든다 → 둘 다 받도록 문자열로 보관
  final String id;
  final String scene; // 장면: 직접 이름 붙인다 (DIY)
  final String relation; // 관계: comboRelations 중 하나
  final String lang; // 결과 언어 코드: ko · en · zh
  final int formality; // 0(아주 편하게) ~ 4(아주 격식)
  final String glossary; // 이 장면에서만 쓰는 말 (쉼표로 구분, 번역하지 않고 그대로 둔다)
  final bool pinned; // 고정한 카드 = 화면 4 "한 문장 비교"에 나온다

  /// 서버 JSON(Map) → Combo. 형식이 틀린 항목은 null을 돌려준다 (앱을 멈추지 않게).
  static Combo? fromJson(Object? json) {
    // 1) Map이 아니거나 꼭 필요한 칸(id · scene · relation · lang)이 없으면 버린다
    if (json is! Map) return null;
    final id = json['id'];
    final scene = json['scene'];
    final relation = json['relation'];
    final lang = json['lang'];
    if (id == null || scene is! String || relation is! String) return null;
    if (lang is! String || !comboLanguages.containsKey(lang)) return null;

    // 2) 있어도 되고 없어도 되는 칸은 기본값을 쓴다
    final formality = json['formality'];
    final glossary = json['glossary'];
    final pinned = json['pinned'];
    final level = formality is num ? formality.toInt() : 2;
    return Combo(
      id: '$id', // 숫자 id(0.17) · 문자 id(1.x) 모두 문자열로
      scene: scene,
      relation: relation,
      lang: lang,
      formality: level < 0 ? 0 : (level > 4 ? 4 : level), // 0~4 밖이면 끝값으로
      glossary: glossary is String ? glossary : '',
      pinned: pinned == true,
    );
  }

  /// 서버로 보낼 JSON (id는 json-server가 정하므로 넣지 않는다)
  Map<String, Object?> toJson() => {
    'scene': scene,
    'relation': relation,
    'lang': lang,
    'formality': formality,
    'glossary': glossary,
    'pinned': pinned,
  };

  /// 불변 객체 — 바꿀 때는 복사본을 만든다 (14주 copyWith)
  Combo copyWith({
    String? scene,
    String? relation,
    String? lang,
    int? formality,
    String? glossary,
    bool? pinned,
  }) {
    return Combo(
      id: id,
      scene: scene ?? this.scene,
      relation: relation ?? this.relation,
      lang: lang ?? this.lang,
      formality: formality ?? this.formality,
      glossary: glossary ?? this.glossary,
      pinned: pinned ?? this.pinned,
    );
  }

  /// 화면에 보이는 한 줄 요약. 예) "후배 · 한국어 · 아주 편하게"
  String get summary =>
      '$relation · ${comboLanguages[lang]} · ${formalityLabels[formality]}';

  /// 용어집을 쉼표로 나눈 목록 (빈 칸은 뺀다)
  List<String> get glossaryTerms => [
    for (final t in glossary.split(','))
      if (t.trim().isNotEmpty) t.trim(),
  ];
}

/// 관계 목록 (폼의 드롭다운 · 목록 아이콘에서 같이 쓴다)
const comboRelations = ['친구', '후배', '동기', '선배', '교수님', '클라이언트', '기타'];

/// 결과 언어 — 데모는 내가 직접 자연스러운지 확인할 수 있는 3개 언어만
const comboLanguages = {'ko': '한국어', 'en': 'English', 'zh': '中文'};

/// 말투 레벨 0~4 (폼의 슬라이더 · 목록 요약에서 같이 쓴다)
const formalityLabels = ['아주 편하게', '편하게', '보통', '정중하게', '아주 격식'];
