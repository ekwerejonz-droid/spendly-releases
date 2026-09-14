import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'app_logger.dart';

class ImageHelper {
  static final ImageHelper _instance = ImageHelper._internal();
  final ImagePicker _imagePicker = ImagePicker();

  factory ImageHelper() {
    return _instance;
  }

  ImageHelper._internal();

  /// Pick an image from camera or gallery
  Future<String?> pickImage({required bool useCamera}) async {
    try {
      final source = useCamera ? ImageSource.camera : ImageSource.gallery;
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );

      return image?.path;
    } catch (e) {
      AppLogger.error('Error picking image', error: e);
      return null;
    }
  }

  /// Get file size in bytes
  Future<int?> getFileSize(String filePath) async {
    try {
      final file = File(filePath);
      return await file.length();
    } catch (e) {
      AppLogger.error('Error getting file size', error: e);
      return null;
    }
  }

  /// Check if file exists
  bool fileExists(String filePath) {
    try {
      return File(filePath).existsSync();
    } catch (e) {
      AppLogger.error('Error checking file', error: e);
      return false;
    }
  }

  /// Delete file
  Future<bool> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      AppLogger.error('Error deleting file', error: e);
      return false;
    }
  }
}
