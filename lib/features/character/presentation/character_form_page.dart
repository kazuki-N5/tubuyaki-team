import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tubuyaki/core/presentation/widgets/tubuyaki_dialog.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:dart_openai/dart_openai.dart';
import 'package:tubuyaki/core/presentation/widgets/animated_background.dart';
import 'package:tubuyaki/core/ai/ai_service.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';

class CharacterFormPage extends ConsumerStatefulWidget {
  final Character? character;
  const CharacterFormPage({super.key, this.character});

  @override
  ConsumerState<CharacterFormPage> createState() => _CharacterFormPageState();
}

class _CharacterFormPageState extends ConsumerState<CharacterFormPage> {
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

  String? _finalImagePath; // cropped icon path
  String? _sourceOriginalPath; // original image path
  String? _finalImageAssetPath; // asset path (for generation simulation)
  String? _tempPreviewPath;
  String? _selectedSourceImage;
  bool _isLocalFile = false; // Whether _finalImagePath is local or asset
  bool _isLoadingChat = false;

  final List<String> _selectedReferenceFeatures = [];
  int _activeTabIndex = 0;
  bool _isPopupVisible = false;
  bool _isGenerating = false;
  bool _hasGeneratedTemp = false;

  @override
  void initState() {
    super.initState();
    if (widget.character != null) {
      final char = widget.character!;
      _nameController.text = char.name;
      _selectedRelationship = char.relationship ?? '友達';
      _selectedTone = char.tone;
      _freeDescriptionController.text = char.personality;
      _selectedPersonalityTags.addAll(char.tags ?? []);
      _finalImagePath = char.iconPath;
      _sourceOriginalPath = char.imageAssetPath;
      _isLocalFile =
          char.imageAssetPath != null &&
          !char.imageAssetPath!.startsWith('assets/');
    }
  }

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

  void _onToggleTag(String tag) {
    setState(() {
      if (_selectedPersonalityTags.contains(tag)) {
        _selectedPersonalityTags.remove(tag);
      } else {
        _selectedPersonalityTags.add(tag);
      }
    });
  }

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

    // TODO: ここで実際の画像生成APIを呼び出す
    // 5秒間の模擬生成時間
    await Future.delayed(const Duration(seconds: 5));

