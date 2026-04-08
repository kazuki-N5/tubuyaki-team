import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tubuyaki/core/ai/summary_ai_service.dart';
import '../data/summary_repository.dart';
import '../domain/daily_summary.dart';

class SummaryPage extends ConsumerStatefulWidget {
  const SummaryPage({super.key});

  @override
  ConsumerState<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends ConsumerState<SummaryPage> {
  TextEditingController? _contentController;
  double _positiveScore = 50.0;
  bool _isEditing = false;
  DailySummary? _lastSummary;

  @override
  void dispose() {
    _contentController?.dispose();
    super.dispose();
  }

  void _initializeEditing(DailySummary summary) {
    if (_lastSummary?.date != summary.date || _contentController == null) {
      _contentController = TextEditingController(text: summary.content);
      _positiveScore = summary.emotionScores['positive'] ?? 50.0;
      _lastSummary = summary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaries = ref.watch(summaryRepositoryProvider);
    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);
    
    final summary = summaries.cast<DailySummary?>().firstWhere(
      (s) => s != null && DateFormat('yyyy-MM-dd').format(s.date) == todayStr,
      orElse: () => null,
    );
    
    final isLoading = ref.watch(summaryServiceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (summary != null) {
      _initializeEditing(summary);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('今日の日記', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (summary != null && !_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _isEditing = true),
            ),
          if (_isEditing)
            TextButton(
              onPressed: _saveEdits,
              child: const Text('保存', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: summary == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 110),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildEmptyState(context, ref, isLoading, isDark),
                ),
              ),
            )
          : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   _buildSummaryContent(context, summary, isDark),
                  if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(color: Colors.grey),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  void _saveEdits() {
    if (_lastSummary == null || _contentController == null) return;
    
    final updatedSummary = _lastSummary!.copyWith(
      content: _contentController!.text,
      emotionScores: {
        'positive': _positiveScore,
        'negative': (100.0 - _positiveScore).clamp(0.0, 100.0),
      },
    );
    
    ref.read(summaryRepositoryProvider.notifier).saveSummary(updatedSummary);
    setState(() => _isEditing = false);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('日記を保存しました')),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    bool isLoading,
    bool isDark,
  ) {
    const isAllowed = true;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.mark_email_unread_outlined,
          size: 80,
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.2),
        ),
        const SizedBox(height: 24),
        Text('今日一日のつぶやきを日記にしませんか？', 
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: isDark ? Colors.white70 : Colors.black54)),
        const SizedBox(height: 32),
        Opacity(
          opacity: (isAllowed && !isLoading) ? 1.0 : 0.4,
          child: ElevatedButton.icon(
            onPressed: (isAllowed && !isLoading) ? () async {
              try {
                await ref.read(summaryServiceProvider.notifier).generateSummary();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            } : null,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('日記を作成する'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : Colors.black,
              foregroundColor: isDark ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: (isAllowed && !isLoading) ? 2 : 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryContent(
    BuildContext context, 
    DailySummary summary, 
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 日付
        Center(
          child: Text(
            DateFormat('yyyy年MM月dd日').format(summary.date),
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.black54, 
              fontSize: 13, 
              fontWeight: FontWeight.bold
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 分析内容の表示
        Container(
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
              if (_isEditing)
                TextField(
                  controller: _contentController,
                  maxLines: null,
                  style: TextStyle(
                    fontSize: 15, 
                    height: 1.8, 
                    color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '日記の内容を編集しましょう...',
                  ),
                )
              else
                Text(
                  summary.content,
                  style: TextStyle(
                    fontSize: 15, 
                    height: 1.8, 
                    color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
                  ),
                ),
              const SizedBox(height: 20),
              Divider(height: 30, color: isDark ? Colors.white10 : Colors.black12),
              
              // 感情グラフ
              Text(_isEditing ? '感情のスコアを調整' : '今日のあなたの感情', 
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13, 
                  fontWeight: FontWeight.bold, 
                  color: isDark ? Colors.white38 : Colors.black54
                )),
              const SizedBox(height: 16),
              
              if (_isEditing)
                _buildEmotionEditor(isDark)
              else
                _buildEmotionChart(summary.emotionScores, isDark),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmotionEditor(bool isDark) {
    final positiveLabel = _positiveScore.round();
    final negativeLabel = 100 - positiveLabel;
    
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('ポジティブ', style: TextStyle(fontSize: 12)),
            ),
            Text('$positiveLabel%', 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: _positiveScore,
          min: 0,
          max: 100,
          divisions: 100,
          activeColor: isDark ? Colors.tealAccent.shade400 : Colors.tealAccent.shade700,
          onChanged: (val) => setState(() => _positiveScore = val),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text('ネガティブ', style: TextStyle(fontSize: 12)),
            ),
            Text('$negativeLabel%', 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        Text('スライダーを動かしてポジティブ度を調整できます', 
          style: TextStyle(fontSize: 10, color: isDark ? Colors.white24 : Colors.black26)),
      ],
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
