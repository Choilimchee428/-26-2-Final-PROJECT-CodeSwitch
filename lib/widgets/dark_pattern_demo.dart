// 다크패턴 예시 — 학습용 1개만. 기본은 꺼짐(☰ → 다크패턴 예시 보기).
// 유형: "미리 체크된 선택" — 사용자가 고르지 않았는데 동의한 상태로 시작한다.
// CodeSwitch에서 가장 위험한 자리: 사용자가 입력하는 문장에는 교수님 메일, 회사 Slack처럼
// 남에게 보여 주면 안 되는 내용이 들어 있다. 그 문장을 "AI 학습에 쓰겠다"는 동의를 몰래 받는 설계다.
// 체크 값은 어디에도 저장 · 전송하지 않는다(실제 수집 없음).
import 'package:flutter/material.dart';

class DarkPatternDemo extends StatefulWidget {
  const DarkPatternDemo({super.key});

  @override
  State<DarkPatternDemo> createState() => _DarkPatternDemoState();
}

class _DarkPatternDemoState extends State<DarkPatternDemo> {
  bool _darkChecked = true; // ← 다크패턴: 처음부터 체크
  bool _honestChecked = false; // ← 정직한 버전: 처음엔 비어 있음

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    final dark = _ExampleCard(
      badge: '다크패턴 예시',
      badgeColor: Colors.red.shade700,
      example: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: _darkChecked,
        onChanged: (v) => setState(() => _darkChecked = v ?? false),
        // 작은 회색 글씨 + 무엇에 동의하는지 흐림
        title: Text(
          '서비스 품질 향상 및 제휴사 AI 학습을 위한 입력 데이터 활용에 동의합니다',
          style: small?.copyWith(color: Colors.grey),
        ),
      ),
      why: '미리 체크돼 있어 그냥 저장하면 내가 쓴 문장(교수님 메일, 회사 Slack)을 '
          '남의 AI 학습에 내준 셈이 됩니다. 글씨도 작고 흐리고, 무엇이 어디로 가는지 말하지 않습니다.',
    );
    final honest = _ExampleCard(
      badge: '정직한 버전',
      badgeColor: Colors.green.shade700,
      example: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: _honestChecked,
        onChanged: (v) => setState(() => _honestChecked = v ?? false),
        title: const Text('(선택) 이 카드로 바꾼 결과를 기록에 자동 저장'),
        subtitle: const Text('내 json-server에만 저장 · AI 학습에 쓰지 않음 · 기록 화면에서 확인'),
      ),
      why: '비어 있는 채로 시작하고, 무엇이 어디에 저장되는지와 쓰지 않는 곳까지 같은 크기로 말합니다. '
          '실제 앱은 이보다 더 보수적으로, 결과마다 "기록에 저장"을 직접 누를 때만 저장합니다.',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '다크패턴 비교 (학습용 · 저장/전송 안 함)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        // 나쁜 예 → 정직한 예 순서로 위아래에 놓고 비교한다
        dark,
        const SizedBox(height: 12),
        honest,
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({
    required this.badge,
    required this.badgeColor,
    required this.example,
    required this.why,
  });

  final String badge;
  final Color badgeColor;
  final Widget example;
  final String why;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: badgeColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(badge, style: const TextStyle(color: Colors.white)),
            ),
            example,
            Text(why, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
