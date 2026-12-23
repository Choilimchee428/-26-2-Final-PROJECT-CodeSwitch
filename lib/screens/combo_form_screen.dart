// 화면 3 — 조합 카드 추가/수정 폼: Form + 입력 검증 → json-server POST(새로) / PATCH(수정) → 목록 갱신
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/combo.dart';
import '../viewmodels/combo_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/dark_pattern_demo.dart';

/// StatefulWidget: 입력 중인 글자 · 고른 값 · 저장 중 여부처럼 이 화면 안에서 바뀌는 값을 가진다.
class ComboFormScreen extends StatefulWidget {
  const ComboFormScreen({super.key, this.initial});

  /// null이면 새로 추가(POST), 있으면 수정(PATCH)
  final Combo? initial;

  @override
  State<ComboFormScreen> createState() => _ComboFormScreenState();
}

class _ComboFormScreenState extends State<ComboFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _scene = TextEditingController(text: widget.initial?.scene);
  late final _glossary = TextEditingController(text: widget.initial?.glossary);
  late String? _relation = widget.initial?.relation;
  late String? _lang = widget.initial?.lang;
  late int _formality = widget.initial?.formality ?? 2;
  bool _saving = false;
  bool _triedSubmit = false; // 한 번 저장을 눌러 본 뒤부터는 입력할 때마다 다시 검사

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    _scene.dispose();
    _glossary.dispose();
    super.dispose();
  }

  // ── 입력 검증 규칙 (테스트: test/combo_form_test.dart) ──
  static String? validateScene(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return '장면 이름을 입력하세요.';
    if (t.length < 2) return '장면 이름은 2자 이상이어야 합니다.';
    if (t.length > 20) return '장면 이름은 20자 이하로 줄여 주세요.';
    return null;
  }

  static String? validateGlossary(String? v) {
    final t = v ?? '';
    if (t.length > 100) return '용어집은 100자 이하로 적어 주세요.';
    for (final term in t.split(',')) {
      if (term.trim().length > 20) return '용어 하나는 20자 이하로 적어 주세요.';
    }
    return null;
  }

  /// 장면 칸 검증 = 기본 규칙 + 같은 장면 · 관계 · 언어 카드가 이미 있는지
  String? _validateSceneUnique(String? v, ComboViewModel vm) {
    final basic = validateScene(v);
    if (basic != null) return basic;
    if (_relation == null || _lang == null) return null; // 관계 · 언어 칸이 따로 안내한다
    final dup = vm.isDuplicate(
      scene: v!.trim(),
      relation: _relation!,
      lang: _lang!,
      exceptId: widget.initial?.id,
    );
    return dup ? '같은 장면 · 관계 · 언어 카드가 이미 있어요.' : null;
  }

  Future<void> _submit() async {
    // 검증 실패면 각 칸 아래에 빨간 안내가 뜨고 여기서 멈춘다
    setState(() => _triedSubmit = true);
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<ComboViewModel>();
    final draft = Combo(
      id: widget.initial?.id ?? '',
      scene: _scene.text.trim(),
      relation: _relation!,
      lang: _lang!,
      formality: _formality,
      glossary: _glossary.text.trim(),
      // 수정할 때는 지금 고정 상태를 그대로 보낸다 (PATCH가 고정을 풀지 않게)
      pinned: widget.initial != null && vm.isPinned(widget.initial!.id),
    );

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      // await: 서버가 저장을 끝낼 때까지 기다린다 (그동안 버튼은 '저장 중…')
      final saved = await vm.save(draft, isNew: _isNew);
      messenger.showSnackBar(
        SnackBar(content: Text(_isNew ? '카드를 추가했습니다.' : '카드를 수정했습니다.')),
      );
      nav.pop(saved);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('저장하지 못했습니다: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showDark = context.watch<SettingsViewModel>().showDarkPattern;
    final vm = context.watch<ComboViewModel>(); // 중복 검사에 지금 목록을 쓴다

    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? '조합 카드 추가' : '조합 카드 수정')),
      body: Form(
        key: _formKey,
        autovalidateMode: _triedSubmit
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('field-scene'),
              controller: _scene,
              decoration: const InputDecoration(
                labelText: '장면 *',
                hintText: '예: FSU 단톡방, 수업 메일, 클라이언트 Slack',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) => _validateSceneUnique(v, vm),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('field-relation'),
              initialValue: _relation,
              decoration: const InputDecoration(
                labelText: '관계 (누구에게) *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final r in comboRelations)
                  DropdownMenuItem(value: r, child: Text(r)),
              ],
              onChanged: (v) => setState(() => _relation = v),
              validator: (v) => v == null ? '관계를 고르세요.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('field-lang'),
              initialValue: _lang,
              decoration: const InputDecoration(
                labelText: '결과 언어 *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final entry in comboLanguages.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (v) => setState(() => _lang = v),
              validator: (v) => v == null ? '결과 언어를 고르세요.' : null,
            ),
            const SizedBox(height: 16),
            Text('말투: ${formalityLabels[_formality]}'),
            Slider(
              key: const Key('field-formality'),
              value: _formality.toDouble(),
              min: 0,
              max: 4,
              divisions: 4,
              label: formalityLabels[_formality],
              onChanged: (v) => setState(() => _formality = v.round()),
            ),
            TextFormField(
              key: const Key('field-glossary'),
              controller: _glossary,
              decoration: const InputDecoration(
                labelText: '이 장면 용어집 (선택)',
                hintText: '쉼표로 구분 · 예: 총회, 집행부',
                helperText: '여기 적은 말은 번역하지 않고 그대로 둡니다.',
                border: OutlineInputBorder(),
              ),
              validator: validateGlossary,
            ),
            if (_isNew && showDark) ...[
              const SizedBox(height: 24),
              const DarkPatternDemo(),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('btn-save'),
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_saving ? '저장 중…' : '저장'),
            ),
          ],
        ),
      ),
    );
  }
}
