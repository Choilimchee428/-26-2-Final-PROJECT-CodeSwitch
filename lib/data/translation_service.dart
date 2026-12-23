// AI 변환 — 화면은 TranslationService 약속만 안다. 구현은 바꿔 끼운다.
//   MockTranslationService : 기본. 실제 AI 없이 미리 준비한 답을 로딩 뒤 보여 준다 (가이드 3장 허용)
//   HttpTranslationService : --dart-define=AI_ENDPOINT=... 를 주면 내 AI 프록시 서버를 부른다
//                            (API 키는 앱·저장소에 넣지 않고 프록시 서버 환경변수에만 둔다)
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/combo.dart';
import '../models/translation.dart';

abstract class TranslationService {
  /// 입력 문장을 이 조합 카드(장면 × 관계 × 언어 × 말투)에 맞게 바꾼다
  Future<TranslationResult> translate(String input, Combo combo);
}

/// 입력 문장의 언어를 글자로 어림한다: 한글 → ko, 한자 → zh, 그 밖 → en
/// 결과 언어와 같으면 "같은 언어 말투 다듬기" 모드가 된다 (모드 버튼을 따로 두지 않는다)
String detectLang(String text) {
  if (RegExp(r'[가-힣]').hasMatch(text)) return 'ko';
  if (RegExp(r'[一-鿿]').hasMatch(text)) return 'zh';
  return 'en';
}

/// 발표·테스트용 예문 칩 (mock은 이 두 가지 뜻의 문장만 바꿀 수 있다)
const demoSentences = [
  '明天的会我可能去不了，抱歉',
  '내일 회의 못 갈 것 같아요, 죄송해요',
  'Thanks so much for your help today!',
];

/// mock에 준비된 문장이 아닐 때 — 화면은 오류 상태로 보여 주고 예문을 안내한다
class PresetNotFound implements Exception {
  const PresetNotFound();

  @override
  String toString() =>
      'mock에는 준비된 예문만 있어요. 아래 예문 칩을 눌러 보세요. (실제 AI를 연결하면 어떤 문장이든 바꿉니다)';
}

/// 입력 언어로 쓴 설명 한 줄 (리뷰 반영). 한국어 입력이면 쓰지 않는다.
String noteInInputLang(String inputLang, Combo combo) {
  final f = combo.formality < 0 ? 0 : (combo.formality > 4 ? 4 : combo.formality);
  if (inputLang == 'zh') {
    final why = f <= 1
        ? '关系亲近，用平语、短句更自然。'
        : f == 2
        ? '客气但不生硬，适合一般场合。'
        : '用完整的称呼、问候和收尾，显得有礼貌。';
    return '中文说明：这是对${_relationZh[combo.relation] ?? '对方'}说的「${_formalityZh[f]}」'
        '${_langZh[combo.lang] ?? ''}。$why';
  }
  final why = f <= 1
      ? 'Short, friendly wording fits a close relationship.'
      : f == 2
      ? 'Polite but relaxed, fine for most situations.'
      : 'A full greeting, explanation and closing keep it respectful.';
  return 'In English: a ${_formalityEn[f]} ${_langEn[combo.lang] ?? ''} message '
      'for ${_relationEn[combo.relation] ?? 'the other person'}. $why';
}

const _relationZh = {
  '친구': '朋友', '후배': '后辈', '동기': '同届同学', '선배': '前辈',
  '교수님': '教授', '클라이언트': '客户', '기타': '对方',
};
const _relationEn = {
  '친구': 'a friend', '후배': 'a junior', '동기': 'a classmate', '선배': 'a senior',
  '교수님': 'a professor', '클라이언트': 'a client', '기타': 'the other person',
};
const _formalityZh = ['非常随意', '随意', '普通', '礼貌', '非常正式'];
const _formalityEn = ['very casual', 'casual', 'neutral', 'polite', 'very formal'];
const _langZh = {'ko': '韩语', 'en': '英语', 'zh': '中文'};
const _langEn = {'ko': 'Korean', 'en': 'English', 'zh': 'Chinese'};

// ─────────────────────────── mock ───────────────────────────

class MockTranslationService implements TranslationService {
  const MockTranslationService({this.delay = aiMockDelay});

  final Duration delay; // 진짜 AI처럼 기다리는 시간 (테스트에서는 0)

