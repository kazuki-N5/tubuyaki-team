import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/character/presentation/character_form_page.dart';
import 'package:tubuyaki/features/auth/presentation/login_page.dart';
import 'package:tubuyaki/features/auth/application/auth_notifier.dart';
import 'package:tubuyaki/core/presentation/widgets/tubuyaki_dialog.dart';
import 'package:tubuyaki/core/credit/credit_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tubuyaki/features/premium/presentation/purchase_page.dart';
import 'package:tubuyaki/features/premium/presentation/premium_plan_sheet.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageController = usePageController(viewportFraction: 0.8);
    final currentPage = useState(0);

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
                                  ).then((_) {
                                    FocusManager.instance.primaryFocus?.unfocus();
                                  });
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
                                            // ピース表示
                                            SvgPicture.asset(
                                              'assets/icons/piece.svg',
                                              width: 24,
                                              height: 24,
                                            ),
                                            const SizedBox(width: 8),
                                            Consumer(
                                              builder: (context, ref, _) {
                                                final credits = ref.watch(creditServiceProvider).value ?? 0;
                                                return Text(
                                                  '$credits',
                                                  style: TextStyle(
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w900,
                                                    color: isDark
                                                        ? Colors.amber.shade200
                                                        : Colors.amber.shade800,
                                                    fontFamily: 'monospace',
                                                  ),
                                                );
                                              },
                                            ),
                                            const Spacer(),
                                            // チャージ
                                            GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(builder: (context) => const PurchasePage()),
                                                ).then((_) {
                                                  FocusManager.instance.primaryFocus?.unfocus();
                                                });
                                              },
                                              child: Container(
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
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => const PremiumPlanSheet(),
                        ).then((_) {
                          FocusManager.instance.primaryFocus?.unfocus();
                        });
                      },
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
                controller: pageController,
                itemCount: allChars.length,
                onPageChanged: (index) => currentPage.value = index,
                itemBuilder: (context, index) {
                  final char = allChars[index];
                  final isSelected = activeChar.id == char.id;

                  return AnimatedBuilder(
                    animation: pageController,
                    builder: (context, child) {
                      double value = 1.0;
                      if (pageController.position.hasContentDimensions) {
                        value = (pageController.page! - index).abs();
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
                        currentPage.value < allChars.length &&
                        activeChar.id != allChars[currentPage.value].id)
                      ElevatedButton(
                        onPressed: () => ref
                            .read(characterRepositoryProvider.notifier)
                            .switchCharacter(allChars[currentPage.value]),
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
                  ).then((_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  });
                },
              ),
            ),

            // 4. アプリ設定セクション
            _buildSectionTitle('アプリ設定', isDark),
            _buildSection(
              context,
              children: [
                _buildSettingsTile(
                  context,
                  icon: Icons.palette_outlined,
                  title: 'テーマ設定',
                  trailing: Container(
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ThemeOption(
                          icon: Icons.brightness_auto_outlined,
                          isSelected: themeMode == ThemeMode.system,
                          onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system),
                          isDark: isDark,
                        ),
                        _ThemeOption(
                          icon: Icons.light_mode_outlined,
                          isSelected: themeMode == ThemeMode.light,
                          onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light),
                          isDark: isDark,
                        ),
                        _ThemeOption(
                          icon: Icons.dark_mode_outlined,
                          isSelected: themeMode == ThemeMode.dark,
                          onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 1),
                _buildSettingsTile(
                  context,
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
                const Divider(height: 1),
                _buildSettingsTile(
                  context,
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
                if (notifSettings.isEnabled) ...[

                ],
              ],
            ),

            // 5. サポート
            _buildSectionTitle('サポート', isDark),
            _buildSection(
              context,
              children: [
                _buildSettingsTile(
                  context,
                  icon: Icons.message_outlined,
                  title: 'ご意見・不具合報告',
                  onTap: () => _showFeedbackBottomSheet(context, ref),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  context,
                  icon: Icons.info_outline,
                  title: 'アプリのバージョン',
                  trailing: const Text(
                    '1.0.0',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 0),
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

  Widget _buildSettingsTile(
    BuildContext context, {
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



  void _showTimePicker(BuildContext context, WidgetRef ref, TimeOfDay initialTime) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 300,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: true,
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

  void _showFeedbackBottomSheet(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FeedbackSheet(isDark: isDark),
    ).then((_) {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }
}

class _FeedbackSheet extends HookConsumerWidget {
  final bool isDark;
  const _FeedbackSheet({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final isSending = useState(false);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white12 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.message_outlined, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'ご意見・不具合報告',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.black.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 6,
              minLines: 3,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '不具合の内容や、アプリへの要望をお聞かせください。',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white30 : Colors.black38,
                ),
                filled: true,
                fillColor: isDark ? Colors.black26 : Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
              style: TextStyle(
                fontSize: 15,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSending.value
                    ? null
                    : () async {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;

                        isSending.value = true;
                        try {
                          await FirebaseFirestore.instance.collection('feedback').add({
                            'content': text,
                            'uid': FirebaseAuth.instance.currentUser?.uid,
                            'createdAt': FieldValue.serverTimestamp(),
                            'version': '1.0.0',
                          });
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ありがとうございます！大切に読ませていただきます。'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('送信に失敗しました: $e')),
                            );
                          }
                        } finally {
                          isSending.value = false;
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.white : Colors.black,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: isSending.value
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        '送信する',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _ThemeOption({
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white : Colors.black)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected
              ? (isDark ? Colors.black : Colors.white)
              : (isDark ? Colors.white38 : Colors.black38),
        ),
      ),
    );
  }
}

