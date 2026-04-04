import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../presentation/pages/image_crop_page.dart';
import '../../features/character/domain/character.dart';

class ImageUtils {
  static final ImagePicker _picker = ImagePicker();

  /// ギャラリーから画像を選んで切り抜く
  static Future<String?> pickAndCropImage(BuildContext context) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
      );

      if (image == null) return null;

      if (!context.mounted) return null;
      return await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => ImageCropPage(
            imageProvider: FileImage(File(image.path)),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error picking or cropping image: $e');
      return null;
    }
  }

  /// 現在のキャラクター画像をベースに切り抜き画面を開く
  static Future<String?> cropCurrentCharacter(BuildContext context, Character character) async {
    try {
      final path = character.imageAssetPath;
      debugPrint('ImageUtils: cropCurrentCharacter path: $path');
      if (path == null || path.isEmpty) {
        debugPrint('ImageUtils: path is null or empty, falling back to picker');
        return await pickAndCropImage(context);
      }

      final ImageProvider provider = path.startsWith('assets/')
          ? AssetImage(path)
          : FileImage(File(path));

      debugPrint('ImageUtils: pushing ImageCropPage');
      if (!context.mounted) return null;
      return await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => ImageCropPage(
            imageProvider: provider,
            title: 'アイコンを合わせる',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error cropping current character: $e');
      return null;
    }
  }
}
