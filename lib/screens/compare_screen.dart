// 화면 4 — 한 문장 비교: 한 번 입력하면 고정한 카드(최대 3장) 말투로 한꺼번에 바꾼다.
// "한 문장 → 세 정체성"이 CodeSwitch가 다른 번역기와 다른 점을 가장 빨리 보여 주는 화면이다.
//   · 고정 카드 목록은 ComboViewModel(Provider)에서 읽는다 → 목록 · 변환 화면에서 고정을 바꾸면 여기도 바뀐다
//   · Future.wait로 여러 변환을 동시에 기다리고, FutureBuilder로 4상태를 보여 준다
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/translation_service.dart';
import '../models/combo.dart';
import '../models/translation.dart';
import '../viewmodels/combo_view_model.dart';
import '../widgets/motion.dart';
import '../widgets/state_views.dart';
import '../widgets/translation_result_card.dart';

/// 카드 하나와 그 카드로 바꾼 결과
class ComparedResult {
  const ComparedResult(this.combo, this.result);

  final Combo combo;
  final TranslationResult result;
}

/// StatefulWidget: 입력 중인 문장과 이번 비교의 Future를 이 화면 안에서만 가진다.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _input = TextEditingController();
  Future<List<ComparedResult>>? _results; // null = 아직 비교하지 않음

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _compare() {
    final text = _input.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('바꿀 문장을 입력하세요.')));
      return;
    }
    final vm = context.read<ComboViewModel>();
    final combos = vm.pinnedCombos;
    if (combos.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      // 고정 카드마다 변환을 시작하고, 모두 끝날 때까지 한 번에 기다린다
      _results = Future.wait([
        for (final c in combos)
          vm.translate(text, c).then((r) => ComparedResult(c, r)),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComboViewModel>();
    final pinned = vm.pinnedCombos;

    return Scaffold(
      appBar: AppBar(title: const Text('한 문장 비교')),
      body: pinned.isEmpty
          // 빈 상태: 고정한 카드가 없으면 무엇을 하면 되는지 알려 준다
          ? const EmptyView(
              message: '비교할 카드가 없습니다.',
              hint: '목록에서 핀을 눌러 최대 3장까지 고정해 보세요.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('고정한 카드 ${pinned.length}장으로 한 번에 바꿉니다'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final c in pinned)
                      Chip(
                        avatar: Icon(relationIcon(c.relation), size: 18),
                        label: Text('${c.scene} · ${comboLanguages[c.lang]}'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('field-compare-input'),
                  controller: _input,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: '보내려는 문장 (아무 언어나)',
                    border: OutlineInputBorder(),
                  ),
                ),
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
                  key: const Key('btn-compare'),
                  onPressed: _compare,
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('한 번에 바꾸기'),
                ),
                const SizedBox(height: 16),
                if (_results == null)
                  const Text('한 문장을 넣으면 고정한 카드마다 다른 말투로 바꿔서 나란히 보여 줍니다.')
                else
                  FutureBuilder<List<ComparedResult>>(
                    future: _results,
                    builder: (context, snap) {
                      // ① 로딩
                      if (snap.connectionState != ConnectionState.done) {
                        return const LoadingView(label: 'AI가 카드마다 말투를 고르는 중…');
                      }
                      // ② 오류
                      if (snap.hasError) {
                        return ErrorView(
                          message: '${snap.error}',
                          onRetry: _compare,
                          showServerHint: false,
                        );
                      }
                      // ④ 데이터: 카드마다 결과 하나씩
                      return Column(
                        children: [
                          for (final item in snap.data!)
                            TranslationResultCard(
                              title: '${item.combo.scene} · ${item.combo.summary}',
                              result: item.result,
                            ),
                        ],
                      );
                    },
                  ),
              ],
            ),
    );
  }
}
