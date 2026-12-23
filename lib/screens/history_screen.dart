// 화면 5 — 기록: "기록에 저장"을 누른 결과만 json-server GET /history로 읽어 보여 준다.
// 같은 상황이 또 오면 여기서 다시 복사한다. FutureBuilder 4상태.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/translation.dart';
import '../viewmodels/combo_view_model.dart';
import '../widgets/state_views.dart';

/// StatefulWidget: 이 화면에서만 쓰는 기록 Future를 들고 있다 (다시 시도하면 새로 만든다).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<HistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    // Future는 화면이 처음 열릴 때 한 번 만든다 (build 안에서 만들지 않는다)
    _future = context.read<ComboViewModel>().fetchHistory();
  }

  void _reload() {
    setState(() => _future = context.read<ComboViewModel>().fetchHistory());
  }

  Future<void> _copy(String text) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(const SnackBar(content: Text('복사했어요.')));
  }

  static String _when(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final local = t.toLocal();
    return '${local.month}/${local.day} ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('기록'),
        actions: [
          IconButton(
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<List<HistoryEntry>>(
        future: _future,
        builder: (context, snapshot) {
          // ① 로딩
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(label: '기록을 불러오는 중…');
          }
          // ② 오류
          if (snapshot.hasError) {
            return ErrorView(message: '${snapshot.error}', onRetry: _reload);
          }
          final entries = snapshot.data ?? const <HistoryEntry>[];
          // ③ 빈
          if (entries.isEmpty) {
            return const EmptyView(
              message: '아직 저장한 기록이 없습니다.',
              hint: '변환 결과에서 "기록에 저장"을 누른 문장만 여기에 남습니다.',
            );
          }
          // ④ 데이터
          return ListView.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final e = entries[i];
              return ListTile(
                title: Text(e.output),
                subtitle: Text(
                  '${e.comboLabel} · ${_when(e.createdAt)}\n원문: ${e.input}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: '다시 복사',
                  icon: const Icon(Icons.copy),
                  onPressed: () => _copy(e.output),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
