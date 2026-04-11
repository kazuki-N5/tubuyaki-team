import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ImageCropPage extends HookConsumerWidget {
  final ImageProvider imageProvider;
  final String title;

  const ImageCropPage({
    super.key,
    required this.imageProvider,
    this.title = 'アイコンを切り抜く',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boundaryKey = useMemoized(() => GlobalKey());
    final controller = useTransformationController();

    Future<void> onSave() async {
      try {
        final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary == null) return;

        final image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) return;

        final bytes = byteData.buffer.asUint8List();

        final tempDir = await getTemporaryDirectory();
        final fileName = 'cropped_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsBytes(bytes);

        if (context.mounted) {
          Navigator.pop(context, file.path);
        }
      } catch (e) {
        debugPrint('Error cropping image: $e');
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size.width * 0.8;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 16)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: onSave,
            child: Text(
              '決定',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                '指でズームや移動をして、丸の中に顔を合わせてください',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    key: boundaryKey,
                    child: Container(
                      width: size,
                      height: size,
                      color: isDark ? const Color(0xFF151515) : Colors.grey[200],
                      child: ClipOval(
                        child: InteractiveViewer(
                          transformationController: controller,
                          minScale: 0.1,
                          maxScale: 10.0,
                          boundaryMargin: EdgeInsets.all(size / 2),
                          child: Center(
                            child: Image(
                              image: imageProvider,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: (isDark ? Colors.white : Colors.black).withOpacity(0.2),
                          width: 2,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
