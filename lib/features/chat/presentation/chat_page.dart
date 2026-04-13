import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/chat/data/chat_repository.dart';
import 'package:tubuyaki/core/ai/chat_ai_service.dart';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tubuyaki/core/ai/ai_service.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import 'package:tubuyaki/core/credit/credit_service.dart';
import 'package:tubuyaki/features/premium/presentation/purchase_page.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ChatPage extends HookConsumerWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useAutomaticKeepAlive();
    final textController = useTextEditingController();
    final scrollController = useScrollController();
    final chatHistory = ref.watch(chatRepositoryProvider);
    final isLoading = ref.watch(chatServiceProvider);
    final activeChar = ref.watch(characterRepositoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isModelSelectorVisible = useState(false);
    final selectedModel = ref.watch(chatModelProvider);
    final currentCredits = ref.watch(creditServiceProvider).value ?? 0;

    void scrollToBottom() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }

    /// メッセージ送信
    Future<void> sendMessage() async {
      final text = textController.text.trim();
      final chatLoading = ref.read(chatServiceProvider);

      // コストチェック
      final isFree = selectedModel == ChatModel.deepSeek;
      if (!isFree && currentCredits < 1) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            title: const Text('ピースが足りません'),
            content: const Text('このモデル（luca / koji）を利用するには1ピース必要です。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('キャンセル'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PurchasePage()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text('ピースを追加する'),
              ),
            ],
          ),
        );
        return;
      }

      if (text.isNotEmpty && !chatLoading) {
        ref.read(chatRepositoryProvider.notifier).addMessage(text, true);
        textController.clear();
        isModelSelectorVisible.value = false;

        scrollToBottom();
        await ref.read(chatServiceProvider.notifier).talkToAI(text);
        scrollToBottom();
      }
    }

    Widget buildBackgroundImage(Character character) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Icon(Icons.person, size: 80, color: Colors.white24),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text(
          'AIとの会話',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: buildBackgroundImage(activeChar),
          ),
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  reverse: true,
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 120,
                    bottom: 4,
                  ),
                  itemCount: chatHistory.length + (isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (isLoading && index == 0) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.only(left: 12.0, bottom: 16),
                          child: Text(
                            '。。。',
                            style: TextStyle(
                              color: isDark ? Colors.white38 : Colors.grey.shade600,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      );
                    }

                    final messageIndex = isLoading ? index - 1 : index;
                    if (messageIndex < 0 || messageIndex >= chatHistory.length) {
                      return const SizedBox.shrink();
                    }

                    final message = chatHistory[chatHistory.length - 1 - messageIndex];
                    final isUser = message.isFromUser;
                    
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: isUser
                              ? (isDark ? Colors.white : Colors.black)
                              : (isDark
                                    ? const Color(0xFF1E1E1E).withOpacity(0.8)
                                    : Colors.white.withOpacity(0.9)),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isUser ? 16 : 4),
                            bottomRight: Radius.circular(isUser ? 4 : 16),
                          ),
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: isUser
                                ? (isDark ? Colors.black : Colors.white)
                                : (isDark ? Colors.white.withOpacity(0.9) : Colors.black87),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 下部の入力セクション
              Padding(
                padding: EdgeInsets.only(
                  bottom: (MediaQuery.of(context).viewInsets.bottom + 8) > 110
                      ? (MediaQuery.of(context).viewInsets.bottom + 8)
                      : 110,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // AIモデル選択パネル (コンパクト & グラスモルフィズム)
                    if (isModelSelectorVisible.value)
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark 
                              ? const Color(0xFF1E1E1E).withOpacity(0.9) 
                              : Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildModelTile(
                              context,
                              ref,
                              model: ChatModel.deepSeek,
                              nickname: 'zeta',
                              description: '日常の雑談に',
                              costText: '無料',
                              icon: Icons.bolt,
                              iconColor: Colors.orangeAccent,
                              isVisible: isModelSelectorVisible,
                            ),
                            _buildModelTile(
                              context,
                              ref,
                              model: ChatModel.glm,
                              nickname: 'koji',
                              description: '圧倒的な没入感',
                              costText: '1ピース/回',
                              icon: Icons.auto_awesome,
                              iconColor: Colors.blueAccent,
                              isVisible: isModelSelectorVisible,
                            ),
                            _buildModelTile(
                              context,
                              ref,
                              model: ChatModel.gemini,
                              nickname: 'luca',
                              description: '賢いストーリーテリング',
                              costText: '1ピース/回',
                              icon: Icons.lightbulb,
                              iconColor: Colors.purpleAccent,
                              isVisible: isModelSelectorVisible,
                            ),
                          ],
                        ),
                      ),
                    
                    // メッセージ入力行
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Row(
                        children: [
                          // モデル選択トグル
                          GestureDetector(
                            onTap: () => isModelSelectorVisible.value = !isModelSelectorVisible.value,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isModelSelectorVisible.value 
                                      ? Colors.blueAccent 
                                      : (isDark ? Colors.white10 : Colors.black.withOpacity(0.1)),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                isModelSelectorVisible.value ? Icons.keyboard_arrow_down : Icons.auto_awesome,
                                color: isModelSelectorVisible.value ? Colors.blueAccent : (isDark ? Colors.white70 : Colors.black54),
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: textController,
                              style: TextStyle(color: isDark ? Colors.white : Colors.black),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                hintText: 'メッセージを入力...',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: isDark ? Colors.white24 : Colors.black26,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) => sendMessage(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.send_rounded),
                            onPressed: isLoading ? null : sendMessage,
                            color: isDark ? Colors.white : Colors.black,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // デバッグ用
          Positioned(
            top: 100,
            right: 16,
            child: FloatingActionButton.small(
              backgroundColor: Colors.red.withOpacity(0.3),
              elevation: 0,
              child: const Icon(Icons.delete_outline, color: Colors.white, size: 16),
              onPressed: () => ref.read(chatRepositoryProvider.notifier).clearHistory(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModelTile(
    BuildContext context,
    WidgetRef ref, {
    required ChatModel model,
    required String nickname,
    required String description,
    required String costText,
    required IconData icon,
    required Color iconColor,
    required ValueNotifier<bool> isVisible,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedModel = ref.watch(chatModelProvider);
    final isSelected = selectedModel == model;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      child: InkWell(
        onTap: () {
          ref.read(chatModelProvider.notifier).setChatModel(model);
          isVisible.value = false;
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? Colors.white.withOpacity(0.08) : Colors.blue.withOpacity(0.05))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          nickname,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (costText != '無料')
                          SvgPicture.asset(
                            'assets/icons/piece.svg',
                            width: 12,
                            height: 12,
                          ),
                        const SizedBox(width: 4),
                        Text(
                          costText,
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle, 
                  color: isDark ? Colors.white : Colors.black87, 
                  size: 16
                ),
            ],
          ),
        ),
      ),
    );
  }
}
