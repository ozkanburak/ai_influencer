import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

enum ImageSaveStatus { saved, permissionDenied, permissionPermanentlyDenied }

class ImageSaveResult {
  const ImageSaveResult({
    required this.status,
    this.errorMessage,
  });

  final ImageSaveStatus status;
  final String? errorMessage;
}

class ImageExportService {
  const ImageExportService();

  Future<Uint8List> loadImageBytes(String path) async {
    if (path.startsWith('http')) {
      final response = await Dio().get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Failed to download image bytes.');
      }
      return Uint8List.fromList(bytes);
    }

    final file = File(path);
    if (!await file.exists()) {
      throw Exception('Image file is missing on device.');
    }
    return file.readAsBytes();
  }

  Future<ImageSaveResult> saveToGallery(String path) async {
    var status = await Permission.photos.status;
    if (status.isDenied) {
      status = await Permission.photos.request();
    }

    if (status.isPermanentlyDenied || status.isRestricted) {
      return const ImageSaveResult(
        status: ImageSaveStatus.permissionPermanentlyDenied,
      );
    }

    if (!status.isGranted && !status.isLimited) {
      return const ImageSaveResult(status: ImageSaveStatus.permissionDenied);
    }

    try {
      final bytes = await loadImageBytes(path);
      final result = await ImageGallerySaver.saveImage(
        bytes,
        quality: 100,
        name: 'instagen_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (result['isSuccess'] == true) {
        return const ImageSaveResult(status: ImageSaveStatus.saved);
      }

      return ImageSaveResult(
        status: ImageSaveStatus.permissionDenied,
        errorMessage: result['errorMessage']?.toString() ?? 'Save failed.',
      );
    } catch (error) {
      return ImageSaveResult(
        status: ImageSaveStatus.permissionDenied,
        errorMessage: error.toString(),
      );
    }
  }

  /// Video dosyasını galeriye kaydet.
  Future<bool> saveVideoToGallery(String path) async {
    var status = await Permission.photos.status;
    if (status.isDenied) {
      status = await Permission.photos.request();
    }
    if (!status.isGranted && !status.isLimited) return false;

    try {
      String filePath = path;

      // Remote URL ise önce indir
      if (path.startsWith('http')) {
        final response = await Dio().get<List<int>>(
          path,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = response.data;
        if (bytes == null || bytes.isEmpty) return false;

        final tempDir = Directory.systemTemp;
        final tempFile = File(
          '${tempDir.path}/instagen_video_${DateTime.now().millisecondsSinceEpoch}.mp4',
        );
        await tempFile.writeAsBytes(bytes);
        filePath = tempFile.path;
      }

      final result = await ImageGallerySaver.saveFile(filePath);
      return result['isSuccess'] == true;
    } catch (_) {
      return false;
    }
  }
}
