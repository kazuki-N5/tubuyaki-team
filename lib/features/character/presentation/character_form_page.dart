import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:tubuyaki/core/presentation/widgets/animated_background.dart';
import 'package:tubuyaki/core/services/ai_service.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';

class CharacterFormPage extends ConsumerStatefulWidget {
  const CharacterFormPage({super.key});

  @override
  ConsumerState<CharacterFormPage> createState() => _CharacterFormPageState();
}

class _CharacterFormPageState extends ConsumerState<CharacterFormPage> {
  final _nameController = TextEditingController();
  final _testChatController = TextEditingController();
  final _freeDescriptionController = TextEditingController();
  final _additionalController = TextEditingController();

  String _selectedRelationship = '友達';
  String _selectedTone = '普通';
  final List<String> _selectedPersonalityTags = [];
  final List<Map<String, String>> _testMessages = [];

  String? _finalImagePath;
  String? _finalImageAssetPath;
  String? _tempPreviewPath;
  bool _isLocalFile = false;
  bool _isLoadingChat = false;

  bool _isPopupVisible = false;
  bool _isGenerating = false;
  bool _hasGeneratedTemp = false;
  bool _isSaving = false;
  String? _selectedSourceImage;
  final List<String> _selectedReferenceFeatures = [];


  final ImagePicker _picker = ImagePicker();

  final List<String> _relationships = ['友達', '恋人', '家族', 'お姉さん', '後輩'];
  final List<String> _personalityTags = ['優しい', '冷静', 'ツンデレ', '包容力', '知的', '情熱的', 'ミステリアス', '照れ屋'];
  final List<String> _tones = ['敬語', 'タメ口', 'おっとり', 'ぶっきらぼう', '普通'];

  @override
  void dispose() {
    _nameController.dispose();
    _testChatController.dispose();
    _freeDescriptionController.dispose();
    _additionalController.dispose();
    super.dispose();
  }

