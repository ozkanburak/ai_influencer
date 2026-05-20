import 'dart:io';
import 'package:path_provider/path_provider.dart';

class AppDocDir {
  static String? _path;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _path = dir.path;
  }

  /// Eğer kaydedilen dosya yolu (absolute path) eski simülatör/cihaz dizininde kalmışsa,
  /// sadece dosya adını alıp güncel dizinle birleştirir.
  static String resolveImagePath(String savedPath) {
    if (savedPath.trim().isEmpty) return savedPath;
    if (savedPath.startsWith('http')) return savedPath;
    if (_path == null) return savedPath;

    final fileName = savedPath.split('/').last;
    final candidateDirs = savedPath.contains('/generated_images/')
        ? const ['generated_images', 'user_faces']
        : const ['user_faces', 'generated_images'];

    // Eğer güncellenen yolda dosya varsa onu dön, yoksa eskisini dön.
    for (final dir in candidateDirs) {
      final updatedPath = '$_path/$dir/$fileName';
      if (File(updatedPath).existsSync()) {
        return updatedPath;
      }
    }

    return savedPath;
  }
}
