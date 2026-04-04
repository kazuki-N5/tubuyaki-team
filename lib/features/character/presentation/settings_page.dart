import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/character/presentation/character_form_page.dart';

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
    final activeChar = ref.watch(characterRepositoryProvider);
    final allChars = ref.watch(characterListProvider);
    final themeMode = ref.watch(themeModeProvider);
    final notifSettings = ref.watch(notificationSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('設定', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // 1. プロフィールセクション (Firebase連携用プレースホルダー)
            _buildSection(
              context,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: 30,
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    child: Icon(Icons.person, size: 35, color: isDark ? Colors.black : Colors.white),
                  ),
                  title: Text('ゲストユーザー', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.black87)),
                  subtitle: Text('タップしてログイン', style: TextStyle(fontSize: 13, color: isDark ? Colors.white60 : Colors.black54)),
                  trailing: Icon(Icons.chevron_right, color: isDark ? Colors.white24 : Colors.grey),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Firebase連携は準備中です')),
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
                  gradient: LinearGradient(
                    colors: isDark 
                      ? [const Color(0xFF434343), const Color(0xFF000000)]
                      : [const Color(0xFFE0E0E0), const Color(0xFFBDBDBD)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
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
                    const Row(
                      children: [
                        Icon(Icons.star, color: Colors.white),
                        SizedBox(width: 8),
                        Text('プレミアムプラン', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('広告を非表示にして、すべての機能を解放しましょう。', style: TextStyle(color: Colors.white, fontSize: 13)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white : Colors.black,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('詳細を見る', style: TextStyle(fontWeight: FontWeight.bold)),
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
                key: ValueKey('char_page_view_${allChars.length}'), // リストの長さが変わったら再構築を強制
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
                                border: isSelected ? Border.all(color: isDark ? Colors.white : Colors.black, width: 3) : null,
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
                                    // 画像表示
                                    _buildCharacterImage(char, isDark),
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
                                    if (char.type == 'custom')
                                      Positioned(
                                        top: 12,
                                        right: 12,
                                        child: GestureDetector(
                                          onTap: () => _confirmDeleteCharacter(context, ref, char),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(0.5),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.delete, color: Colors.white, size: 20),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      bottom: 20,
                                      left: 20,
                                      right: 20,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(char.name,
                                              style: const TextStyle(
                                                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          Text(char.personality,
                                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
                    if (allChars.isNotEmpty) ...[
                      // ガード：インデックスが範囲外の場合は安全なインデックスを使用
                      () {
                        final safePage = _currentPage.clamp(0, allChars.length - 1);
                        final focusedChar = allChars[safePage];
                        
                        if (activeChar.id != focusedChar.id) {
                          return ElevatedButton(
                            onPressed: () =>
                                ref.read(characterRepositoryProvider.notifier).switchCharacter(focusedChar),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark ? Colors.white : Colors.black,
                              foregroundColor: isDark ? Colors.black : Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            child: const Text('この子にする', style: TextStyle(fontWeight: FontWeight.bold)),
                          );
                        } else {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle, color: isDark ? Colors.white : Colors.black),
                              const SizedBox(width: 8),
                              Text('選択中', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
                            ],
                          );
                        }
                      }(),
                    ],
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
                    color: isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1),
                    width: 1.5,
                  ),
                ),
                leading: Icon(Icons.add_circle, color: isDark ? Colors.white : Colors.black),
                title: const Text('オリジナルキャラを作る', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const CharacterFormPage()),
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
                      canvasColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    ),
                    child: DropdownButton<ThemeMode>(
                      value: themeMode,
                      underline: const SizedBox(),
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      items: const [
                        DropdownMenuItem(value: ThemeMode.system, child: Text('システム')),
                        DropdownMenuItem(value: ThemeMode.light, child: Text('ライト')),
                        DropdownMenuItem(value: ThemeMode.dark, child: Text('ダーク')),
                      ],
                      onChanged: (mode) {
                        if (mode != null) {
                          ref.read(themeModeProvider.notifier).setThemeMode(mode);
                        }
                      },
                    ),
                  ),
                ),
                const Divider(height: 1),
                _buildSettingsTile(
                  icon: Icons.notifications_active,
                  title: 'ふり返り通知',
                  trailing: Switch(
                    value: notifSettings.isEnabled,
                    onChanged: (value) => ref.read(notificationSettingsProvider.notifier).setEnabled(value),
                    activeColor: isDark ? Colors.white : Colors.black,
                  ),
                ),
                if (notifSettings.isEnabled) ...[
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.access_time,
                    title: 'まとめ時刻',
                    trailing: Text(
                      '${notifSettings.summaryTime.hour.toString().padLeft(2, '0')}:${notifSettings.summaryTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                    ),
                    onTap: () => _showTimePicker(context, ref, notifSettings.summaryTime),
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
                  trailing: const Text('1.0.0', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterImage(Character char, bool isDark) {
    if (char.iconPath != null && File(char.iconPath!).existsSync()) {
      return Image.file(
        File(char.iconPath!),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (context, error, stackTrace) =>
            const Center(child: Icon(Icons.person, size: 80, color: Colors.white)),
      );
    } else if (char.imageAssetPath != null) {
      return Image.asset(
        char.imageAssetPath!,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (context, error, stackTrace) =>
            const Center(child: Icon(Icons.person, size: 80, color: Colors.white)),
      );
    } else {
      return Container(color: Colors.grey[350]);
    }
  }

  void _confirmDeleteCharacter(BuildContext context, WidgetRef ref, Character char) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('キャラクターを削除'),
        content: Text('${char.name}を削除してよろしいですか？この操作は取り消せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              final allCharsSnapshot = ref.read(characterListProvider);
              final deletingIndex = allCharsSnapshot.indexOf(char);
              
              Navigator.pop(context);
              
              await ref.read(characterRepositoryProvider.notifier).deleteCharacter(char.id);

              if (mounted) {
                final newList = ref.read(characterListProvider);
                int newIndex = _currentPage;
                
                if (deletingIndex <= _currentPage) {
                  newIndex = (_currentPage - 1).clamp(0, newList.isEmpty ? 0 : newList.length - 1);
                }
                
                setState(() {
                  _currentPage = newIndex;
                });

                if (_pageController.hasClients) {
                  _pageController.jumpToPage(_currentPage);
                }
              }
            },
            child: const Text('削除', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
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
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white38 : Colors.grey),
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
          color: isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1),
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
      leading: Icon(icon, size: 22, color: isDark ? Colors.white : Colors.black),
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
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: DateTime(2024, 1, 1, initialTime.hour, initialTime.minute),
                onDateTimeChanged: (dateTime) {
                  ref.read(notificationSettingsProvider.notifier).setSummaryTime(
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

