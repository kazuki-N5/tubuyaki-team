//import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/chat/data/chat_repository.dart';
import 'package:tubuyaki/core/ai/chat_ai_service.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  late final TextEditingController _textController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// メッセージ送信
  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    final isLoading = ref.read(chatServiceProvider);

    if (text.isNotEmpty && !isLoading) {
      ref.read(chatRepositoryProvider.notifier).addMessage(text, true);
      _textController.clear();

      // 送信後、一番下にスクロール
      _scrollToBottom();

      // AI応答待ち
      await ref.read(chatServiceProvider.notifier).talkToAI(text);

      // 応答後、また一番下にスクロール
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        // reverse: true の場合、0が一番下
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildBackgroundImage(Character character) {
    // 開発中のため画像を表示しない
    return _errorBackground();
  }

  Widget _errorBackground() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Icon(Icons.person, size: 80, color: Colors.white24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatHistory = ref.watch(chatRepositoryProvider);
    final isLoading = ref.watch(chatServiceProvider);
    final activeChar = ref.watch(characterRepositoryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false, // キーボード表示時に全体のサイズを変えない（背景画像を固定）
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
          // 背景画像 (resizeToAvoidBottomInset: false によりリサイズされない)
          Positioned.fill(
            child: _buildBackgroundImage(activeChar),
          ),
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  reverse: true, // メッセージを下の入力欄側から並べる（LINE/iMessage形式）
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 120,
                    bottom: 4,
                  ),
                  itemCount: chatHistory.length + (isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    // reverse: true なので、index 0 が一番下に表示される
                    
                    // AIが考え中かどうかのインジケータ
                    if (isLoading && index == 0) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.only(
                            left: 12.0,
                            bottom: 16,
                          ),
                          child: Text(
                            'AIが考え中...',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade600,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      );
                    }

                    // メッセージのインデックス計算 (reverse: true のため逆順にアクセス)
                    final messageIndex = isLoading ? index - 1 : index;
                    if (messageIndex < 0 || messageIndex >= chatHistory.length) {
                      return const SizedBox.shrink();
                    }

                    // 履歴を逆順に取得（リストの最後＝最新が一番下に来るように）
                    final message = chatHistory[chatHistory.length - 1 - messageIndex];
                    final isUser = message.isFromUser;
                    
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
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
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(isDark ? 10 : 5),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: isUser
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.text,
                              style: TextStyle(
                                color: isUser
                                    ? (isDark ? Colors.black : Colors.white)
                                    : (isDark
                                          ? Colors.white.withOpacity(0.9)
                                          : Colors.black87),
                                fontSize: 14,
                              ),
                            ),
                            if (!isUser && message.totalTokens != null) ...[
                              const SizedBox(height: 4),
                              const Divider(height: 1, color: Colors.white24),
                              const SizedBox(height: 4),
                              Text(
                                'Tokens: In ${message.promptTokens} / Out ${message.responseTokens} / Total ${message.totalTokens}',
                                style: TextStyle(
                                  color: isDark ? Colors.white38 : Colors.grey,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 下部の入力欄
              Padding(
                // キーボード表示時はその高さ分パディング + 広告バナー分(50)
                // キーボード非表示時は 広告バナー分(50) + ボトムナビゲーション分(~80)
                padding: EdgeInsets.only(
                  bottom: (MediaQuery.of(context).viewInsets.bottom + 8) > 110
                      ? (MediaQuery.of(context).viewInsets.bottom + 8)
                      : 110,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF252525)
                                : Colors.white,
                            hintText: '話しかける...',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: isDark ? Colors.white30 : Colors.black38,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: isDark ? const BorderSide(color: Colors.white10) : BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: isDark ? const BorderSide(color: Colors.white10) : BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: isDark ? const BorderSide(color: Colors.white24) : BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        icon: const Icon(Icons.send),
                        onPressed: isLoading ? null : _sendMessage,
                        style: IconButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : Colors.black,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          disabledBackgroundColor: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