  @override
  Future<TranslationResult> translate(String input, Combo combo) async {
    await Future<void>.delayed(delay);
    final topic = _topicOf(input);
    if (topic == null) throw const PresetNotFound();

    // 조합 카드의 말투 레벨 → 세 단계로 묶는다
    final band = combo.formality <= 1
        ? 'casual'
        : combo.formality == 2
        ? 'polite'
        : 'formal';
    // 격식 단계에서 교수님 · 클라이언트에게는 전용 문장(호칭 · 대안 제시)을 쓴다
    final lines = _presets[topic]!;
    var key = '${combo.lang}-$band';
    if (band == 'formal' && combo.relation == '교수님') key = '${combo.lang}-professor';
    if (band == 'formal' && combo.relation == '클라이언트') key = '${combo.lang}-client';
    final line = lines[key] ?? lines['${combo.lang}-$band']!;

    // 문화 메모 = 미리 준비한 설명 + 같은 언어 모드 안내 + 용어집 안내
    final isRewrite = detectLang(input) == combo.lang;
    final terms = combo.glossaryTerms;
    final note = [
      if (isRewrite) '같은 언어라서 번역 대신 말투만 바꿨어요.',
      line.note,
      if (terms.isNotEmpty) '이 장면의 용어(${terms.join(', ')})는 바꾸지 않고 그대로 둡니다.',
    ].join(' ');

    // 리뷰 반영 (12/23, 사용자 B): 입력한 사람이 한국어 설명을 못 읽을 수 있어서
    // 입력 언어(중국어 · 영어)로 설명 한 줄을 더 붙인다
    final inputLang = detectLang(input);
    final helper = inputLang == 'ko' ? null : noteInInputLang(inputLang, combo);

    return TranslationResult(
      text: line.text,
      note: helper == null ? note : '$note\n$helper',
      alternatives: line.alternatives,
      isRewrite: isRewrite,
      isPreset: true,
    );
  }

  /// 문장의 뜻을 고른다 (mock 전용). 주제어와 의도어가 함께 있어야 준비된 답을 쓴다.
  /// 실기기 확인에서 "请你发一下通知谢谢"처럼 '谢'만 겹치는 문장에
  /// 엉뚱한 감사 답이 나와서, 한 단어만 겹치면 예문 안내(PresetNotFound)로 보낸다.
  static String? _topicOf(String input) {
    final s = input.toLowerCase();
    bool any(List<String> words) => words.any((w) => s.contains(w));
    if (any(['회의', '会', 'meeting']) &&
        any(['못', '불참', '不了', '去不', '不能', "can't", 'can’t', 'cannot', "won't", 'won’t', 'unable', 'miss'])) {
      return 'meeting';
    }
    if (any(['고마', '감사', '谢', 'thank']) &&
        any(['도와', '도움', '덕분', '帮', 'help'])) {
      return 'thanks';
    }
    return null;
  }
}

class _Line {
  const _Line(this.text, this.note, [this.alternatives = const []]);

  final String text;
  final String note;
  final List<String> alternatives;
}

