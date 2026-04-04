import 'dart:io';
import 'package:flutter/material.dart';
import '../../../features/character/domain/character.dart';

class CharacterIcon extends StatelessWidget {
  final Character character;
  final double size;
  final VoidCallback? onTap;
  final bool isDark;

  const CharacterIcon({
    super.key,
    required this.character,
    this.size = 24,
    this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
          border: Border.all(
            color: isDark ? Colors.white24 : Colors.black12,
            width: size * 0.04,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: size * 0.16,
              offset: Offset(0, size * 0.08),
            ),
          ],
        ),
        child: ClipOval(
          child: _buildImage(),
        ),
      ),
    );
  }

  Widget _buildImage() {
    // 1. まずは切り抜いた「アイコン専用画像」があるかチェック
    final iconPath = character.iconPath;
    if (iconPath != null && iconPath.isNotEmpty) {
      final file = File(iconPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          alignment: Alignment.center, // 切り抜き済みなので真ん中でOK
          errorBuilder: (_, __, ___) => _errorIcon(),
        );
      }
    }

    // 2. なければ元の「アセット画像」などをチェック
    final path = character.imageAssetPath;
    if (path == null || path.isEmpty) {
      return _errorIcon();
    }

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, __, ___) => _errorIcon(),
      );
    } else {
      final file = File(path);
      if (!file.existsSync()) return _errorIcon();
      return Image.file(
        file,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, __, ___) => _errorIcon(),
      );
    }
  }

  Widget _errorIcon() {
    return Icon(
      Icons.face,
      size: size * 0.64,
      color: isDark ? Colors.white70 : Colors.black54,
    );
  }
}
