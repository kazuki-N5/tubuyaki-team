import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';

import '../../mutter/domain/mutter.dart';
import '../../mutter/data/mutter_repository.dart';
import '../../chat/domain/chat_message.dart';
import '../../chat/data/chat_repository.dart';
import '../../summary/domain/daily_summary.dart';
import '../../summary/data/summary_repository.dart';
import '../../character/data/character_repository.dart';
import '../../../core/application/image_utils.dart';
import '../../../core/presentation/widgets/character_icon.dart';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

enum HistoryFilter { mutter, chat, summary }

class HistoryPage extends HookConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focusedDay = useState(DateTime.now());
    final selectedDayState = useState<DateTime?>(focusedDay.value);
    final calendarFormat = useState(CalendarFormat.month);

    // 表示フィルターの状態（初期値は全て表示するためにセット扱いにするか、単一選択にするか検討）
    // ユーザーの要望に合わせて「記録・対話・まとめ」の3つを想定
    final currentFilter = useState(HistoryFilter.mutter);
    final scrollDistance = useState(0.0); // スクロール距離を蓄積する変数を追加

    final mutterRepository = ref.watch(mutterRepositoryProvider);
    final chatRepository = ref.watch(chatRepositoryProvider);
    final summaryRepository = ref.watch(summaryRepositoryProvider);

    final selectedDay = selectedDayState.value ?? focusedDay.value;

    // データのフィルタリング基本ロジック
    final dayMutters = mutterRepository
        .where((m) => isSameDay(m.createdAt, selectedDay))
        .toList();
    final dayChats = chatRepository
        .where((c) => isSameDay(c.createdAt, selectedDay))
        .toList();
    final daySummary = summaryRepository.firstWhereOrNull(
      (s) => isSameDay(s.date, selectedDay),
    );

    // 選択されたフィルターに基づいて表示アイテムを決定
    List<dynamic> timelineItems = [];
    DailySummary? displaySummary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    switch (currentFilter.value) {
      case HistoryFilter.mutter:
        timelineItems = dayMutters;
        break;
      case HistoryFilter.chat:
        timelineItems = dayChats;
        break;
      case HistoryFilter.summary:
        displaySummary = daySummary;
        break;
    }

    // 表示順を時間順に（まとめ以外）
    timelineItems.sort((a, b) {
      final aDate = a is Mutter ? a.createdAt : (a as ChatMessage).createdAt;
      final bDate = b is Mutter ? b.createdAt : (b as ChatMessage).createdAt;
      return aDate.compareTo(bDate);
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          '履歴',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // カレンダー部分
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? Colors.black : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
              ),
            ),
            child: TableCalendar(
              locale: 'ja_JP',
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: focusedDay.value,
              calendarFormat: calendarFormat.value,
              rowHeight: 40, // 行の高さを抑える
              daysOfWeekHeight: 24, // 曜日の高さを確保して見切れを防ぐ
              availableGestures: AvailableGestures.horizontalSwipe,
              availableCalendarFormats: const {
                CalendarFormat.month: '1ヶ月',
                CalendarFormat.week: '1週間',
              },
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                headerPadding: const EdgeInsets.symmetric(
                  vertical: 4,
                ), // ヘッダーの余白を詰め
                titleTextStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
                leftChevronIcon: Icon(
                  Icons.chevron_left,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
                rightChevronIcon: Icon(
                  Icons.chevron_right,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
                weekendStyle: const TextStyle(
                  fontSize: 12,
                  color: Colors.redAccent,
                ),
              ),
              selectedDayPredicate: (day) => isSameDay(selectedDayState.value, day),
              onDaySelected: (newSelectedDay, newFocusedDay) {
                selectedDayState.value = newSelectedDay;
                focusedDay.value = newFocusedDay;
              },
              onFormatChanged: (format) {
                if (calendarFormat.value != format) {
                  calendarFormat.value = format;
                }
              },
              onPageChanged: (newFocusedDay) {
                focusedDay.value = newFocusedDay;
              },
              onHeaderTapped: (day) => _showDatePicker(context, focusedDay, selectedDayState),
              calendarStyle: CalendarStyle(
                defaultTextStyle: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
                weekendTextStyle: const TextStyle(
                  fontSize: 13,
                  color: Colors.redAccent,
                ),
                outsideTextStyle: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white10 : Colors.black26,
                ),
                todayDecoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black).withOpacity(
                    0.1,
                  ),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: isDark ? Colors.white : Colors.black,
                  shape: BoxShape.circle,
                ),
                markersMaxCount: 1,
                markerDecoration: BoxDecoration(
                  color: isDark ? Colors.white : Colors.black,
                  shape: BoxShape.circle,
                ),
                cellMargin: const EdgeInsets.all(4), // セル内の余白を微調整
              ),
            ),
          ),

          // --- フィルターボタンエリア ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildFilterButton(context, '記録', HistoryFilter.mutter, Icons.edit_note, currentFilter),
                const SizedBox(width: 8),
                _buildFilterButton(
                  context,
                  '対話',
                  HistoryFilter.chat,
                  Icons.chat_bubble_outline,
                  currentFilter,
                ),
                const SizedBox(width: 8),
                _buildFilterButton(
                  context,
                  '日記',
                  HistoryFilter.summary,
                  Icons.auto_awesome,
                  currentFilter,
                ),
              ],
            ),
          ),

          // 下のコンテンツ全体をスクロール方向検知で包む
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  // ユーザーによる直接のドラッグ操作のみを対象とする（跳ね返りなどの自動スクロールを除外）
                  if (notification.dragDetails == null) return false;

                  final delta = notification.dragDetails!.primaryDelta ?? 0;
                  // delta の正負が ScrollUpdateNotification.scrollDelta と逆になる点に注意
                  // primaryDelta < 0 が「指を上に動かす（＝リストを上げる＝カレンダーを閉じる）」動作

                  // スクロール方向が変わったら蓄積距離をリセット
                  if (delta < 0 && scrollDistance.value > 0) scrollDistance.value = 0;
                  if (delta > 0 && scrollDistance.value < 0) scrollDistance.value = 0;

                  scrollDistance.value += delta;

                  // 30ピクセル以上スクロールしたらカレンダーを切り替える
                  if (scrollDistance.value < -30) {
                    // 上へスワイプ（閉じる）
                    if (calendarFormat.value != CalendarFormat.week) {
                      calendarFormat.value = CalendarFormat.week;
                    }
                    scrollDistance.value = 0;
                  } else if (scrollDistance.value > 30) {
                    // 下へスワイプ（開く）
                    if (calendarFormat.value != CalendarFormat.month) {
                      calendarFormat.value = CalendarFormat.month;
                    }
                    scrollDistance.value = 0;
                  }
                } else if (notification is ScrollEndNotification) {
                  scrollDistance.value = 0;
                }
                return false;
              },
              child: (timelineItems.isEmpty && displaySummary == null)
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history,
                            size: 64,
                            color: (isDark ? Colors.white : Colors.black)
                                .withOpacity(0.1),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            '記録がありません',
                            style: TextStyle(color: Colors.black45),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 4,
                        bottom: 110, // 広告(50) + ナビゲーション(~60)
                      ),
                      itemCount:
                          timelineItems.length +
                          (displaySummary != null ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index < timelineItems.length) {
                          final item = timelineItems[index];
                          if (item is Mutter) {
                            return _HistoryMutterItem(mutter: item);
                          } else {
                            return _HistoryChatItem(
                              message: item as ChatMessage,
                            );
                          }
                        }
                        return _HistorySummaryCard(summary: displaySummary!);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDatePicker(BuildContext context, ValueNotifier<DateTime> focusedDay, ValueNotifier<DateTime?> selectedDayState) {
    // 年月を選択するためのiOS風ピッカーを表示
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showCupertinoModalPopup(
      context: context,
      builder: (context) => Container(
        height: 300,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : Colors.grey[100],
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '年月を選択',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Text(
                      '完了',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: isDark ? Brightness.dark : Brightness.light,
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: focusedDay.value,
                  onDateTimeChanged: (DateTime newDate) {
                    focusedDay.value = newDate;
                    selectedDayState.value = newDate;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(
    BuildContext context,
    String label,
    HistoryFilter filter,
    IconData icon,
    ValueNotifier<HistoryFilter> currentFilter,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = currentFilter.value == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => currentFilter.value = filter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : (isDark ? Colors.black : Colors.white),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? (isDark ? Colors.white : Colors.black)
                  : (isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white38 : Colors.black45),
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark ? Colors.white60 : Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 内部用コンポーネント (HistoryPage内でのみ使用)

class _HistoryMutterItem extends StatelessWidget {
  final Mutter mutter;
  const _HistoryMutterItem({required this.mutter});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.edit_note,
                size: 16,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
              const SizedBox(width: 4),
              Text(
                DateFormat('HH:mm').format(mutter.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white24 : Colors.black38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            mutter.content,
            style: TextStyle(
              color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryChatItem extends ConsumerWidget {
  final ChatMessage message;
  const _HistoryChatItem({required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final character = ref.watch(characterRepositoryProvider);
    final isMe = message.isFromUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe)
            Container(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: CharacterIcon(
                character: character,
                size: 24,
                isDark: isDark,
                onTap: () async {
                  debugPrint('HistoryPage: CharacterIcon tapped');
                  final path = await ImageUtils.cropCurrentCharacter(context, character);
                  debugPrint('HistoryPage: Cropping result path: $path');
                  if (path != null) {
                    await ref.read(characterRepositoryProvider.notifier).updateIcon(character.id, path);
                  }
                },
              ),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.black.withOpacity(0.05),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 14,
                      color: isMe
                          ? (isDark ? Colors.white : Colors.black)
                          : (isDark
                                ? Colors.white.withOpacity(0.9)
                                : Colors.black87),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm').format(message.createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white24 : Colors.black26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  final DailySummary summary;
  const _HistorySummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.auto_awesome, color: Colors.grey, size: 16),
              const SizedBox(width: 8),
              Text(
                '今日の日記',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            summary.content,
            style: TextStyle(
              fontSize: 15,
              height: 1.8,
              color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
              fontFamily: 'NotoSansJP',
            ),
          ),
          const SizedBox(height: 20),
          Divider(height: 30, color: isDark ? Colors.white10 : Colors.black12),
          
          // 感情グラフ
          Center(
            child: Text('今日のあなたの感情', 
              style: TextStyle(
                fontSize: 13, 
                fontWeight: FontWeight.bold, 
                color: isDark ? Colors.white38 : Colors.black54
              )),
          ),
          const SizedBox(height: 16),
          _buildEmotionChart(summary.emotionScores, isDark),
        ],
      ),
    );
  }

  Widget _buildEmotionChart(Map<String, double> scores, bool isDark) {
    final Map<String, Color> emotionColors = {
      'positive': isDark ? Colors.tealAccent.shade400 : Colors.tealAccent.shade700,
      'negative': isDark ? Colors.redAccent.shade100 : Colors.redAccent,
    };
    
    final Map<String, String> emotionLabels = {
      'positive': 'ポジティブ',
      'negative': 'ネガティブ',
    };

    // 合計が100になるように調整
    final posScore = (scores['positive'] ?? 50.0).round();
    final negScore = 100 - posScore;
    final displayScores = {
      'positive': posScore.toDouble(),
      'negative': negScore.toDouble(),
    };

    return Column(
      children: displayScores.entries.map((entry) {
        final color = emotionColors[entry.key] ?? Colors.grey;
        final label = emotionLabels[entry.key] ?? entry.key;
        final score = entry.value;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              SizedBox(
                width: 70, 
                child: Text(label, 
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : Colors.black54)
                )
              ),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(30),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: (score / 100).clamp(0.0, 1.0),
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 35, 
                child: Text('${score.toInt()}%', 
                  style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold, 
                    color: isDark ? Colors.white38 : Colors.black54
                  )
                )
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