/// 미리 준비한 답 — 뜻(topic) → "언어-단계" → 문장 · 문화 메모 · 다른 후보
/// 한국어 · 영어 · 중국어는 내가 직접 자연스러운지 확인한 문장만 넣는다.
const _presets = <String, Map<String, _Line>>{
  'meeting': {
    'ko-casual': _Line(
      '나 내일 회의 못 갈 것 같아ㅠ 미안! 정리된 거 있으면 단톡에 올려 줘🙏',
      '후배·친구에게는 반말이 자연스러워요. "ㅠ"와 부탁 한마디로 미안함을 가볍게 전합니다.',
      ['내일 회의 못 갈 듯ㅠㅠ 미안해!', '헉 나 내일 회의 참석 어려울 것 같아, 미안!'],
    ),
    'ko-polite': _Line(
      '내일 회의에 못 갈 것 같아요. 죄송해요! 회의 내용 공유해 주시면 꼭 확인할게요.',
      '해요체는 선배·동기에게 무난해요. 못 가는 대신 "확인하겠다"는 다음 행동을 붙이면 성의가 보여요.',
      ['내일 회의 참석이 어려울 것 같아요, 죄송합니다.', '죄송한데 내일 회의는 빠져야 할 것 같아요.'],
    ),
    'ko-formal': _Line(
      '내일 회의에 부득이하게 참석하기 어려울 것 같습니다. 미리 말씀드리지 못해 죄송합니다.',
      '격식체(-습니다)에 "부득이하게"를 더하면 사정이 있다는 뜻이 정중하게 전해집니다.',
      ['내일 회의에 참석하지 못할 것 같습니다. 양해 부탁드립니다.'],
    ),
    'ko-professor': _Line(
      '교수님, 안녕하세요. 수업을 듣고 있는 OOO입니다.\n'
          '내일 회의에 부득이하게 참석하기 어려울 것 같아 미리 말씀드립니다. 죄송합니다.\n'
          '회의 내용은 따로 확인하겠습니다. 감사합니다.\n'
          'OOO 드림',
      '교수님 메일은 호칭 → 인사 → 소속·이름 → 용건 → 사과 → 마무리 순서가 기본이에요. '
          '"못 가요"보다 "참석하기 어려울 것 같습니다"가 정중합니다. OOO에 이름을 넣으세요.',
      ['교수님, 내일 회의에 참석하지 못할 것 같습니다. 양해 부탁드립니다.'],
    ),
    'en-casual': _Line(
      "Hey, I probably can't make it to tomorrow's meeting, sorry! Can someone fill me in after?",
      '친한 사이 영어는 짧고 가볍게 써요. "fill me in"은 "나중에 알려 줘"라는 자연스러운 표현이에요.',
      ["Can't make it tomorrow, sorry! Catch me up later?"],
    ),
    'en-polite': _Line(
      "Sorry, I might not be able to make it to tomorrow's meeting. Could you share the notes afterward?",
      '사과 한 번, 부탁 한 번이면 충분해요. "Could you"로 부탁하면 부드럽습니다.',
      ["I'm afraid I can't join tomorrow's meeting. Could you send me the notes?"],
    ),
    'en-formal': _Line(
      "Unfortunately, I won't be able to attend tomorrow's meeting. My apologies, and I will follow up on the notes.",
      '격식 영어는 "Unfortunately"로 시작하고, 사과는 한 번만 짧게 합니다.',
    ),
    'en-client': _Line(
      "Hi [Name], unfortunately I won't be able to join tomorrow's meeting. Apologies for the short notice. "
          'Would Thursday afternoon work instead? Happy to sync async in the meantime.',
      '클라이언트 Slack은 짧게 쓰고, 사과는 한 번만 한 뒤 바로 대안 시간을 제안하세요. '
          '대안을 먼저 내면 책임감 있게 보입니다. [Name]에 상대 이름을 넣으세요.',
      ["Hi [Name], I can't make tomorrow's meeting. Could we move it to Thursday?"],
    ),
    'zh-casual': _Line(
      '明天的会我估计去不了😭 sorry！有啥重点记得群里跟我说一声～',
      '중국어 친구 단톡에서는 아주 편하게 말해도 돼요. "估计", "有啥"와 이모지가 사과를 가볍게 만들어 줍니다.',
      ['明天开会我去不了啦，抱歉抱歉！'],
    ),
    'zh-polite': _Line(
      '不好意思，明天的会我可能去不了，会议内容麻烦之后发我一下，谢谢！',
      '"不好意思"는 가벼운 사과로 무난해요. "麻烦…一下"는 부탁할 때 쓰는 정중한 표현입니다.',
    ),
    'zh-formal': _Line(
      '抱歉，明天的会议我可能无法参加。会议内容我会在会后及时跟进。',
      '격식 중국어는 "无法参加", "及时跟进"처럼 글말 표현을 씁니다.',
    ),
    'zh-professor': _Line(
      '老师您好，明天的会议我可能无法参加，非常抱歉。会议内容我会在会后及时跟进，谢谢老师理解。',
      '중국어에서는 교수님도 "老师"라고 부르고 "您"으로 높입니다. "谢谢老师理解"로 마무리하면 예의 바르게 끝나요.',
    ),
  },
  'thanks': {
    'ko-casual': _Line(
      '오늘 도와줘서 진짜 고마워! 다음에 내가 밥 살게😊',
      '반말에 "진짜"를 넣어 고마움을 크게 전해요. 보답 약속을 붙이면 한국어다운 마무리가 됩니다.',
      ['오늘 완전 고마웠어! 덕분에 살았다ㅎㅎ'],
    ),
    'ko-polite': _Line(
      '오늘 도와주셔서 정말 감사해요! 덕분에 잘 끝났어요.',
      '해요체에 "덕분에"를 붙이면 고마움이 가장 자연스럽게 전해져요.',
    ),
    'ko-formal': _Line(
      '오늘 도움 주셔서 진심으로 감사드립니다. 덕분에 잘 마무리할 수 있었습니다.',
      '"감사드립니다"와 "덕분에 ~할 수 있었습니다"로 상대의 도움을 높입니다.',
    ),
    'ko-professor': _Line(
      '교수님, 오늘 바쁘신 와중에 도와주셔서 진심으로 감사드립니다. 말씀해 주신 부분을 잘 반영하겠습니다.',
      '교수님께는 "바쁘신 와중에"로 시간을 내 주신 것에 감사하고, 다음 행동(반영하겠다)을 약속하면 좋아요.',
    ),
    'en-casual': _Line(
      'Thanks a ton for your help today! I owe you one 😊',
      '"I owe you one"은 "신세 졌다"는 친한 사이 표현이에요.',
    ),
    'en-polite': _Line(
      'Thank you so much for your help today. It really made a difference.',
      '"It really made a difference"로 도움이 실제로 효과가 있었다는 점을 짚어 줍니다.',
    ),
    'en-formal': _Line(
      'Thank you for your support today. I really appreciate your time.',
      '격식 영어에서는 상대의 시간(your time)에 감사하는 표현이 자주 쓰여요.',
    ),
    'en-client': _Line(
      "Hi [Name], thank you for your time today. Really appreciate the quick feedback. I'll share the updated version by Friday.",
      '클라이언트에게는 감사와 함께 다음 단계(언제 무엇을 보낼지)를 쓰면 신뢰가 생겨요.',
    ),
    'zh-casual': _Line(
      '今天真的谢啦！下次请你吃饭😆',
      '"谢啦"는 친구끼리 쓰는 가벼운 감사 표현이에요.',
    ),
    'zh-polite': _Line(
      '今天真的太感谢你了，帮了我大忙！',
      '"帮了我大忙"은 "큰 도움이 됐다"는 아주 자연스러운 표현이에요.',
    ),
    'zh-formal': _Line(
      '非常感谢您今天的帮助，辛苦了。',
      '"您"으로 높이고 "辛苦了"로 상대의 수고를 알아줍니다.',
    ),
    'zh-professor': _Line(
      '老师您好，非常感谢您今天百忙之中抽空指导，我会认真修改。',
      '"百忙之中抽空"는 "바쁘신 와중에 시간을 내 주셔서"라는 정중한 표현이에요.',
    ),
  },
};

