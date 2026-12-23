// 서랍 메뉴 — 화면 5개 지도 + 데모 스위치(데모 상태 · 다크패턴 예시 · 움직임 줄이기)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/combo_form_screen.dart';
import '../screens/compare_screen.dart';
import '../screens/history_screen.dart';
import '../viewmodels/combo_view_model.dart';
import '../viewmodels/settings_view_model.dart';
import 'motion.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComboViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final nav = Navigator.of(context);

    // 서랍을 닫고 새 화면을 연다 (motionRoute: 움직임 줄이기를 존중하는 전환)
    void open(Widget page) {
      nav.pop();
      nav.push(motionRoute(context, page));
    }

    return Drawer(
      child: ListView(
        children: [
          const DrawerHeader(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text('CodeSwitch · 화면 지도', style: TextStyle(fontSize: 20)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.style),
            title: const Text('1 조합 카드 목록'),
            onTap: () => nav.pop(),
          ),
          const ListTile(
            leading: Icon(Icons.auto_awesome),
            title: Text('2 변환'),
            subtitle: Text('목록에서 카드를 누르면 열립니다'),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('3 조합 카드 추가'),
            onTap: () => open(const ComboFormScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.compare_arrows),
            title: const Text('4 한 문장 비교'),
            onTap: () => open(const CompareScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('5 기록'),
            onTap: () => open(const HistoryScreen()),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('데모 상태 (목록의 4상태 보기)'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final s in DemoState.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: vm.demoState == s,
                    onSelected: (_) => vm.setDemoState(s),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('다크패턴 예시 보기'),
            subtitle: const Text('카드 추가 폼에 나쁜 예 · 정직한 예를 나란히 표시'),
            value: settings.showDarkPattern,
            onChanged: settings.setShowDarkPattern,
          ),
          SwitchListTile(
            title: const Text('움직임 줄이기 (테스트용)'),
            subtitle: const Text('기기의 Reduce Motion과 같은 효과'),
            value: settings.forceReduceMotion,
            onChanged: settings.setForceReduceMotion,
          ),
        ],
      ),
    );
  }
}
