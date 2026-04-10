import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'ai_service.dart';

part 'image_ai_service.g.dart';

@riverpod
class ImageAiService extends _$ImageAiService {
  @override
  void build() {}

  Future<String?> generateImage({
    required String prompt,
    String? model,
    String? aspectRatio,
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
