import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:eventpass/shared/network/dio_client.dart';

class MediaUploadException implements Exception {
  const MediaUploadException(this.message, {this.permanentlyDenied = false});

  final String message;
  final bool permanentlyDenied;

  @override
  String toString() => message;
}

/// Handles runtime camera/gallery permissions, image picking, and multipart
/// upload to `POST /v1/uploads`. Works on mobile and Web (`fromBytes`).
class MediaUploadService {
  MediaUploadService({
    required this._dio,
    ImagePicker? picker,
  }) : _picker = picker ?? ImagePicker();

  final Dio _dio;
  final ImagePicker _picker;

  Future<bool> _ensurePermission(ImageSource source) async {
    if (kIsWeb) return true;
    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!isMobile) return true;

    final permission =
        source == ImageSource.camera ? Permission.camera : Permission.photos;
    final status = await permission.request();

    if (status.isGranted || status.isLimited) {
      return true;
    }
    if (status.isPermanentlyDenied) {
      throw const MediaUploadException(
        'Permission permanently denied. Enable it in app settings.',
        permanentlyDenied: true,
      );
    }
    // On Android 12 and below, `Permission.photos` can report denied while
    // system gallery picker still works via storage permission or Photo Picker.
    if (source == ImageSource.gallery &&
        defaultTargetPlatform == TargetPlatform.android) {
      final storage = await Permission.storage.request();
      return storage.isGranted || storage.isDenied;
    }
    return false;
  }

  /// Requests permission and opens the device camera or photo gallery.
  Future<XFile?> pickImage(ImageSource source) async {
    final granted = await _ensurePermission(source);
    if (!granted) {
      throw const MediaUploadException(
        'Camera or gallery permission is required to select a photo.',
      );
    }
    return _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
  }

  /// Uploads [file] to `POST /v1/uploads` and returns the hosted image URL.
  Future<String> uploadImage(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final name = file.name.isNotEmpty ? file.name : 'upload.jpg';
      final contentType = _inferMimeType(name, file.mimeType);

      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: name,
          contentType: contentType,
        ),
      });

      final response = await _dio.post<Map<String, dynamic>>(
        '/uploads',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final url = response.data?['url'] as String?;
      if (url == null || url.isEmpty) {
        throw const MediaUploadException('Server did not return an image URL.');
      }
      return url;
    } on DioException catch (err) {
      final data = err.response?.data;
      final serverMessage =
          data is Map<String, dynamic> ? data['message'] as String? : null;
      throw MediaUploadException(
        serverMessage ?? 'Unable to upload image. Please try again.',
      );
    }
  }

  /// Convenience helper: picks and uploads an image in one flow.
  Future<String?> pickAndUpload(ImageSource source) async {
    final file = await pickImage(source);
    if (file == null) return null;
    return uploadImage(file);
  }

  DioMediaType _inferMimeType(String filename, String? rawMime) {
    final mime = rawMime?.toLowerCase().trim();
    if (mime == 'image/png' ||
        mime == 'image/jpeg' ||
        mime == 'image/webp') {
      return DioMediaType.parse(mime!);
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return DioMediaType.parse('image/png');
    if (lower.endsWith('.webp')) return DioMediaType.parse('image/webp');
    return DioMediaType.parse('image/jpeg');
  }
}

final mediaUploadServiceProvider = Provider<MediaUploadService>((ref) {
  return MediaUploadService(dio: ref.watch(dioProvider));
});
