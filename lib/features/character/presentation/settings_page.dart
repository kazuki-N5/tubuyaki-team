//import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tubuyaki/core/ai/ai_service.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/character/presentation/character_form_page.dart';
import 'package:tubuyaki/features/auth/presentation/login_page.dart';
import 'package:tubuyaki/features/auth/application/auth_notifier.dart';
import 'package:tubuyaki/core/presentation/widgets/tubuyaki_dialog.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.8);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allChars = ref.watch(characterListProvider);
    final activeChar = ref.watch(characterRepositoryProvider);
    final themeMode = ref.watch(themeModeProvider);
    final notifSettings = ref.watch(notificationSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '設定',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // 1. プロフィールセクション
            _buildSection(
              context,
              children: [
                Consumer(
                  builder: (context, ref, _) {
                    final authState = ref.watch(authNotifierProvider);
                    return authState.when(
                      data: (user) {
                        final isLoggedIn = user != null;
                        return InkWell(
                          onTap: isLoggedIn
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    CupertinoPageRoute(
                                      builder: (context) => const LoginPage(),
                                    ),
                                  );
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // アバター
                                CircleAvatar(
                                  radius: 32,
                                  backgroundColor: isDark
                                      ? Colors.white10
                                      : Colors.black.withOpacity(0.05),
                                  backgroundImage:
                                      (isLoggedIn && user.photoURL != null)
                                          ? NetworkImage(user.photoURL!)
                                          : null,
                                  child: (isLoggedIn && user.photoURL != null)
                                      ? null
                                      : Icon(
                                          Icons.person,
                                          size: 38,
                                          color: isDark
                                              ? Colors.white30
                                              : Colors.black26,
                                        ),
                                ),
                                const SizedBox(width: 16),
                                // ユーザー情報
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        isLoggedIn
                                            ? (user.displayName ?? 'ユーザーさん')
                                            : 'ゲストユーザー',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 20,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      Text(
                                        isLoggedIn
                                            ? (user.email ?? 'ログイン済み')
                                            : 'タップしてログイン',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? Colors.white54
                                              : Colors.black54,
                                        ),
                                      ),
                                      if (isLoggedIn) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            // コイン表示
                                            const Icon(
                                              Icons.monetization_on_rounded,
                                              size: 24,
                                              color: Colors.amber,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '300',
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: isDark
                                                    ? Colors.amber.shade200
                                                    : Colors.amber.shade800,
                                                fontFamily: 'monospace',
                                              ),
                                            ),
                                            const Spacer(),
                                            // チャージ
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.blue.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(30),
                                                border: Border.all(
                                                  color: Colors.blue.withValues(alpha: 0.3),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: const Text(
                                                'チャージ',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!isLoggedIn)
                                  Icon(
                                    Icons.chevron_right,
                                    color: isDark ? Colors.white24 : Colors.grey,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                      loading: () =>
                          const ListTile(title: CupertinoActivityIndicator()),
                      error: (_, __) =>
                          const ListTile(title: Text('エラーが発生しました')),
                    );
                  },
                ),
              ],
            ),

            // 2. プレミアムプラン誘導
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.15)
                        : Colors.black.withOpacity(0.1),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          'プレミアムプラン',
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '広告を非表示にして、すべての機能を解放しましょう。',
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white : Colors.black,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '詳細を見る',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. パートナー選択 (既存機能をセクション化)
            _buildSectionTitle('パートナー設定', isDark),
            SizedBox(
              height: 480,
              child: PageView.builder(
                controller: _pageController,
                itemCount: allChars.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final char = allChars[index];
                  final isSelected = activeChar.id == char.id;

                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      double value = 1.0;
                      if (_pageController.position.hasContentDimensions) {
                        value = (_pageController.page! - index).abs();
                        value = (1 - (value * 0.15)).clamp(0.0, 1.0);
                      }
                      return Center(
                        child: SizedBox(
                          height: Curves.easeInOut.transform(value) * 450,
                          width: Curves.easeInOut.transform(value) * 300,
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: isSelected
                                    ? Border.all(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black,
                                        width: 3,
                                      )
                                    : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(20),
                                    blurRadius: 15,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    // 画像
                                    _buildCharacterImage(char),
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black.withAlpha(150),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Row(
                                        children: [
                                          if (char.type == 'custom') ...[
                                            // 編集ボタン
                                            // ignore: dead_code
                                            if (false)
                                              // ignore: dead_code
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          CharacterFormPage(
                                                            character: char,
                                                          ),
                                                    ),
                                                  );
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withOpacity(0.4),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.edit,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            // ignore: dead_code
                                            if (false) const SizedBox(width: 8),
                                            // 削除ボタン
                                            GestureDetector(
                                              onTap: () {
                                                TubuyakiDialog.show(
                                                  context: context,
                                                  title: 'パートナーとお別れ',
                                                  message:
                                                      '${char.name}とお別れしてもよろしいですか？\nこれまでの思い出も消えてしまいます。',
                                                  confirmLabel: 'お別れする',
                                                  cancelLabel: 'まだ一緒にいる',
                                                  confirmColor:
                                                      Colors.redAccent,
                                                  icon: Icons
                                                      .heart_broken_rounded,
                                                  onConfirm: () {
                                                    ref
                                                        .read(
                                                          customCharactersNotifierProvider
                                                              .notifier,
                                                        )
                                                        .delete(char.id);
                                                    Navigator.pop(
                                                      context,
                                                      true,
                                                    );
                                                  },
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withOpacity(0.4),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.delete,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 20,
                                      left: 20,
                                      right: 20,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            char.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            char.personality,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    if (allChars.isNotEmpty &&
                        _currentPage < allChars.length &&
                        activeChar.id != allChars[_currentPage].id)
                      ElevatedButton(
                        onPressed: () => ref
                            .read(characterRepositoryProvider.notifier)
                            .switchCharacter(allChars[_currentPage]),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : Colors.black,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
                          'この子にする',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '選択中',
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            // オリジナルキャラ作成導線
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: ListTile(
                tileColor: Colors.transparent, // 背景を透明に
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.15)
                        : Colors.black.withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                leading: Icon(
                  Icons.add_circle,
                  color: isDark ? Colors.white : Colors.black,
                ),
                title: const Text(
                  'オリジナルキャラを作る',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const CharacterFormPage(),
                    ),
                  );
                },
              ),
            ),

            // 4. アプリ設定セクション
            _buildSectionTitle('アプリ設定', isDark),
            _buildSection(
              context,
              children: [
                _buildSettingsTile(
                  icon: Icons.brightness_6,
                  title: 'テーマ設定',
                  trailing: Theme(
                    data: Theme.of(context).copyWith(
                      canvasColor: isDark
                          ? const Color(0xFF1E1E1E)
                          : Colors.white,
                    ),
                    child: DropdownButton<ThemeMode>(
                      value: themeMode,
                      underline: const SizedBox(),
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text('システム'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text('ライト'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text('ダーク'),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode != null) {
                          ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(mode);
                        }
                      },
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  icon: Icons.auto_awesome,
                  title: 'AIモデル',
                  trailing: Text(
                    ref.watch(chatModelProvider).label,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () => _showModelSelector(context, ref),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  icon: Icons.notifications_active,
                  title: 'ふり返り通知',
                  trailing: Switch(
                    value: notifSettings.isEnabled,
                    onChanged: (value) => ref
                        .read(notificationSettingsProvider.notifier)
                        .setEnabled(value),
                    activeColor: isDark ? Colors.white : Colors.black,
                  ),
                ),
                if (notifSettings.isEnabled) ...[
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.access_time,
                    title: '日記作成時刻',
                    trailing: Text(
                      '${notifSettings.summaryTime.hour.toString().padLeft(2, '0')}:${notifSettings.summaryTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    onTap: () => _showTimePicker(
                      context,
                      ref,
                      notifSettings.summaryTime,
                    ),
                  ),
                ],
              ],
            ),

            // 5. サポート
            _buildSectionTitle('サポート', isDark),
            _buildSection(
              context,
              children: [
                _buildSettingsTile(
                  icon: Icons.message_outlined,
                  title: 'ご意見・不具合報告',
                  onTap: () {},
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  icon: Icons.info_outline,
                  title: 'アプリのバージョン',
                  trailing: const Text(
                    '1.0.0',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            TextButton(
              onPressed: () async {
                final confirmed = await TubuyakiDialog.show(
                  context: context,
                  title: 'ログアウト',
                  message: 'ログアウトしてもよろしいですか？\nいつでも、また戻ってきてくださいね。',
                  confirmLabel: 'ログアウトする',
                  cancelLabel: 'キャンセル',
                  icon: Icons.logout_rounded,
                  onConfirm: () {
                    Navigator.pop(context, true);
                  },
                );

                if (confirmed == true) {
                  await ref.read(authNotifierProvider.notifier).signOut();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('ログアウトしました'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                }
              },
              child: Text(
                'ログアウト',
                style: TextStyle(
                  color: isDark ? Colors.white38 : Colors.black38,
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                  decorationColor: isDark ? Colors.white24 : Colors.black12,
                ),
              ),
            ),
            const SizedBox(height: 110), // 広告(50) + ナビゲーション(~60)
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterImage(Character character) {
    // 開発中のため画像を表示しない
    return _errorPlaceholder();
  }

  Widget _errorPlaceholder() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Icon(Icons.person, size: 80, color: Colors.white24),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, top: 24, bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: isDark ? Colors.white38 : Colors.grey,
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.transparent, // 背景を透明に
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          // 白（または黒）の薄い枠線
          color: isDark
              ? Colors.white.withOpacity(0.15)
              : Colors.black.withOpacity(0.1),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(
        icon,
        size: 22,
        color: isDark ? Colors.white : Colors.black,
      ),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: trailing ?? const Icon(Icons.chevron_right, size: 18),
      onTap: onTap,
    );
  }

  void _showModelSelector(BuildContext context, WidgetRef ref) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('使用するAIモデルを選択'),
        actions: ChatModel.values.map((model) {
          return CupertinoActionSheetAction(
            onPressed: () {
              ref.read(chatModelProvider.notifier).setChatModel(model);
              Navigator.pop(context);
            },
            child: Text(model.label),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          isDestructiveAction: true,
          child: const Text('キャンセル'),
        ),
      ),
    );
  }

  void _showTimePicker(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay initialTime,
  ) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 300,
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: DateTime(
                  2024,
                  1,
                  1,
                  initialTime.hour,
                  initialTime.minute,
                ),
                onDateTimeChanged: (dateTime) {
                  ref
                      .read(notificationSettingsProvider.notifier)
                      .setSummaryTime(
                        TimeOfDay(hour: dateTime.hour, minute: dateTime.minute),
                      );
                },
              ),
            ),
            CupertinoButton(
              child: const Text('決定'),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
