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

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

enum HistoryFilter { mutter, chat, summary }

class _HistoryPageState extends ConsumerState<HistoryPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  // 表示フィルターの状態（初期値は全て表示するためにセット扱いにするか、単一選択にするか検討）
  // ユーザーの要望に合わせて「記録・対話・まとめ」の3つを想定
  HistoryFilter _currentFilter = HistoryFilter.mutter;
  double _scrollDistance = 0; // スクロール距離を蓄積する変数を追加

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final mutterRepository = ref.watch(mutterRepositoryProvider);
    final chatRepository = ref.watch(chatRepositoryProvider);
    final summaryRepository = ref.watch(summaryRepositoryProvider);

    final selectedDay = _selectedDay ?? _focusedDay;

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

    switch (_currentFilter) {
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
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(20),
              border: isDark ? Border.all(color: Colors.white10) : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TableCalendar(
              locale: 'ja_JP',
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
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
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onFormatChanged: (format) {
                if (_calendarFormat != format) {
                  setState(() => _calendarFormat = format);
                }
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              onHeaderTapped: (focusedDay) => _showDatePicker(context),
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
                _buildFilterButton('記録', HistoryFilter.mutter, Icons.edit_note),
                const SizedBox(width: 8),
                _buildFilterButton(
                  '対話',
                  HistoryFilter.chat,
                  Icons.chat_bubble_outline,
                ),
                const SizedBox(width: 8),
                _buildFilterButton(
                  'まとめ',
                  HistoryFilter.summary,
                  Icons.auto_awesome,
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
                  if (delta < 0 && _scrollDistance > 0) _scrollDistance = 0;
                  if (delta > 0 && _scrollDistance < 0) _scrollDistance = 0;

                  _scrollDistance += delta;

                  // 30ピクセル以上スクロールしたらカレンダーを切り替える
                  if (_scrollDistance < -30) {
                    // 上へスワイプ（閉じる）
                    if (_calendarFormat != CalendarFormat.week) {
                      setState(() => _calendarFormat = CalendarFormat.week);
                    }
                    _scrollDistance = 0;
                  } else if (_scrollDistance > 30) {
                    // 下へスワイプ（開く）
                    if (_calendarFormat != CalendarFormat.month) {
                      setState(() => _calendarFormat = CalendarFormat.month);
                    }
                    _scrollDistance = 0;
                  }
                } else if (notification is ScrollEndNotification) {
                  _scrollDistance = 0;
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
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

  void _showDatePicker(BuildContext context) {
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
                  initialDateTime: _focusedDay,
                  onDateTimeChanged: (DateTime newDate) {
                    setState(() {
                      _focusedDay = newDate;
                      _selectedDay = newDate;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label, HistoryFilter filter, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _currentFilter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentFilter = filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : (isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.6)),
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: (isDark ? Colors.white : Colors.black).withOpacity(
                        0.1,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
            border: !isSelected && isDark
                ? Border.all(color: Colors.white10)
                : null,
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
        color: isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: Colors.white10) : null,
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
                    ref.read(characterRepositoryProvider.notifier).updateCharacterIcon(path);
                  }
                },
              ),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe
                    ? (isDark
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.05))
                    : (isDark ? Colors.white.withOpacity(0.08) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isMe
                      ? (isDark ? Colors.white24 : Colors.black12)
                      : (isDark ? Colors.white10 : Colors.transparent),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF121212)]
              : [const Color(0xFFF8F8F8), const Color(0xFFEEEEEE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: Colors.white10) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.grey, size: 20),
              const SizedBox(width: 8),
              Text(
                '今日という日の手紙',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            summary.content,
            style: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
