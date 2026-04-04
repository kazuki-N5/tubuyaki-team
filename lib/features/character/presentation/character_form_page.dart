import 'package:flutter/material.dart';
import 'package:tubuyaki/core/presentation/widgets/animated_background.dart';

class CharacterFormPage extends StatefulWidget {
  const CharacterFormPage({super.key});

  @override
  State<CharacterFormPage> createState() => _CharacterFormPageState();
}

class _CharacterFormPageState extends State<CharacterFormPage> {
  // Controllers for the main form
  final _nameController = TextEditingController();
  final _freeDescriptionController = TextEditingController();
  final _testChatController = TextEditingController();

  // Controllers for image generation
  final _promptController = TextEditingController();
  final _additionalController = TextEditingController();

  String _selectedRelationship = '友達';
  String _selectedTone = '丁寧・敬語';
  final List<String> _selectedPersonalityTags = [];
  final List<Map<String, String>> _testMessages = [];

  String? _finalImagePath; // The image shown in the main UI
  String? _tempPreviewPath; // The image shown in the popup

  bool _isPopupVisible = false;
  bool _isGenerating = false;
  bool _hasGeneratedTemp = false;

  final List<String> _relationships = [
    '友達',
    '先輩',
    '幼馴染',
    '専属秘書',
    '妹/弟',
    '恋人',
    '師匠',
  ];
  final List<String> _tones = [
    '丁寧・敬語',
    'フレンドリー・タメ口',
    'お姉さん/お兄さん風',
    'クール・論理的',
    '甘えん坊',
    'ガサツ',
  ];
  final List<String> _personalityTags = [
    '優しい',
    'ツンデレ',
    '真面目',
    'お調子者',
    'ミステリアス',
    '情熱的',
    '冷静',
    '天然',
  ];

  void _onGeneratePressed() {
    setState(() {
      _isPopupVisible = true;
      _hasGeneratedTemp = false;
      _tempPreviewPath = null;
    });
  }

  void _onStartGeneration() async {
    setState(() {
      _isGenerating = true;
    });

    // 5秒間の模擬生成時間
    await Future.delayed(const Duration(seconds: 5));

    if (mounted) {
      setState(() {
        _isGenerating = false;
        _hasGeneratedTemp = true;
        _tempPreviewPath = 'assets/oneesann.png';
      });
    }
  }

  void _onUseThisImage() {
    setState(() {
      _finalImagePath = _tempPreviewPath;
      _isPopupVisible = false;
    });
  }

  void _onRedo() {
    setState(() {
      _hasGeneratedTemp = false;
      _tempPreviewPath = null;
    });
  }

  void _onToggleTag(String tag) {
    setState(() {
      if (_selectedPersonalityTags.contains(tag)) {
        _selectedPersonalityTags.remove(tag);
      } else {
        _selectedPersonalityTags.add(tag);
      }
    });
  }

  void _sendMessage() {
    if (_testChatController.text.isEmpty) return;
    setState(() {
      _testMessages.add({'role': 'user', 'content': _testChatController.text});
      _testMessages.add({
        'role': 'ai',
        'content':
            '（${_selectedTone}な口調で）ふふ、そんなふうに思ってくれてるんだね。${_nameController.text}として、精一杯応えるよ。',
      });
      _testChatController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('パートナーの詳細設定'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Main content
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 100, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image & Buttons Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Placeholder
                      Container(
                        height: 240,
                        width: 160,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(16),
                          image: _finalImagePath != null
                              ? DecorationImage(
                                  image: AssetImage(_finalImagePath!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Action Buttons
                      Expanded(
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            _buildActionButton(
                              onPressed: _onGeneratePressed,
                              icon: Icons.brush,
                              label: '画像を生成',
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            const SizedBox(height: 16),
                            _buildActionButton(
                              onPressed: () {
                                // Upload logic (Placeholder)
                              },
                              icon: Icons.upload,
                              label: 'アップロード',
                              color: isDark ? Colors.white24 : Colors.black12,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // Detail Form
                  _buildSectionTitle('お名前'),
                  _buildTextField(_nameController, 'パートナーの名前を入力'),
                  const SizedBox(height: 24),

                  _buildSectionTitle('関係性'),
                  _buildDropdown(_selectedRelationship, _relationships, (val) {
                    setState(() => _selectedRelationship = val!);
                  }),
                  const SizedBox(height: 24),

                  _buildSectionTitle('性格タグ'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _personalityTags.map((tag) {
                      final isSelected = _selectedPersonalityTags.contains(tag);
                      return ChoiceChip(
                        label: Text(tag),
                        selected: isSelected,
                        onSelected: (_) => _onToggleTag(tag),
                        selectedColor: isDark ? Colors.white24 : Colors.black12,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black)
                              : (isDark ? Colors.white38 : Colors.black45),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  _buildSectionTitle('口調のプリセット'),
                  _buildDropdown(_selectedTone, _tones, (val) {
                    setState(() => _selectedTone = val!);
                  }),
                  const SizedBox(height: 24),

                  _buildSectionTitle('自由記述（こだわり）'),
                  _buildTextField(
                    _freeDescriptionController,
                    '例: たまに語尾に「〜だぞ」とつける。',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 48),

                  // Test Chat Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.white.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: (isDark ? Colors.white : Colors.black).withOpacity(0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 20,
                              color: isDark ? Colors.white38 : Colors.black45,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '試しに会話する',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 200,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListView.builder(
                            itemCount: _testMessages.length,
                            itemBuilder: (context, index) {
                              final msg = _testMessages[index];
                              final isUser = msg['role'] == 'user';
                              return Align(
                                alignment: isUser
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUser
                                        ? (isDark ? Colors.white24 : Colors.black12)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(msg['content']!),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                _testChatController,
                                '何か話しかけてみて...',
                                maxLines: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _sendMessage,
                              icon: const Icon(Icons.send),
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white : Colors.black,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'このパートナーを登録する',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Popup Overlay (ニュイっと下から出てくるやつ)
            if (_isPopupVisible)
              GestureDetector(
                onTap: () => setState(() => _isPopupVisible = false),
                child: Container(color: Colors.black26),
              ),

            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.decelerate,
              left: 0,
              right: 0,
              bottom: _isPopupVisible ? 0 : -size.height * 0.7,
              child: Container(
                height: size.height * 0.7,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: _buildPopupContent(size),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopupContent(Size size) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_isGenerating) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.grey),
            const SizedBox(height: 24),
            Text(
              '画像を生成しています...',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
        ),
      );
    }

    if (_hasGeneratedTemp) {
      return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Text(
              '生成された画像',
              style: TextStyle(
                fontSize: 20, 
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(_tempPreviewPath!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _onRedo,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: isDark ? Colors.white24 : Colors.black12),
                    ),
                    child: const Text('やり直す'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _onUseThisImage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('これにする'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AIで理想の姿を生成',
                style: TextStyle(
                  fontSize: 22, 
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _isPopupVisible = false),
                icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('どんな見た目にする？'),
          _buildTextField(
            _promptController,
            '例: 落ち着いた雰囲気の読書好きの少女...',
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('追加の指示'),
          _buildTextField(
            _additionalController,
            '例: 背景は夕暮れ、メガネを掛けている',
            maxLines: 1,
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _onStartGeneration,
              icon: const Icon(Icons.brush),
              label: const Text('画像を生成する', style: TextStyle(fontSize: 18)),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white : Colors.black,
                foregroundColor: isDark ? Colors.black : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? Colors.white : Colors.black,
          foregroundColor: isDark ? Colors.black : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white70 : Colors.black,
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
          isExpanded: true,
        ),
      ),
    );
  }
}
