import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'ai_service.dart';

part 'image_ai_service.g.dart';

@riverpod
class ImageAiService extends _$ImageAiService {
  @override
  void build() {}

  /// 内部用: 画像分析（Gemini）用のプロンプトを構築
  String _buildAnalysisPrompt({required List<String> referenceFeatures}) {
    final featuresText = referenceFeatures.isEmpty ? '画像全体' : referenceFeatures.join(', ');
    
    return "この画像から、**以下の指定された要素のみ**を分析して画像生成用のキーワードを抽出してください。\n"
           "指定された要素：$featuresText。\n"
           "**注意：リストにない要素（背景や他の部位など）については一切言言及しないでください。**\n"
           "出力は日本語でお願いします";
  }

  /// 内部用: 画像生成（Grok）用の最終プロンプトを結合
  String _buildFinalGenerationPrompt({
    String? analysisResult,
    required String userPrompt,
    String? additionalInstructions,
  }) {
    List<String> promptParts = [];
    if (analysisResult != null && analysisResult.isNotEmpty) {
      promptParts.add(analysisResult);
    }
    promptParts.add(userPrompt);
    if (additionalInstructions != null && additionalInstructions.isNotEmpty) {
      promptParts.add(additionalInstructions);
    }
    return promptParts.join(', ');
  }

  /// 画像分析（Gemini）を実行
  Future<String?> analyzeImage({
    required String base64Image,
    required List<String> referenceFeatures,
    String? model,
  }) async {
    final prompt = _buildAnalysisPrompt(referenceFeatures: referenceFeatures);

    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/analyzeImage');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'image': base64Image,
          'prompt': prompt,
          if (model != null) 'model': model,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['text'] as String?;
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
    String? analysisResult,
    required String userPrompt,
    String? additionalInstructions,
    String? model,
    String? aspectRatio,
    String? imageUrl,
  }) async {
    final finalPrompt = _buildFinalGenerationPrompt(
      analysisResult: analysisResult,
      userPrompt: userPrompt,
      additionalInstructions: additionalInstructions,
    );

    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/generateImage');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': finalPrompt,
          if (model != null) 'model': model,
          if (aspectRatio != null) 'aspectRatio': aspectRatio,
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
