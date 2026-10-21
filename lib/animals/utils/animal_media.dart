import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class AnimalMedia {
  AnimalMedia._();

  static const maxFileSizeBytes = 50 * 1024 * 1024;

  static const _videoTypes = {
    '.mp4': 'video/mp4',
    '.mov': 'video/quicktime',
    '.webm': 'video/webm',
  };

  static Future<http.MultipartFile> createMultipartFile(
    String field,
    XFile file,
  ) async {
    final fileSize = await file.length();
    if (fileSize == 0) {
      throw Exception('The selected media file is empty');
    }
    if (fileSize > maxFileSizeBytes) {
      throw Exception('Media files must not exceed 50 MB');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length != fileSize || bytes.length > maxFileSizeBytes) {
      throw Exception('The selected media file changed while being read');
    }

    final originalName = file.name.split(RegExp(r'[/\\]')).last;
    final String filename;
    final String mediaType;
    if (field == 'video') {
      final extension = _extensionOf(originalName);
      final detectedMediaType = _videoTypes[extension];
      if (detectedMediaType == null) {
        throw Exception(
          'Unsupported video file type. Choose an MP4, MOV, or WebM video.',
        );
      }
      filename = originalName.isEmpty ? 'animal_video$extension' : originalName;
      mediaType = detectedMediaType;
    } else {
      final imageType = _imageTypeFor(bytes);
      if (imageType == null) {
        throw Exception(
          'Unsupported or invalid image file. Choose a JPEG, PNG, or WebP image.',
        );
      }
      final (extension, detectedMediaType) = imageType;
      filename = _imageFilename(originalName, extension);
      mediaType = detectedMediaType;
    }

    return http.MultipartFile.fromBytes(
      field,
      bytes,
      filename: filename,
      contentType: MediaType.parse(mediaType),
    );
  }

  static (String, String)? _imageTypeFor(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return ('.jpg', 'image/jpeg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return ('.png', 'image/png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return ('.webp', 'image/webp');
    }
    return null;
  }

  static String _imageFilename(String originalName, String extension) {
    if (_extensionOf(originalName) == extension) return originalName;
    final dotIndex = originalName.lastIndexOf('.');
    final baseName =
        dotIndex > 0 ? originalName.substring(0, dotIndex) : originalName;
    return '${baseName.isEmpty ? 'animal_image' : baseName}$extension';
  }

  static String _extensionOf(String filename) {
    final dotIndex = filename.lastIndexOf('.');
    return dotIndex < 0 ? '' : filename.substring(dotIndex).toLowerCase();
  }
}
