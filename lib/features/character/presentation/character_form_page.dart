import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tubuyaki/core/presentation/widgets/tubuyaki_dialog.dart';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:tubuyaki/core/presentation/widgets/animated_background.dart';
import 'package:tubuyaki/features/character/data/character_repository.dart';
import 'package:tubuyaki/features/character/domain/character.dart';
import 'package:tubuyaki/core/ai/image_ai_service.dart';
import 'package:tubuyaki/core/credit/credit_service.dart';
import 'package:tubuyaki/features/auth/presentation/login_page.dart';
import 'package:tubuyaki/features/premium/presentation/purchase_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CharacterFormPage extends HookConsumerWidget {
  final Character? character;
  const CharacterFormPage({super.key, this.character});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Controllers for the main form
    final nameController = useTextEditingController();
    final personalityController = useTextEditingController();
    final relationshipController = useTextEditingController();

    // Controllers for image generation
    final promptController = useTextEditingController();
    final additionalController = useTextEditingController();

    // final selectedRelationship = useState('友達'); // Controllerに変更
    final selectedTone = useState('丁寧・敬語');


    final finalImagePath = useState<String?>(null); // cropped icon path
    final sourceOriginalPath = useState<String?>(null); // original image path
    final finalImageAssetPath = useState<String?>(null); // asset path (for generation simulation)
    final tempPreviewPath = useState<String?>(null);
    final selectedSourceImage = useState<String?>(null);
    final isLocalFile = useState(false); // Whether _finalImagePath is local or asset

    final selectedReferenceFeatures = useState<List<String>>([]);
    final activeTabIndex = useState(0);
    final isPopupVisible = useState(false);
    final isGenerating = useState(false);
    final generationMessage = useState('画像を生成しています...');
    final hasGeneratedTemp = useState(false);

    useEffect(() {
      if (character != null) {
        final char = character!;
        nameController.text = char.name;
        relationshipController.text = char.relationship ?? '友達';
        selectedTone.value = char.tone;
        personalityController.text = char.personality;

        finalImagePath.value = char.iconPath;
        sourceOriginalPath.value = char.imageAssetPath;
        isLocalFile.value =
            char.imageAssetPath != null &&
            !char.imageAssetPath!.startsWith('assets/');
      }
      return null;
    }, []);

    const relationships = [
      '友達',
      '先輩',
      '幼馴染',
      '専属秘書',
      '妹/弟',
      '恋人',
      '師匠',
    ];
    const tones = [
      '丁寧・敬語',
      'フレンドリー・タメ口',
      'お姉さん/お兄さん風',
      'クール・論理的',
      '甘えん坊',
      'ガサツ',
    ];
    const personalityTags = [
      '優しい',
      'ツンデレ',
      '真面目',
      'お調子者',
      'ミステリアス',
      '情熱的',
      '冷静',
      '天然',
    ];

    void onAddPersonalityTag(String tag) {
      final currentText = personalityController.text;
      if (currentText.isEmpty) {
        personalityController.text = tag;
      } else {
        if (currentText.endsWith(' ') || currentText.endsWith('、') || currentText.endsWith('。')) {
          personalityController.text = '$currentText$tag';
        } else {
          personalityController.text = '$currentText、$tag';
        }
      }
    }

    void onAddRelationshipTag(String tag) {
      final currentText = relationshipController.text;
      if (currentText.isEmpty || currentText == '友達') {
        relationshipController.text = tag;
      } else {
        if (currentText.endsWith(' ') || currentText.endsWith('、') || currentText.endsWith('。')) {
          relationshipController.text = '$currentText$tag';
        } else {
          relationshipController.text = '$currentText、$tag';
        }
      }
    }

    void onGeneratePressed() {
      isPopupVisible.value = true;
      hasGeneratedTemp.value = false;
      tempPreviewPath.value = null;
    }

    void onStartGeneration() async {
      // 1. 認証チェック
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
        }
        return;
      }

      // 2. ピースチェック
      final creditAsync = ref.read(creditServiceProvider);
      final currentPieces = creditAsync.value ?? 0;
      final requiredPieces = activeTabIndex.value == 0 ? 4 : 8;
      
      // ピース情報がまだ読み込まれていない場合は、安全のため0として扱わず、
      // 完全にエラーかつデータなしの場合のみ購入ページへ飛ばす
      if (currentPieces < requiredPieces && !creditAsync.isLoading) {
        if (context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchasePage()));
        }
        return;
      }

      if (promptController.text.isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('見た目の説明を入力してください')));
        return;
      }

      isGenerating.value = true;
      generationMessage.value = 'AIプロンプト作成中...';

      try {
        String? sourceImageB64;

        if (selectedSourceImage.value != null) {
          final bytes = await File(selectedSourceImage.value!).readAsBytes();
          sourceImageB64 = base64Encode(bytes);
        }

        String? finalPrompt;

        if (activeTabIndex.value == 0) {
          // 画像分析 + プロンプト生成（Gemini）
          if (sourceImageB64 != null) {
            finalPrompt =
                await ref.read(imageAiServiceProvider.notifier).analyzeImage(
                      base64Image: sourceImageB64,
                      referenceFeatures: selectedReferenceFeatures.value,
                      userPrompt: promptController.text,
                      additionalInstructions: additionalController.text,
                    );
          } else {
            isGenerating.value = false;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('分析する写真を選択してください')),
            );
            return;
          }
        } else {
          // 画像編集：ユーザーの指示をそのままプロンプトにする
          finalPrompt = promptController.text;
        }

        if (finalPrompt == null || finalPrompt.isEmpty) {
          isGenerating.value = false;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('プロンプトの作成に失敗しました')),
          );
          return;
        }

        // 生成プロセスへ
        generationMessage.value = '画像を生成中...';

        final resultB64 = await ref.read(imageAiServiceProvider.notifier).generateImage(
              prompt: finalPrompt,
              aspectRatio: '9:19.5',
              imageUrl: activeTabIndex.value == 1 ? sourceImageB64 : null,
            );

        if (resultB64 == null) {
          isGenerating.value = false;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('画像の生成に失敗しました')),
          );
          return;
        }

        // 生成された画像を一時ファイルに保存
        final bytes = base64Decode(resultB64);
        final tempDir = await getTemporaryDirectory();
        final tempFile = File(p.join(tempDir.path, 'generated_${DateTime.now().millisecondsSinceEpoch}.png'));
        await tempFile.writeAsBytes(bytes);

        if (context.mounted) {
          isGenerating.value = false;
          tempPreviewPath.value = tempFile.path;
          hasGeneratedTemp.value = true;
        }
      } catch (e) {
        if (context.mounted) {
          isGenerating.value = false;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('エラーが発生しました: $e')));
        }
      }
    }

    void onDeleteImage() {
      TubuyakiDialog.show(
        context: context,
        title: '画像を削除',
        message: 'この画像を削除してもよろしいですか？',
        confirmLabel: '削除する',
        cancelLabel: 'キャンセル',
        confirmColor: Colors.redAccent,
        icon: Icons.image_not_supported_rounded,
        onConfirm: () {
          finalImagePath.value = null;
          finalImageAssetPath.value = null;
          isLocalFile.value = false;
          Navigator.pop(context, true);
        },
      );
    }

    Future<void> onUploadPressed() async {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final appDocDir = await getApplicationDocumentsDirectory();
      final originalFileName =
          'original_${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
      final originalLocalPath = p.join(appDocDir.path, originalFileName);
      await File(image.path).copy(originalLocalPath);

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

      final iconFileName =
          'custom_icon_${DateTime.now().millisecondsSinceEpoch}${p.extension(croppedFile.path)}';
      final iconLocalPath = p.join(appDocDir.path, iconFileName);
      await File(croppedFile.path).copy(iconLocalPath);

      sourceOriginalPath.value = originalLocalPath;
      finalImagePath.value = iconLocalPath;
      isLocalFile.value = true;
    }

    void onRegisterCharacter() async {
      final char = Character(
        id: character?.id ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: nameController.text.isEmpty ? 'カスタムパートナー' : nameController.text,
        tone: selectedTone.value,
        personality: personalityController.text,
        type: 'custom',
        imageAssetPath: sourceOriginalPath.value ?? finalImageAssetPath.value,
        iconPath: finalImagePath.value,
        relationship: relationshipController.text,
      );

      await ref.read(customCharactersNotifierProvider.notifier).save(char);
      ref.read(characterRepositoryProvider.notifier).switchCharacter(char);

      Navigator.of(context).popUntil((route) => route.isFirst);
    }

    void onUseThisImage() {
      finalImagePath.value = tempPreviewPath.value;
      finalImageAssetPath.value = tempPreviewPath.value;
      isLocalFile.value = true;
      isPopupVisible.value = false;
    }

    void onRedo() {
      hasGeneratedTemp.value = false;
      tempPreviewPath.value = null;
    }

    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: null,
      body: AnimatedBackground(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 44,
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
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildSectionTitle(context, '現在のアイコン'),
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
                              image: finalImagePath.value != null
                                  ? (isLocalFile.value
                                      ? DecorationImage(
                                          image: FileImage(
                                            File(finalImagePath.value!),
                                          ),
                                          fit: BoxFit.cover,
                                        )
                                      : DecorationImage(
                                          image: AssetImage(
                                            finalImagePath.value!,
                                          ),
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
                            child: finalImagePath.value == null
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
                          if (finalImagePath.value != null)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: onDeleteImage,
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
                      Expanded(
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            _buildActionButton(
                              context,
                              onPressed: onGeneratePressed,
                              icon: Icons.brush,
                              label: '画像を生成',
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            const SizedBox(height: 16),
                            _buildActionButton(
                              context,
                              onPressed: onUploadPressed,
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
                  _buildSectionTitle(context, 'お名前'),
                  _buildTextField(context, nameController, 'パートナーの名前を入力'),
                  const SizedBox(height: 24),
                  _buildSectionTitle(context, '関係性'),
                  _buildTextField(
                    context,
                    relationshipController,
                    '例: 幼馴染、頼れる先輩など',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: relationships.map((tag) {
                      return ActionChip(
                        label: Text(tag),
                        onPressed: () => onAddRelationshipTag(tag),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                        labelStyle: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: 12,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(height: 24),
                  _buildSectionTitle(context, '口調のプリセット'),
                  _buildDropdown(
                    context,
                    selectedTone.value,
                    tones,
                    (val) => selectedTone.value = val!,
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle(context, '自由記述（こだわり）'),
                  _buildTextField(
                    context,
                    personalityController,
                    '例: たまに語尾に「〜だぞ」とつける。',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: personalityTags.map((tag) {
                      return ActionChip(
                        label: Text(tag),
                        onPressed: () => onAddPersonalityTag(tag),
                        backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                        labelStyle: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: 12,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onRegisterCharacter,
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
            if (isPopupVisible.value)
              GestureDetector(
                onTap: () => isPopupVisible.value = false,
                child: Container(color: Colors.black26),
              ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.decelerate,
              left: 0,
              right: 0,
              bottom: isPopupVisible.value ? 0 : -size.height * 0.7,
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
                child: _buildPopupContent(
                  context,
                  size,
                  isGenerating: isGenerating,
                  generationMessage: generationMessage,
                  hasGeneratedTemp: hasGeneratedTemp,
                  tempPreviewPath: tempPreviewPath,
                  activeTabIndex: activeTabIndex,
                  isPopupVisible: isPopupVisible,
                  promptController: promptController,
                  additionalController: additionalController,
                  selectedSourceImage: selectedSourceImage,
                  selectedReferenceFeatures: selectedReferenceFeatures,
                  onStartGeneration: onStartGeneration,
                  onRedo: onRedo,
                  onUseThisImage: onUseThisImage,
                  ref: ref,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopupContent(
    BuildContext context,
    Size size, {
    required ValueNotifier<bool> isGenerating,
    required ValueNotifier<String> generationMessage,
    required ValueNotifier<bool> hasGeneratedTemp,
    required ValueNotifier<String?> tempPreviewPath,
    required ValueNotifier<int> activeTabIndex,
    required ValueNotifier<bool> isPopupVisible,
    required TextEditingController promptController,
    required TextEditingController additionalController,
    required ValueNotifier<String?> selectedSourceImage,
    required ValueNotifier<List<String>> selectedReferenceFeatures,
    required VoidCallback onStartGeneration,
    required VoidCallback onRedo,
    required VoidCallback onUseThisImage,
    required WidgetRef ref,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isGenerating.value) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.grey),
            const SizedBox(height: 24),
            Text(
              generationMessage.value,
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

    if (hasGeneratedTemp.value) {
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
                child: tempPreviewPath.value!.startsWith('assets/')
                    ? Image.asset(tempPreviewPath.value!, fit: BoxFit.cover)
                    : Image.file(
                        File(tempPreviewPath.value!),
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onRedo,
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
                    onPressed: onUseThisImage,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AIで理想の姿を生成',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                onPressed: () => isPopupVisible.value = false,
                icon: Icon(
                  Icons.close,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ),
        ),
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
                Expanded(
                  child: _buildTabButton(0, '画像生成', isDark,
                      activeTabIndex: activeTabIndex),
                ),
                Expanded(
                  child: _buildTabButton(1, '画像編集', isDark,
                      activeTabIndex: activeTabIndex),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: activeTabIndex.value == 0
              ? _buildGenerateTabContent(
                  context,
                  isDark,
                  promptController: promptController,
                  additionalController: additionalController,
                  selectedSourceImage: selectedSourceImage,
                  selectedReferenceFeatures: selectedReferenceFeatures,
                  onStartGeneration: onStartGeneration,
                )
              : _buildEditTabContent(
                  context,
                  isDark,
                  promptController: promptController,
                  selectedSourceImage: selectedSourceImage,
                  onStartGeneration: onStartGeneration,
                ),
        ),
      ],
    );
  }

  Widget _buildTabButton(
    int index,
    String label,
    bool isDark, {
    required ValueNotifier<int> activeTabIndex,
  }) {
    final isSelected = activeTabIndex.value == index;
    return GestureDetector(
      onTap: () => activeTabIndex.value = index,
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

  Widget _buildEditTabContent(
    BuildContext context,
    bool isDark, {
    required TextEditingController promptController,
    required ValueNotifier<String?> selectedSourceImage,
    required VoidCallback onStartGeneration,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(context, '編集する写真'),
          _buildSingleImagePicker(context, isDark,
              selectedSourceImage: selectedSourceImage),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'どんな見た目に編集する？'),
          _buildTextField(
            context,
            promptController,
            '例: 髪の色を青に変えて、笑顔にして...',
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          _buildStartGenerationButton(context, isDark,
              onStartGeneration: onStartGeneration, isEditMode: true),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildGenerateTabContent(
    BuildContext context,
    bool isDark, {
    required TextEditingController promptController,
    required TextEditingController additionalController,
    required ValueNotifier<String?> selectedSourceImage,
    required ValueNotifier<List<String>> selectedReferenceFeatures,
    required VoidCallback onStartGeneration,
  }) {
    final referenceOptions = [
      '全体',
      '顔',
      '髪型',
      '服装',
      'カラー',
      '構図',
      '背景',
      'ライティング',
      'ポーズ',
      '画風',
      '小物',
      '雰囲気',
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(context, '素材にする写真（任意）'),
          _buildSingleImagePicker(context, isDark,
              selectedSourceImage: selectedSourceImage),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'どんな見た目にする？'),
          _buildTextField(
            context,
            promptController,
            '例: 落ち着いた雰囲気の読書好きの少女...',
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'どの要素を参考にしますか？'),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: referenceOptions.map((opt) {
              final isSelected = selectedReferenceFeatures.value.contains(opt);
              return FilterChip(
                label: Text(opt),
                selected: isSelected,
                onSelected: (val) {
                  if (val) {
                    selectedReferenceFeatures.value = [
                      ...selectedReferenceFeatures.value,
                      opt
                    ];
                  } else {
                    selectedReferenceFeatures.value = selectedReferenceFeatures
                        .value
                        .where((e) => e != opt)
                        .toList();
                  }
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
          _buildSectionTitle(context, '独自のこだわりがあれば入力'),
          _buildTextField(
            context,
            additionalController,
            '例: 目を少し大きく、微笑んでいる表情に...',
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          _buildStartGenerationButton(context, isDark,
              onStartGeneration: onStartGeneration, isEditMode: false),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSingleImagePicker(
    BuildContext context,
    bool isDark, {
    required ValueNotifier<String?> selectedSourceImage,
  }) {
    return GestureDetector(
      onTap: () async {
        final picker = ImagePicker();
        final image = await picker.pickImage(source: ImageSource.gallery);
        if (image != null) {
          selectedSourceImage.value = image.path;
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
          image: selectedSourceImage.value != null
              ? DecorationImage(
                  image: selectedSourceImage.value!.startsWith('assets/')
                      ? AssetImage(selectedSourceImage.value!)
                      : FileImage(
                          File(selectedSourceImage.value!),
                        ) as ImageProvider,
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: selectedSourceImage.value == null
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

  Widget _buildStartGenerationButton(
    BuildContext context,
    bool isDark, {
    required VoidCallback onStartGeneration,
    required bool isEditMode,
  }) {
    final cost = isEditMode ? 8 : 4;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onStartGeneration,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? Colors.white : Colors.black,
          foregroundColor: isDark ? Colors.black : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.brush, size: 18),
            const SizedBox(width: 8),
            const Text(
              '画像を生成する',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? Colors.black.withOpacity(0.1) : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? Colors.black12 : Colors.white24,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$cost',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.black87 : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  SvgPicture.asset(
                    'assets/icons/piece.svg',
                    width: 14,
                    height: 14,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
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
          side: isDark ? null : BorderSide(color: Colors.black.withOpacity(0.1)),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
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
    BuildContext context,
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
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildDropdown(
    BuildContext context,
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
