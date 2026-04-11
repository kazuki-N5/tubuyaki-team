import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'ai_service.dart';

part 'image_ai_service.g.dart';

@riverpod
class ImageAiService extends _$ImageAiService {
  @override
  void build() {}

  Future<String?> analyzeImage({
    required String base64Image,
    required String prompt,
  }) async {
    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/analyzeImage');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'image': base64Image,
          'prompt': prompt,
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

  Future<String?> generateImage({
    required String prompt,
    String? model,
    String? aspectRatio,
    String? imageUrl,
  }) async {
    final config = ref.read(aiConfigProvider);
    final url = Uri.parse('${config.cloudFunctionsBaseUrl}/generateImage');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': prompt,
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
