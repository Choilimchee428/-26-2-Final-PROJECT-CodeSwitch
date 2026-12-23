// CodeSwitch 앱 시작점 — Provider로 상태를 앱 맨 위에 한 번 올려 두고, 화면들이 같이 쓴다.
//
// 화면 5개 (요구: 5개 이어짐, 3개 이상 실제 동작) — 5개 모두 동작
//   1 목록   ComboListScreen   — GET /combos + FutureBuilder 4상태 · 고정(PATCH)   (동작)
//   2 변환   TranslateScreen   — AI 변환(Future) 4상태 · Hero · 기록에 저장(POST)  (동작)
//   3 폼     ComboFormScreen   — Form 검증 + POST/PATCH                            (동작)
//   4 비교   CompareScreen     — 고정 카드 3장으로 한 문장 동시 변환 (Provider 공유) (동작)
//   5 기록   HistoryScreen     — GET /history + FutureBuilder 4상태               (동작)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/codeswitch_repository.dart';
import 'data/memory_repository.dart';
import 'data/translation_service.dart';
import 'screens/combo_list_screen.dart';
import 'screens/compare_screen.dart';
import 'screens/history_screen.dart';
import 'viewmodels/combo_view_model.dart';
import 'viewmodels/settings_view_model.dart';

void main() {
  // 기본은 json-server. 데모 사이트(--dart-define=DEMO=true)만 메모리 목록을 쓴다.
  // 화면 코드는 어느 쪽인지 모른다 — Repository를 바꿔 끼우기만 하면 된다.
  final CodeSwitchRepository repository = demoMode
      ? MemoryRepository()
      : HttpCodeSwitchRepository();
  // AI도 같은 방식: 기본은 mock, --dart-define=AI_ENDPOINT=... 를 주면 내 AI 프록시
  final TranslationService translator = aiEndpoint.isEmpty
      ? const MockTranslationService()
      : HttpTranslationService(aiEndpoint);
  runApp(AppRoot(repository: repository, translator: translator));
}

/// Provider를 앱 위에 올린다. 테스트에서는 repository · translator에 가짜를 넣는다.
class AppRoot extends StatelessWidget {
  const AppRoot({
    super.key,
    required this.repository,
    this.translator = const MockTranslationService(),
    this.demoState,
  });

  final CodeSwitchRepository repository;
  final TranslationService translator;
  final DemoState? demoState;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              ComboViewModel(repository, translator, demoState: demoState),
        ),
        ChangeNotifierProvider(create: (_) => SettingsViewModel()),
      ],
      child: const CodeSwitchApp(),
    );
  }
}

class AppRoutes {
  static const home = '/';
  static const compare = '/compare';
  static const history = '/history';
}

class CodeSwitchApp extends StatelessWidget {
  const CodeSwitchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeSwitch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      initialRoute: AppRoutes.home,
      // 변환 · 폼은 데이터(Combo)를 넘기고 Hero를 쓰므로 Navigator.push(motionRoute)로 연다.
      routes: {
        AppRoutes.home: (_) => const ComboListScreen(),
        AppRoutes.compare: (_) => const CompareScreen(),
        AppRoutes.history: (_) => const HistoryScreen(),
      },
    );
  }
}
