import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'ai_service.dart';

part 'image_ai_service.g.dart';

@riverpod
class ImageAiService extends _$ImageAiService {
  @override
  void build() {}

  static const _qualityTags =
      'masterpiece, best quality, ultra-detailed, high-definition digital art, modern high-quality anime illustration, cutting-edge detailed anime style, clean line work, intricate textures (lace, ruffles, metallic ornaments), glossy hair, detailed eyes, soft natural lighting, dynamic composition, cinematic perspective, crisp sharp focus';

  /// 内部用: 画像分析（Gemini）用のプロンプトを構築
  String _buildAnalysisPrompt({
    required List<String> referenceFeatures,
    required String userPrompt,
    String? additionalInstructions,
  }) {
    final featuresText = referenceFeatures.isEmpty
        ? '画像全体'
        : referenceFeatures.join(', ');

    return """
あなたはプロの画像生成プロンプトエンジニアです。
提供された画像と、ユーザーの以下の指示を組み合わせて、最高品質の画像生成用プロンプトを作成してください。

【ユーザーの指示】
$userPrompt
${additionalInstructions ?? ""}

【画像から取り入れる要素】
$featuresText

【出力ルール】
1. 出力は**英語のみ**にしてください。
2. 個々の要素（特徴、スタイル、ライティングなど）を**カンマ「, 」で区切ったタグ形式**のリストにしてください。
3. 画像から指定された要素を分析し、ユーザーの指示と矛盾しないように融合させてください。
4. 自然な文章ではなく、キーワードの羅列（Stable DiffusionやMidjourneyのプロンプト形式）にしてください。
5. 出力はプロンプトそのもののみ（余計な解説は不要）にしてください。
""";
  }

  /// 内部用: 画像生成（Grok）用の最終プロンプトを結合
  String _buildFinalGenerationPrompt({required String result}) {
    // すでにGemini側で完成されたプロンプトが返ってくる前提なので、そのまま返す
    return result;
  }

  /// 画像分析（Gemini）を実行
  Future<String?> analyzeImage({
    required String base64Image,
    required List<String> referenceFeatures,
    required String userPrompt,
    String? additionalInstructions,
    String? model,
  }) async {
    final prompt = _buildAnalysisPrompt(
      referenceFeatures: referenceFeatures,
      userPrompt: userPrompt,
      additionalInstructions: additionalInstructions,
    );

    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/analyzeImage');

    try {
      // 認証トークンの取得
      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'image': base64Image,
          'prompt': prompt,
          'model': model ?? 'gemini-2.5-flash-lite',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiResult = data['text'] as String?;
        if (aiResult != null) {
          return '$_qualityTags, $aiResult';
        }
        return aiResult;
      } else {
        print('Image Analysis Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Image Analysis Error: $e');
      return null;
    }
  }

  /// 画像生成（Grok）を実行
  Future<String?> generateImage({
    required String prompt,
    String? model,
    String? aspectRatio,
    String? resolution,
    String? imageUrl,
  }) async {
    final finalPrompt = _buildFinalGenerationPrompt(result: prompt);

    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/generateImage');

    try {
      // 認証トークンの取得
      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'prompt': finalPrompt,
          if (model != null) 'model': model,
          if (aspectRatio != null) 'aspectRatio': aspectRatio,
          'resolution': resolution ?? '2k',
          if (imageUrl != null) 'image_url': imageUrl,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['b64_json'] as String?;
      } else {
        print('Image Generation Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Image Generation Error: $e');
      return null;
    }
  }
}
