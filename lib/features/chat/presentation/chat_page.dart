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
      final cost = selectedModel.cost;
      if (cost > 0 && currentCredits < cost) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('ピースが足りません'),
            content: Text('${selectedModel.nickname} を利用するには $cost ピース必要です。'),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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
        try {
          await ref.read(chatServiceProvider.notifier).talkToAI(text);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'エラーが発生しました\n時間をおいてお試しください',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
                backgroundColor: isDark ? Colors.blueGrey[900]?.withOpacity(0.9) : Colors.blueGrey[600],
                duration: const Duration(milliseconds: 2000),
                behavior: SnackBarBehavior.floating,
                margin: EdgeInsets.only(
                  bottom: MediaQuery.of(context).size.height * 0.4,
                  left: 60,
                  right: 60,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        }
        scrollToBottom();
      }
    }

    Widget buildBackgroundImage(Character character) {
      return Container(
        color: Colors.white,
        child: const Center(
          child: Icon(Icons.person, size: 80, color: Colors.black12),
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
                    // メッセージ入力行
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Row(
                        children: [
                          // モデル選択トグル
                          GestureDetector(
                            onTap: () => _showModelBottomSheet(context, ref),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? Colors.white10 : Colors.black.withOpacity(0.1),
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.auto_awesome,
                                color: isDark ? Colors.white70 : Colors.black54,
                                size: 22,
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

  void _showModelBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const _ModelBottomSheet(),
    );
  }
}

class _ModelBottomSheet extends ConsumerWidget {
  const _ModelBottomSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final credits = ref.watch(creditServiceProvider).value ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'モデルを選択',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                  letterSpacing: -0.5,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PurchasePage()),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/piece.svg',
                        width: 14,
                        height: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$creditsピース保有中 >',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white38 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...ChatModel.values.map((model) => _buildModelCard(context, ref, model)).toList(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildModelCard(BuildContext context, WidgetRef ref, ChatModel model) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedModel = ref.watch(chatModelProvider);
    final isSelected = selectedModel == model;
    
    final backgroundColor = isDark ? const Color(0xFF262626) : const Color(0xFFF5F5F5);
    final selectedBorderColor = const Color(0xFF7B5CFF).withOpacity(0.5);
    final selectedBgColor = const Color(0xFF7B5CFF).withOpacity(0.12);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          ref.read(chatModelProvider.notifier).setChatModel(model);
          Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? selectedBgColor : backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? selectedBorderColor : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          model.nickname,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: 'Georgia',
                          ),
                        ),
                        const SizedBox(width: 8),
                        SvgPicture.asset(
                          'assets/icons/piece.svg',
                          width: 18,
                          height: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          model.cost == 0 ? '無料' : '${model.cost}ピース',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF7B5CFF),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      model.description,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check, color: Color(0xFF7B5CFF), size: 24),
            ],
          ),
        ),
      ),
    );
  }
}
