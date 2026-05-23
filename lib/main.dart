
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:tubuyaki/firebase_options.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:tubuyaki/features/mutter/domain/mutter.dart';
import 'package:tubuyaki/features/chat/domain/chat_message.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/summary/domain/daily_summary.dart';
import 'package:tubuyaki/core/credit/credit_service.dart';

import 'features/mutter/presentation/recording_page.dart';
import 'features/chat/presentation/chat_page.dart';
import 'features/summary/presentation/summary_page.dart';
import 'features/character/presentation/settings_page.dart';
import 'features/history/presentation/history_page.dart';
import 'features/auth/application/auth_notifier.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import 'package:tubuyaki/core/presentation/widgets/admob_banner_ad.dart';

import 'package:tubuyaki/core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // 通知サービスの初期化
  final notifService = NotificationService();
  await notifService.init();

  // エミュレーターの設定 (デバッグモード時のみ)
  if (kDebugMode) {
    const localhost = '127.0.0.1'; // adb reverse tcp:XXXX tcp:XXXX を使用するため 127.0.0.1 で固定可能
    try {
      await FirebaseAuth.instance.useAuthEmulator(localhost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(localhost, 8080);
      print('Firebase Emulators connected (Auth: 9099, Firestore: 8080)');
    } catch (e) {
      print('Error connecting to Firebase Emulators: $e');
    }
  }

  // Google Sign-In v7+ の初期化
  await GoogleSignIn.instance.initialize();

  await MobileAds.instance.initialize();
  await Hive.initFlutter();

  // アダプターの登録
  Hive.registerAdapter(MutterAdapter());
  Hive.registerAdapter(ChatMessageAdapter());
  Hive.registerAdapter(CharacterAdapter());
  Hive.registerAdapter(DailySummaryAdapter());

  // Boxを開く
  await Hive.openBox<Mutter>('mutterBox');
  await Hive.openBox<ChatMessage>('chatBox');
  await Hive.openBox(
    'settingsBox',
  ); // Character型のみから、Listなど多様な設定を保存できるようにダイナミック型に変更
  await Hive.openBox('appSettingsBox'); // 追加: テーマや通知設定用
  await Hive.openBox<DailySummary>('summaryBox');

  runApp(const ProviderScope(child: TubuyakiApp()));
}

class TubuyakiApp extends ConsumerWidget {
  const TubuyakiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    // クレジットの監視をここで開始（バックグラウンド動作）
    ref.watch(creditServiceProvider);
    // 通知設定の監視を開始（初期スケジュール設定）
    ref.watch(notificationSettingsProvider);

    return MaterialApp(
      title: 'tubuyaki',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      // 日本語対応の設定
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ja', 'JP')],
      locale: const Locale('ja', 'JP'),
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.grey,
          primary: Colors.black, // ライトモードのメインは黒
          surface: Colors.white,
        ),
        fontFamily: 'NotoSansJP',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.grey,
          brightness: Brightness.dark,
          primary: Colors.white, // ダークモードのメインは白
          surface: const Color(0xFF121212),
          surfaceContainer: const Color(0xFF1E1E1E),
          onSurface: Colors.white,
        ),
        fontFamily: 'NotoSansJP',
      ),
      home: Consumer(
        builder: (context, ref, child) {
          final authState = ref.watch(authNotifierProvider);
          return authState.when(
            data: (user) => const MainLayoutScreen(),
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (e, s) =>
                const Scaffold(body: Center(child: Text('エラーが発生しました'))),
          );
        },
      ),
    );
  }
}


class MainLayoutScreen extends HookConsumerWidget {
  const MainLayoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageController = usePageController();
    final currentIndex = useState(0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: false, // キーボード表示時に全体のサイズを固定（背景の伸縮を防止）
        body: Stack(
          children: [
            // メインコンテンツ (PageView)
            // 背景はこの各ページ内で Positioned.fill で描画されているため、
            // Stack の最背面に置くことでフルスクリーン表示を維持する
            Positioned.fill(
              child: Container(
                color: isDark ? const Color(0xFF121212) : Colors.white,
                child: PageView(
                  controller: pageController,
                  onPageChanged: (index) {
                    currentIndex.value = index;
                    FocusScope.of(context).unfocus();
                  },
                  children: const [
                    RecordingPage(),
                    ChatPage(),
                    SummaryPage(),
                    HistoryPage(),
                    SettingsPage(),
                  ],
                ),
              ),
            ),

            // 下部の広告とナビゲーション (オーバーレイ)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 広告バナーをナビゲーションの上に表示
                  const AdMobBannerAd(),
                  // ボトムナビゲーションバー
                  BottomNavigationBar(
                    currentIndex: currentIndex.value,
                    onTap: (index) {
                      pageController.jumpToPage(index);
                    },
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.edit_note),
                        label: '記録',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.chat_bubble_outline),
                        label: '対話',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.nightlight_round),
                        label: '日記',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.calendar_month),
                        label: '履歴',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.settings),
                        label: '設定',
                      ),
                    ],
                    selectedItemColor: isDark ? Colors.white : Colors.black,
                    unselectedItemColor: isDark ? Colors.white30 : Colors.black26,
                    backgroundColor: isDark ? Colors.black : Colors.white,
                    elevation: 0,
                    type: BottomNavigationBarType.fixed,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
