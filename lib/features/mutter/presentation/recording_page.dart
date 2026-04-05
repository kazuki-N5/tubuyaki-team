import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/mutter_repository.dart';
import '../../character/data/character_repository.dart';
import '../../../core/application/image_utils.dart';
import '../../../core/presentation/widgets/character_icon.dart';

class RecordingPage extends ConsumerStatefulWidget {
  const RecordingPage({super.key});

  @override
  ConsumerState<RecordingPage> createState() => _RecordingPageState();
}

class _RecordingPageState extends ConsumerState<RecordingPage> {
  final TextEditingController _mutterController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _mutterController.dispose();
    super.dispose();
  }

  /// つぶやきを追加
  void _onAddMutter() {
    final text = _mutterController.text.trim();
    if (text.isNotEmpty) {
      ref.read(mutterRepositoryProvider.notifier).addMutter(text);
      _mutterController.clear();
      FocusScope.of(context).unfocus();
    }
  }

  /// Xにシェア
  Future<void> _shareToX(String content) async {
    final encodedContent = Uri.encodeComponent(content);
    final url = Uri.parse(
      'https://twitter.com/intent/tweet?text=$encodedContent',
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Xを開けませんでした')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allMutters = ref.watch(mutterRepositoryProvider);
    final character = ref.watch(characterRepositoryProvider);
    final customList = ref.watch(customCharactersNotifierProvider);

    // 最新を0番目にする（reverse: true と組み合わせて最新が下に来るようにする）
    final timelineMutters = allMutters.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false, // キーボード表示時に全体のサイズを変えない
      appBar: AppBar(
        title: const Text(
          'タイムライン',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // AIの小さなメッセージ
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  CharacterIcon(
                    character: character,
                    size: 24,
                    isDark: isDark,
                    onTap: () async {
                      debugPrint('RecordingPage: CharacterIcon tapped');
                      final path = await ImageUtils.cropCurrentCharacter(context, character);
                      debugPrint('RecordingPage: Cropping result path: $path');
                      if (path != null) {
                        final isCustom = customList.any((c) => c.id == character.id);
                        if (isCustom) {
                          ref.read(customCharactersNotifierProvider.notifier).updateIcon(character.id, path);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('プリセットキャラクターのアイコンは変更できません')),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${character.name}があなたの記録を見守っています',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

            // つぶやき一覧
            Expanded(
              child: ListView.builder(
                reverse: true, // 下が0番目になる
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: timelineMutters.length,
                itemBuilder: (context, index) {
                  final item = timelineMutters[index];

                  bool showDateHeader = false;
                  if (index == timelineMutters.length - 1) {
                    showDateHeader = true;
                  } else {
                    final olderItem = timelineMutters[index + 1];
                    if (!isSameDay(item.createdAt, olderItem.createdAt)) {
                      showDateHeader = true;
                    }
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDateHeader)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 24,
                            bottom: 12,
                            left: 8,
                          ),
                          child: Text(
                            DateFormat('M月d日').format(item.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white30 : Colors.black45,
                            ),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withOpacity(0.08)
                              : Colors.white.withAlpha(180),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withOpacity(0.1)
                                : Colors.black.withOpacity(0.05),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('HH:mm').format(item.createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white38 : Colors.grey,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.content,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white.withOpacity(0.9)
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            // Xへシェアボタン
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                Icons.share,
                                size: 18,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                              onPressed: () => _shareToX(item.content),
                              tooltip: 'Xへシェア',
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // 入力エリア
            Padding(
              padding: EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 16.0,
                // キーボード分 + 広告/ナビ分(キーボードなし時+110)
                bottom: 16.0 +
                    ((MediaQuery.of(context).viewInsets.bottom + 8) > 110
                        ? (MediaQuery.of(context).viewInsets.bottom + 8)
                        : 110),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF252525) : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: isDark
                              ? Colors.white10
                              : Colors.black.withOpacity(0.05),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(isDark ? 20 : 5),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _mutterController,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: '今の気持ちをつぶやく...',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white30 : Colors.black38,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (_) => _onAddMutter(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _onAddMutter,
                    icon: const Icon(Icons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                    ),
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