  Future<void> _onStartGeneration() async {
    setState(() {
      _isGenerating = true;
      _hasGeneratedTemp = false;
    });

    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() {
        _isGenerating = false;
        _hasGeneratedTemp = true;
        _tempPreviewPath = 'assets/oneesann.png';
      });
    }
  }

  void _onDeleteImage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('画像を削除'),
        content: const Text('設定した画像を削除してよろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _finalImagePath = null;
                _finalImageAssetPath = null;
                _isLocalFile = false;
              });
              Navigator.pop(context);
            },
            child: const Text('はい', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _onUploadPressed() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: image.path,
      aspectRatio: const CropAspectRatio(ratioX: 2, ratioY: 3),
      uiSettings: [
        AndroidUiSettings(
            toolbarTitle: 'クロップ',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: true),
        IOSUiSettings(
          title: 'クロップ',
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (croppedFile == null) return;

    final appDocDir = await getApplicationDocumentsDirectory();
    final fileName = 'custom_icon_${DateTime.now().millisecondsSinceEpoch}${p.extension(croppedFile.path)}';
    final localPath = p.join(appDocDir.path, fileName);
    
    await File(croppedFile.path).copy(localPath);

    setState(() {
      _finalImagePath = localPath;
      _isLocalFile = true;
    });
  }

  void _onRegisterCharacter() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final char = Character(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.isEmpty ? 'カスタムパートナー' : _nameController.text,
      tone: _selectedTone,
      personality: _freeDescriptionController.text,
      type: 'custom',
      imageAssetPath: _isLocalFile ? null : _finalImageAssetPath,
      iconPath: _isLocalFile ? _finalImagePath : null,
      relationship: _selectedRelationship,
      tags: _selectedPersonalityTags,
    );

    await ref.read(characterRepositoryProvider.notifier).updateCustomCharacter(char);
    await ref.read(characterRepositoryProvider.notifier).switchCharacter(char);
    
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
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

    final systemPrompt = '''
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
      final model = ref.read(aIServiceProvider);
      final response = await model.generateContent([
        Content.text('$systemPrompt\n\nユーザーメッセージ: $text')
      ]);
      
      final aiMsg = response.text ?? 'ごめん、ちょっと考えがまとまらなくなっちゃった。';

      if (mounted) {
        setState(() {
          _testMessages.add({'role': 'ai', 'content': aiMsg});
          _isLoadingChat = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testMessages.add({'role': 'ai', 'content': '（エラー：通信環境かAPIキーを確認してください）'});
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
      appBar: AppBar(
        title: const Text('パートナーの詳細設定'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      body: AnimatedBackground(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 100, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('現在のアイコン'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          Container(
                            height: 240,
                            width: 160,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              image: _finalImagePath != null
                                  ? (_isLocalFile 
                                      ? DecorationImage(image: FileImage(File(_finalImagePath!)), fit: BoxFit.cover)
                                      : DecorationImage(image: AssetImage(_finalImagePath!), fit: BoxFit.cover))
                                  : null,
                              border: Border.all(
                                color: (isDark ? Colors.white : Colors.black).withOpacity(0.1),
                                width: 1.5,
                              ),
                            ),
                            child: _finalImagePath == null
                                ? Center(
                                    child: Icon(
                                      Icons.person_add_outlined,
                                      color: isDark ? Colors.white24 : Colors.black12,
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
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.4),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.delete, color: Colors.white, size: 20),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          children: [
                            const SizedBox(height: 10),
                            _buildActionButton(
                              onPressed: _onUploadPressed,
                              icon: Icons.photo_library,
                              label: '写真をアップロード',
                            ),
                            const SizedBox(height: 16),
                            _buildActionButton(
                              onPressed: () => setState(() => _isPopupVisible = true),
                              icon: Icons.brush,
                              label: 'AI画像生成',
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '※縦長の画像がおすすめです',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  _buildSectionTitle('名前'),
                  _buildTextField(_nameController, '例: 陽葵（ひまり）'),
                  const SizedBox(height: 24),

                  _buildSectionTitle('関係性'),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _relationships.map((rel) {
                      final isSelected = _selectedRelationship == rel;
                      return ChoiceChip(
                        label: Text(rel),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) setState(() => _selectedRelationship = rel);
                        },
                        selectedColor: isDark ? Colors.white : Colors.black,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? (isDark ? Colors.black : Colors.white)
                              : (isDark ? Colors.white70 : Colors.black87),
                        ),
                        backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  _buildSectionTitle('性格タグ'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _personalityTags.map((tag) {
                      final isSelected = _selectedPersonalityTags.contains(tag);
                      return FilterChip(
                        label: Text(tag, style: const TextStyle(fontSize: 13)),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedPersonalityTags.add(tag);
                            } else {
                              _selectedPersonalityTags.remove(tag);
                            }
                          });
                        },
                        selectedColor: isDark ? Colors.white : Colors.black,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? (isDark ? Colors.black : Colors.white)
                              : (isDark ? Colors.white70 : Colors.black87),
                        ),
                        backgroundColor: Colors.transparent,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: isSelected
                                ? (isDark ? Colors.white : Colors.black)
                                : (isDark ? Colors.white10 : Colors.black.withOpacity(0.1)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  _buildSectionTitle('口調のプリセット'),
                  _buildToneSelector(),
                  const SizedBox(height: 24),

                  _buildSectionTitle('自由記述（こだわり）'),
                  _buildTextField(
                    _freeDescriptionController,
                    '例: たまに語尾に「〜だぞ」とつける。',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 48),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black).withOpacity(0.15),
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
                          height: 240,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (isDark ? Colors.white : Colors.black).withOpacity(0.1),
                              width: 1.0,
                            ),
                          ),
                          child: ListView.builder(
                            itemCount: _testMessages.length,
                            itemBuilder: (context, index) {
                              final msg = _testMessages[index];
                              final isUser = msg['role'] == 'user';
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  '${isUser ? 'あなた' : _nameController.text.isEmpty ? 'パートナー' : _nameController.text}: ${msg['content']}',
                                  style: TextStyle(
                                    color: isUser ? (isDark ? Colors.white70 : Colors.black54) : (isDark ? Colors.white : Colors.black),
                                    fontSize: 14,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _testChatController,
                          decoration: InputDecoration(
                            hintText: 'なにか送ってみる...',
                            suffixIcon: _isLoadingChat
                                ? const Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey)))
                                : IconButton(onPressed: _sendMessage, icon: const Icon(Icons.send_rounded)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 60),
                  ElevatedButton(
                    onPressed: _onRegisterCharacter,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      minimumSize: const Size(double.infinity, 0),
                    ),
                    child: const Text('パートナーを登録する', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),

            if (_isPopupVisible) ...[
              GestureDetector(
                onTap: () => setState(() => _isPopupVisible = false),
                child: Container(color: Colors.black54),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: size.height * 0.7,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: _buildPopupContent(size),
                ),
              ),
            ],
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
            const Text('画像を生成しています...', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    if (_hasGeneratedTemp) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('生成された画像', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _tempPreviewPath != null ? Image.asset(_tempPreviewPath!, fit: BoxFit.cover) : Container(),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('やり直す', style: TextStyle(color: Colors.grey)),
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
                  fontSize: 20, 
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
        ),
        
        Expanded(
          child: _buildGenerateTabContent(isDark),
        ),
      ],
    );
  }

  Widget _buildGenerateTabContent(bool isDark) {
    final referenceOptions = ['髪型', '顔', 'カラー', '構図', '服装'];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('素材にする写真（任意）'),
          _buildSingleImagePicker(isDark),
          if (_selectedSourceImage != null) ...[
            const SizedBox(height: 28),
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
                  selectedColor: isDark ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.1),
                  checkmarkColor: isDark ? Colors.white : Colors.black,
                  showCheckmark: true,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected 
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1)),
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
          ],
          const SizedBox(height: 28),
          _buildSectionTitle('独自のこだわりがあれば入力'),
          _buildTextField(
            _additionalController,
            '例: 目を少し大きく、微笑んでいる表情に...',
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          _buildStartGenerationButton(isDark),
        ],
      ),
    );
  }


  Widget _buildSingleImagePicker(bool isDark) {
    return GestureDetector(
      onTap: () {
        // UI模擬用に、タップされたら適当なパスを入れる
        setState(() {
          _selectedSourceImage = 'assets/oneesann.png';
        });
      },
      child: Container(
        height: 120,
        width: 120,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1),
            width: 1.5,
          ),
          image: _selectedSourceImage != null
            ? DecorationImage(
                image: AssetImage(_selectedSourceImage!),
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
                    color: isDark ? Colors.white.withOpacity(0.4) : Colors.black.withOpacity(0.4),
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
                    child: const Icon(Icons.edit, color: Colors.white, size: 14),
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
        label: const Text('画像を生成する', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
          side: isDark ? null : BorderSide(color: Colors.black.withOpacity(0.1)),
        ),
      ),
    );
  }

  Widget _buildToneSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _tones.map((tone) {
        final isSelected = _selectedTone == tone;
        return ChoiceChip(
          label: Text(tone),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) setState(() => _selectedTone = tone);
          },
          selectedColor: isDark ? Colors.white : Colors.black,
          labelStyle: TextStyle(
            color: isSelected
                ? (isDark ? Colors.black : Colors.white)
                : (isDark ? Colors.white70 : Colors.black87),
          ),
          backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
        );
      }).toList(),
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
          color: isDark ? Colors.white.withOpacity(0.3) : Colors.black.withOpacity(0.3),
          fontSize: 14,
        ),
        filled: true,
        fillColor: Colors.transparent,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white.withOpacity(0.15) : Colors.black.withOpacity(0.1),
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

}