    if (mounted) {
      setState(() {
        _isGenerating = false;
        _hasGeneratedTemp = true;
        _tempPreviewPath = 'assets/oneesann.png'; // 修正: モック用の画像パスをセット
      });
    }
  }

  void _onDeleteImage() {
    TubuyakiDialog.show(
      context: context,
      title: '画像を削除',
      message: 'この画像を削除してもよろしいですか？',
      confirmLabel: '削除する',
      cancelLabel: 'キャンセル',
      confirmColor: Colors.redAccent,
      icon: Icons.image_not_supported_rounded,
      onConfirm: () {
        setState(() {
          _finalImagePath = null;
          _finalImageAssetPath = null;
          _isLocalFile = false;
        });
        Navigator.pop(context, true);
      },
    );

  }

  Future<void> _onUploadPressed() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    // 1. 元画像をアプリ領域にコピーしておく
    final appDocDir = await getApplicationDocumentsDirectory();
    final originalFileName =
        'original_${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
    final originalLocalPath = p.join(appDocDir.path, originalFileName);
    await File(image.path).copy(originalLocalPath);

    // 2. 切り抜き処理
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: image.path,
      aspectRatio: const CropAspectRatio(ratioX: 9, ratioY: 19.5),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'クロップ',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: true,
        ),
        IOSUiSettings(title: 'クロップ', aspectRatioLockEnabled: true),
      ],
    );

    if (croppedFile == null) return;

    // 3. 切り抜き後画像を保存
    final iconFileName =
        'custom_icon_${DateTime.now().millisecondsSinceEpoch}${p.extension(croppedFile.path)}';
    final iconLocalPath = p.join(appDocDir.path, iconFileName);
    await File(croppedFile.path).copy(iconLocalPath);

    setState(() {
      _sourceOriginalPath = originalLocalPath;
      _finalImagePath = iconLocalPath;
      _isLocalFile = true;
    });
  }

  void _onRegisterCharacter() async {
    final char = Character(
      id:
          widget.character?.id ??
          'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.isEmpty ? 'カスタムパートナー' : _nameController.text,
      tone: _selectedTone,
      personality: _freeDescriptionController.text,
      type: 'custom',
      imageAssetPath: _sourceOriginalPath ?? _finalImageAssetPath,
      iconPath: _finalImagePath,
      relationship: _selectedRelationship,
      tags: _selectedPersonalityTags,
    );

    await ref.read(customCharactersNotifierProvider.notifier).save(char);
    ref.read(characterRepositoryProvider.notifier).switchCharacter(char);

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _sendMessage() async {
    final text = _testChatController.text;
    if (text.isEmpty || _isLoadingChat) return;

    setState(() {
      _testMessages.add({'role': 'user', 'content': text});
      _testChatController.clear();
      _isLoadingChat = true;
    });

    final name = _nameController.text.isEmpty ? 'パートナー' : _nameController.text;
    final rel = _selectedRelationship;
    final tags = _selectedPersonalityTags.join(', ');
    final tone = _selectedTone;
    final free = _freeDescriptionController.text;

    final systemPrompt =
        '''
あなたはユーザーのAIパートナー「$name」として振る舞ってください。
以下の詳細設定を守り、AIらしくない、人間味のある、1〜3行程度の短い返答をしてください。
また、ユーザーのことを「パートナー」や「あなた」などの適切な二人称、または名前で呼んでください。

【設定】
関係性: $rel
性格タグ: $tags
口調プリセット: $tone
自由記述: $free
''';

    try {
      // DeepSeekの初期化を確実にする
      ref.read(aiConfigProvider);

      final response = await OpenAI.instance.chat.create(
        model: 'deepseek-chat',
        messages: [
          OpenAIChatCompletionChoiceMessageModel(
            role: OpenAIChatMessageRole.system,
            content: [
              OpenAIChatCompletionChoiceMessageContentItemModel.text(
                systemPrompt,
              ),
            ],
          ),
          OpenAIChatCompletionChoiceMessageModel(
            role: OpenAIChatMessageRole.user,
            content: [
              OpenAIChatCompletionChoiceMessageContentItemModel.text(
                text,
              ),
            ],
          ),
        ],
      );

      final aiMsg =
          response.choices.first.message.content?.map((e) => e.text).join('') ??
              'ごめん、ちょっと考えがまとまらなくなっちゃった。';

      if (mounted) {
        setState(() {
          _testMessages.add({'role': 'ai', 'content': aiMsg});
          _isLoadingChat = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testMessages.add({
            'role': 'ai',
            'content': '（エラー：通信環境かAPIキーを確認してください）',
          });
          _isLoadingChat = false;
        });
      }
    }
  }

  void _onUseThisImage() {
    setState(() {
      _finalImagePath = _tempPreviewPath;
      _finalImageAssetPath = _tempPreviewPath;
      _isLocalFile = false;
      _isPopupVisible = false;
    });
  }

  void _onRedo() {
    setState(() {
      _hasGeneratedTemp = false;
      _tempPreviewPath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: null,
      body: AnimatedBackground(
        child: Stack(
          children: [
            // Main content
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row with Close Button and Centered Title
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 20,
                    ), // Spacing between header and content
                    child: SizedBox(
                      width: double.infinity,
                      height: 44, // Slightly shorter for tighter look
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            left: 0,
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(
                                Icons.close,
                                color: isDark ? Colors.white70 : Colors.black54,
                                size: 22,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ),
                          Text(
                            'パートナーの詳細設定',
                            style: TextStyle(
                              fontSize:
                                  16, // User said "a bit bigger than section title (14)"
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  _buildSectionTitle('現在のアイコン'),
                  // Image & Buttons Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Placeholder
                      Stack(
                        children: [
                          Container(
                            height: 240,
                            width: 160,
                            decoration: BoxDecoration(
                              color: Colors.transparent, // 背景を透明に
                              borderRadius: BorderRadius.circular(16),
                              image: _finalImagePath != null
                                  ? (_isLocalFile
                                        ? DecorationImage(
                                            image: FileImage(
                                              File(_finalImagePath!),
                                            ),
                                            fit: BoxFit.cover,
                                          )
                                        : DecorationImage(
                                            image: AssetImage(_finalImagePath!),
                                            fit: BoxFit.cover,
                                          ))
                                  : null,
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.15)
                                    : Colors.black.withOpacity(0.1),
                                width: 1.5,
                              ),
                            ),
                            child: _finalImagePath == null
                                ? Center(
                                    child: Icon(
                                      Icons.face,
                                      color: isDark
                                          ? Colors.white24
                                          : Colors.black12,
                                      size: 48,
                                    ),
                                  )
                                : null,
                          ),
                          if (_finalImagePath != null)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: _onDeleteImage,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                        ],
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
                              onPressed: _onUploadPressed,
                              icon: Icons.upload,
                              label: 'アップロード',
                              color: isDark ? Colors.white60 : Colors.black45,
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
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withOpacity(0.15),
                        width: 1.5,
                      ),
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
                            color: Colors.transparent, // ここも透明に
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (isDark ? Colors.white : Colors.black)
                                  .withOpacity(0.1),
                              width: 1.0,
                            ),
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
                                        ? (isDark
                                              ? Colors.white.withOpacity(0.1)
                                              : Colors.black.withOpacity(0.05))
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: isUser
                                        ? null
                                        : Border.all(
                                            color:
                                                (isDark
                                                        ? Colors.white
                                                        : Colors.black)
                                                    .withOpacity(0.15),
                                          ),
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
                      onPressed: _onRegisterCharacter,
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
                  color: isDark ? const Color(0xFF121212) : Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? Colors.white.withOpacity(0.2)
                          : Colors.black.withOpacity(0.1),
                      width: 1.5,
                    ),
                  ),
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
                      side: BorderSide(
                        color: isDark ? Colors.white24 : Colors.black12,
                      ),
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

    return Column(
      children: [
        // Header with Close Button
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AIで理想の姿を生成',
                style: TextStyle(
                  fontSize: 18, // Reduced slightly to make room for tabs
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _isPopupVisible = false),
                icon: Icon(
                  Icons.close,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ),
        ),

        // Custom Tab Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.05),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(child: _buildTabButton(0, '画像生成', isDark)),
                Expanded(child: _buildTabButton(1, '画像編集', isDark)),
              ],
            ),
          ),
        ),

        Expanded(
          child: _activeTabIndex == 0
              ? _buildGenerateTabContent(isDark)
              : _buildEditTabContent(isDark),
        ),
      ],
    );
  }

  Widget _buildTabButton(int index, String label, bool isDark) {
    final isSelected = _activeTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _activeTabIndex = index),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected
                  ? (isDark ? Colors.white : Colors.black)
                  : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected
                ? (isDark ? Colors.white : Colors.black)
                : (isDark ? Colors.white38 : Colors.black38),
          ),
        ),
      ),
    );
  }

  Widget _buildEditTabContent(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('編集する写真'),
          _buildSingleImagePicker(isDark),
          const SizedBox(height: 24),
          _buildSectionTitle('どんな見た目に編集する？'),
          _buildTextField(
            _promptController,
            '例: 髪の色を青に変えて、笑顔にして...',
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          _buildStartGenerationButton(isDark),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildGenerateTabContent(bool isDark) {
    final referenceOptions = ['髪型', '顔', 'カラー', '構図', '服装'];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('素材にする写真（任意）'),
          _buildSingleImagePicker(isDark),
          const SizedBox(height: 24),
          _buildSectionTitle('どんな見た目にする？'),
          _buildTextField(
            _promptController,
            '例: 落ち着いた雰囲気の読書好きの少女...',
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('どの要素を参考にしますか？'),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: referenceOptions.map((opt) {
              final isSelected = _selectedReferenceFeatures.contains(opt);
              return FilterChip(
                label: Text(opt),
                selected: isSelected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedReferenceFeatures.add(opt);
                    } else {
                      _selectedReferenceFeatures.remove(opt);
                    }
                  });
                },
                backgroundColor: Colors.transparent,
                selectedColor: isDark
                    ? Colors.white.withOpacity(0.2)
                    : Colors.black.withOpacity(0.1),
                checkmarkColor: isDark ? Colors.white : Colors.black,
                showCheckmark: true,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark
                              ? Colors.white.withOpacity(0.15)
                              : Colors.black.withOpacity(0.1)),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? (isDark ? Colors.white : Colors.black)
                      : (isDark ? Colors.white70 : Colors.black87),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          _buildSectionTitle('独自のこだわりがあれば入力'),
          _buildTextField(
            _additionalController,
            '例: 目を少し大きく、微笑んでいる表情に...',
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          _buildStartGenerationButton(isDark),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSingleImagePicker(bool isDark) {
    return GestureDetector(
      onTap: () async {
        final picker = ImagePicker();
        final image = await picker.pickImage(source: ImageSource.gallery);
        if (image != null) {
          setState(() {
            _selectedSourceImage = image.path;
          });
        }
      },
      child: Container(
        height: 120,
        width: 120,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.15)
                : Colors.black.withOpacity(0.1),
            width: 1.5,
          ),
          image: _selectedSourceImage != null
              ? DecorationImage(
                  image: _selectedSourceImage!.startsWith('assets/')
                      ? AssetImage(_selectedSourceImage!)
                      : FileImage(File(_selectedSourceImage!)) as ImageProvider,
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: _selectedSourceImage == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: isDark ? Colors.white38 : Colors.black38,
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '写真を添付',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.white.withOpacity(0.4)
                          : Colors.black.withOpacity(0.4),
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildStartGenerationButton(bool isDark) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _onStartGeneration,
        icon: const Icon(Icons.brush, size: 18),
        label: const Text(
          '画像を生成する',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? Colors.white : Colors.black,
          foregroundColor: isDark ? Colors.black : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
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
          elevation: 0,
          side: isDark
              ? null
              : BorderSide(color: Colors.black.withOpacity(0.1)),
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
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white60 : Colors.black87,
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
        hintStyle: TextStyle(
          color: isDark
              ? Colors.white.withOpacity(0.3)
              : Colors.black.withOpacity(0.3),
          fontSize: 14,
        ),
        filled: true,
        fillColor: Colors.transparent,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withOpacity(0.15)
                : Colors.black.withOpacity(0.1),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white : Colors.black,
            width: 2.0,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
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
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.15)
              : Colors.black.withOpacity(0.1),
          width: 1.5,
        ),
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
