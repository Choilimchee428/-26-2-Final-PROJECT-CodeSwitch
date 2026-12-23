// 화면 1 — 조합 카드 목록: json-server GET → FutureBuilder로 로딩 · 오류 · 빈 · 데이터 4상태
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/combo.dart';
import '../viewmodels/combo_view_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/motion.dart';
import '../widgets/state_views.dart';
import 'combo_form_screen.dart';
import 'compare_screen.dart';
import 'translate_screen.dart';

/// StatelessWidget: 이 화면은 상태를 직접 갖지 않는다. 상태는 ComboViewModel(Provider)에 있다.
class ComboListScreen extends StatelessWidget {
  const ComboListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: ViewModel이 notifyListeners()하면 이 화면이 다시 그려진다
    final vm = context.watch<ComboViewModel>();

    return Scaffold(
      appBar: AppBar(
        // 데모 사이트(서버 없음)에서는 제목에 표시해 json-server 버전과 헷갈리지 않게 한다
        title: const Text(demoMode ? 'CodeSwitch · 데모' : 'CodeSwitch'),
        actions: [
          // 고정한 카드 수 — 변환 화면에서 바꿔도 여기 숫자가 같이 바뀐다 (Provider 공유)
          // 누르면 화면 4(한 문장 비교)로 간다
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              key: const Key('chip-pinned'),
              tooltip: '고정한 카드로 한 문장 비교',
              avatar: const Icon(Icons.push_pin, size: 18),
              label: Text('${vm.pinnedCount}/${ComboViewModel.maxPinned}'),
              onPressed: () => Navigator.of(
                context,
              ).push(motionRoute(context, const CompareScreen())),
            ),
          ),
          IconButton(
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh),
            onPressed: vm.load,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: FutureBuilder<List<Combo>>(
        future: vm.combosFuture,
        builder: (context, snapshot) {
          // ① 로딩
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(label: '조합 카드를 불러오는 중…');
          }
          // ② 오류
          if (snapshot.hasError) {
            return ErrorView(message: '${snapshot.error}', onRetry: vm.load);
          }
          final combos = snapshot.data ?? const <Combo>[];
          // ③ 빈
          if (combos.isEmpty) return const EmptyView();
          // ④ 데이터
          return RefreshIndicator(
            onRefresh: () async => vm.load(),
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: combos.length,
              itemBuilder: (context, i) => ComboTile(combos[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(motionRoute(context, const ComboFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('조합 추가'),
      ),
    );
  }
}

/// 조합 카드 한 줄. 핀은 ViewModel의 고정 상태를 읽는다.
class ComboTile extends StatelessWidget {
  const ComboTile(this.combo, {super.key});

  final Combo combo;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComboViewModel>();
    final pinned = vm.isPinned(combo.id);
    return ListTile(
      // Hero: 목록의 아이콘이 변환 화면 위쪽 큰 아이콘으로 이어진다
      leading: Hero(
        tag: 'combo-icon-${combo.id}',
        child: CircleAvatar(child: Icon(relationIcon(combo.relation))),
      ),
      title: Text(combo.scene),
      subtitle: Text(combo.summary),
      trailing: IconButton(
        tooltip: pinned ? '고정 해제' : '비교에 고정',
        icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
        color: pinned ? Theme.of(context).colorScheme.primary : null,
        onPressed: () => togglePinWithFeedback(context, combo),
      ),
      onTap: () => Navigator.of(
        context,
      ).push(motionRoute(context, TranslateScreen(combo: combo))),
    );
  }
}

/// 목록 · 변환 화면이 같이 쓰는 고정 버튼 동작: 3장이 넘거나 서버 저장이 실패하면 알려 준다
Future<void> togglePinWithFeedback(BuildContext context, Combo combo) async {
  final messenger = ScaffoldMessenger.of(context);
  final vm = context.read<ComboViewModel>();
  try {
    final ok = await vm.togglePinned(combo);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('비교는 최대 3장까지예요. 다른 카드의 고정을 먼저 풀어 주세요.'),
        ),
      );
    }
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('고정을 저장하지 못했습니다: $e')));
  }
}