// ─────────────────────────── 실제 AI (선택) ───────────────────────────

/// 내 AI 프록시 서버(예: Vercel 함수)를 부른다. 프록시가 OpenAI 등에 묻고
/// {"text": "...", "note": "...", "alternatives": ["..."]} 를 돌려준다고 약속한다.
class HttpTranslationService implements TranslationService {
  HttpTranslationService(this.endpoint);

  final String endpoint;
  final _client = http.Client();

  @override
  Future<TranslationResult> translate(String input, Combo combo) async {
    final res = await _client
        .post(
          Uri.parse(endpoint),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'input': input,
            'scene': combo.scene,
            'relation': combo.relation,
            'lang': combo.lang,
            'formality': formalityLabels[combo.formality],
            'glossary': combo.glossaryTerms,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw http.ClientException('AI 서버 오류 HTTP ${res.statusCode}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map) throw const FormatException('AI 응답 형식이 다릅니다');
    final text = data['text'];
    final note = data['note'];
    final alternatives = data['alternatives'];
    if (text is! String) throw const FormatException('AI 응답에 text가 없습니다');
    return TranslationResult(
      text: text,
      note: note is String ? note : '',
      alternatives: [
        if (alternatives is List)
          for (final a in alternatives)
            if (a is String) a,
      ],
      isRewrite: detectLang(input) == combo.lang,
    );
  }
}
