// 화면 2 — 변환: 고른 조합 카드(장면 × 관계 × 언어 × 말투)로 문장을 바꾼다.
//   · 목록과 같은 ComboViewModel을 본다 (고정 상태 공유) + Hero 전환
//   · AI 변환은 Future → FutureBuilder로 로딩 · 오류 · 빈(아직 안 누름) · 데이터 4상태
//   · "기록에 저장"을 누를 때만 POST /history
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/translation_service.dart';
import '../models/combo.dart';
import '../models/translation.dart';
import '../viewmodels/combo_view_model.dart';
import '../widgets/motion.dart';
import '../widgets/translation_result_card.dart';
import 'combo_form_screen.dart';
import 'combo_list_screen.dart';

/// StatefulWidget: 입력 중인 문장, 이번 변환의 Future, 수정 후 돌아온 카드처럼
/// 이 화면 안에서만 바뀌는 값을 가진다. (앱 전체가 같이 봐야 하는 고정은 Provider)
class TranslateScreen extends StatefulWidget {
  const TranslateScreen({super.key, required this.combo});

  final Combo combo;

  @override
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  late Combo _combo = widget.combo;
  final _input = TextEditingController();
  Future<TranslationResult>? _result; // null = 아직 변환하지 않음
  String _sentInput = ''; // 이번 결과를 만든 입력 (기록에 저장할 때 쓴다)

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _translate() {
    final text = _input.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('바꿀 문장을 입력하세요.')));
      return;
    }
    FocusScope.of(context).unfocus();
    // Future는 버튼을 누를 때 한 번만 만든다 (build 안에서 만들면 다시 그릴 때마다 또 요청)
    setState(() {
      _sentInput = text;
      _result = context.read<ComboViewModel>().translate(text, _combo);
    });
  }

  Future<void> _edit() async {
    // await: 폼 화면이 닫히며 돌려준 값(저장된 Combo)을 기다린다
    final saved = await Navigator.of(
      context,
    ).push<Combo>(motionRoute(context, ComboFormScreen(initial: _combo)));
    if (saved != null && mounted) {
      setState(() {
        _combo = saved;
        _result = null; // 말투가 바뀌었으니 이전 결과는 지운다
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComboViewModel>();
    final pinned = vm.isPinned(_combo.id);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_combo.scene),
        actions: [
          IconButton(
            tooltip: '카드 수정',
            icon: const Icon(Icons.edit),
            onPressed: _edit,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              // 왜 움직이나: 목록에서 누른 그 카드가 이 화면이 됐다는 맥락을 잇는다.
              // (Reduce Motion이면 motionRoute의 전환 시간이 0이라 날아가지 않고 바로 바뀐다)
              Hero(
                tag: 'combo-icon-${_combo.id}',
                child: CircleAvatar(
                  radius: 32,
                  child: Icon(relationIcon(_combo.relation), size: 32),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_combo.scene, style: text.titleLarge),
                    Text(_combo.summary),
                    if (_combo.glossaryTerms.isNotEmpty)
                      Text(
                        '용어집: ${_combo.glossaryTerms.join(', ')}',
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
              IconButton(
                // 여기서 누르면 목록의 핀 · 상단 숫자 · 비교 화면이 같이 바뀐다
                tooltip: pinned ? '고정 해제' : '비교에 고정',
                icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
                onPressed: () => togglePinWithFeedback(context, _combo),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('field-input'),
            controller: _input,
            minLines: 2,
            maxLines: 4,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: '보내려는 문장 (아무 언어나)',
              hintText: '예: 明天的会我可能去不了，抱歉',
              border: OutlineInputBorder(),
            ),
          ),
          // 예문 칩: 발표 · 데모에서 한 번에 입력 (mock은 이 문장들만 준비되어 있다)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final s in demoSentences)
                ActionChip(
                  label: Text(s, overflow: TextOverflow.ellipsis),
                  onPressed: () => setState(() => _input.text = s),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('btn-translate'),
            onPressed: _translate,
            icon: const Icon(Icons.auto_awesome),
            label: Text('${comboLanguages[_combo.lang]} · ${_combo.relation} 말투로 바꾸기'),
          ),
          const SizedBox(height: 16),
          _buildResult(vm),
        ],
      ),
    );
  }

  /// AI 변환 결과의 4상태
  Widget _buildResult(ComboViewModel vm) {
    // ③ 빈: 아직 변환하지 않음 → 무엇을 하면 되는지 안내
    if (_result == null) {
      return const Text('문장을 입력하고 바꾸기를 누르면, 이 카드의 말투로 바꾼 문장과 문화 메모가 나옵니다.');
    }
    return FutureBuilder<TranslationResult>(
      future: _result,
      builder: (context, snap) {
        // ① 로딩
        if (snap.connectionState != ConnectionState.done) {
          return const Row(
            children: [
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('AI가 말투를 고르는 중…'),
            ],
          );
        }
        // ② 오류: 원문은 입력칸에 그대로 남아 있으니 다시 시도할 수 있다
        if (snap.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.error_outline),
              title: const Text('바꾸지 못했습니다'),
              subtitle: Text('${snap.error}'),
              trailing: TextButton(
                onPressed: _translate,
                child: const Text('다시 시도'),
              ),
            ),
          );
        }
        // ④ 데이터
        final result = snap.data!;
        return TranslationResultCard(
          key: ObjectKey(result), // 새 결과면 "저장됨" 상태도 새로 시작
          result: result,
          onSave: () => vm.saveHistory(_combo, _sentInput, result),
        );
      },
    );
  }
}
