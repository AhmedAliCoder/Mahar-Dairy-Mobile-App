import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class AnimalMedia {
  AnimalMedia._();

  static const maxFileSizeBytes = 50 * 1024 * 1024;

  static const _imageTypes = {
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.webp': 'image/webp',
  };

  static const _videoTypes = {
    '.mp4': 'video/mp4',
    '.mov': 'video/quicktime',
    '.webm': 'video/webm',
  };

  static Future<http.MultipartFile> createMultipartFile(
    String field,
    XFile file,
  ) async {
    final filename = file.name.split(RegExp(r'[/\\]')).last;
    final extension = _extensionOf(filename);
    final mediaType = (field == 'video' ? _videoTypes : _imageTypes)[extension];
    if (mediaType == null) {
      throw Exception('Unsupported ${field == 'video' ? 'video' : 'image'} file type');
    }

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

    return http.MultipartFile.fromBytes(
      field,
      bytes,
      filename: filename.isEmpty ? 'animal_media$extension' : filename,
      contentType: MediaType.parse(mediaType),
    );
  }

  static String _extensionOf(String filename) {
    final dotIndex = filename.lastIndexOf('.');
    return dotIndex < 0 ? '' : filename.substring(dotIndex).toLowerCase();
  }
}
