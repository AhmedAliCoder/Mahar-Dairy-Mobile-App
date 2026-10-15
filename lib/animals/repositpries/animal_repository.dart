import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';

class AnimalRepository {
  Future<void> addAnimal({
    required Map<String, String> fields,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile video,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${APIConstants.baseUrl}/api/animals'),
    )..fields.addAll(fields);

    request.files.add(await _asMultipartFile('mainImage', mainImage));
    for (final image in extraImages) {
      request.files.add(await _asMultipartFile('extraImages', image));
    }
    request.files.add(await _asMultipartFile('video', video));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Animal API returned ${response.statusCode}: ${response.body}',
      );
    }
  }

  Future<http.MultipartFile> _asMultipartFile(String field, XFile file) async {
    final mimeType = file.mimeType;
    return http.MultipartFile.fromBytes(
      field,
      await file.readAsBytes(),
      filename: file.name,
      contentType: mimeType == null ? null : http.MediaType.parse(mimeType),
    );
  }
}
