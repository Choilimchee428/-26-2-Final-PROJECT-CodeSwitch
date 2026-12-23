// 변환 결과 카드 — 화면 2(변환) · 화면 4(비교)에서 같이 쓴다.
// 결과 문장 + 문화 메모(왜 이렇게 말하나) + 다른 말투 + 복사 · 기록에 저장
// AI가 만든 문장이므로 카드 아래에 "AI 생성" 표시를 항상 붙인다 (가이드 6장)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/translation.dart';

/// StatefulWidget: "기록에 저장" 버튼의 저장 중 · 저장됨 상태를 이 카드 안에서만 쓴다.
class TranslationResultCard extends StatefulWidget {
  const TranslationResultCard({
    super.key,
    required this.result,
    this.title,
    this.onSave,
  });

  final TranslationResult result;
  final String? title; // 비교 화면에서 어느 조합의 결과인지 보여 준다
  final Future<void> Function()? onSave; // null이면 저장 버튼을 숨긴다

  @override
  State<TranslationResultCard> createState() => _TranslationResultCardState();
}

class _TranslationResultCardState extends State<TranslationResultCard> {
  bool _saving = false;
  bool _saved = false;

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: widget.result.text));
    messenger.showSnackBar(const SnackBar(content: Text('복사했어요. 이제 보내면 됩니다.')));
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await widget.onSave!(); // await: 서버(POST /history)가 저장을 끝낼 때까지 기다린다
      if (!mounted) return;
      setState(() => _saved = true);
      messenger.showSnackBar(const SnackBar(content: Text('기록에 저장했어요.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('저장하지 못했습니다: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.title != null) ...[
              Text(widget.title!, style: text.titleSmall),
              const SizedBox(height: 8),
            ],
            if (r.isRewrite) ...[
              Text(
                '같은 언어 · 말투 다듬기',
                style: text.labelMedium?.copyWith(color: colors.primary),
              ),
              const SizedBox(height: 4),
            ],
            SelectableText(
              r.text,
              key: const Key('result-text'),
              style: text.bodyLarge,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 18, color: colors.tertiary),
                const SizedBox(width: 8),
                Expanded(child: Text('왜 이렇게 말하나 · ${r.note}')),
              ],
            ),
            if (r.alternatives.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('다른 말투', style: text.labelLarge),
              for (final a in r.alternatives)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('· $a'),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy),
                  label: const Text('복사'),
                ),
                if (widget.onSave != null)
                  TextButton.icon(
                    key: const Key('btn-save-history'),
                    onPressed: (_saving || _saved) ? null : _save,
                    icon: Icon(_saved ? Icons.check : Icons.bookmark_add_outlined),
                    label: Text(
                      _saved ? '저장됨' : (_saving ? '저장 중…' : '기록에 저장'),
                    ),
                  ),
              ],
            ),
            Text(
              r.isPreset
                  ? 'AI 생성 예시 · 실제 AI가 아니라 미리 준비한 답입니다'
                  : 'AI 생성 결과 · 보내기 전에 한 번 확인하세요',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
