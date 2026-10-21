import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
import 'package:mahar_dairy_farm/animals/utils/animal_media.dart';

void main() {
  test('sets image type from file contents instead of the filename', () async {
    final file = await AnimalMedia.createMultipartFile(
      'mainImage',
      await _xFile('cow.PNG', [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );

    expect(file.filename, 'cow.PNG');
    expect(file.contentType.type, 'image');
    expect(file.contentType.subtype, 'png');
  });

  test('sets the WebP MIME type from the RIFF image signature', () async {
    final file = await AnimalMedia.createMultipartFile(
      'extraImages',
      await _xFile('cow', [
        0x52,
        0x49,
        0x46,
        0x46,
        0x00,
        0x00,
        0x00,
        0x00,
        0x57,
        0x45,
        0x42,
        0x50,
      ]),
    );

    expect(file.filename, 'cow.webp');
    expect(file.contentType.toString(), 'image/webp');
  });

  test(
    'normalizes a web-selected image with no extension and incorrect MIME',
    () async {
      final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
      final file = await AnimalMedia.createMultipartFile(
        'mainImage',
        XFile.fromData(
          bytes,
          name: 'picked-image',
          mimeType: 'application/octet-stream',
        ),
      );

      expect(file.filename, 'animal_image.jpg');
      expect(file.contentType.type, 'image');
      expect(file.contentType.subtype, 'jpeg');
      expect(await file.finalize().toBytes(), bytes);
    },
  );

  test(
    'normalizes a mismatched image extension to the detected format',
    () async {
      final file = await AnimalMedia.createMultipartFile(
        'extraImages',
        await _xFile('cow.gif', [0xff, 0xd8, 0xff, 0xe0]),
      );

      expect(file.filename, 'cow.jpg');
      expect(file.contentType.toString(), 'image/jpeg');
    },
  );

  test(
    'sets the supported video MIME type from its filename extension',
    () async {
      final file = await AnimalMedia.createMultipartFile(
        'video',
        await _xFile('animal.MOV', [0, 0]),
      );

      expect(file.filename, 'animal.MOV');
      expect(file.contentType.type, 'video');
      expect(file.contentType.subtype, 'quicktime');
    },
  );

  test('rejects unsupported media extensions', () async {
    await expectLater(
      AnimalMedia.createMultipartFile(
        'mainImage',
        await _xFile('animal.jpg', [0x47, 0x49, 0x46, 0x38, 0x39, 0x61]),
      ),
      throwsA(
        predicate(
          (error) =>
              error.toString().contains('Choose a JPEG, PNG, or WebP image'),
        ),
      ),
    );
  });

  test('requires a main image without requiring a video', () {
    final controller = AddAnimalController();

    expect(controller.validateMedia(), 'Please upload main image');

    controller.mainImage = XFile('cow.jpg');
    expect(controller.validateMedia(), isNull);

    controller.animalType.dispose();
    controller.breed.dispose();
    controller.gender.dispose();
    controller.age.dispose();
    controller.color.dispose();
    controller.weight.dispose();
    controller.health.dispose();
    controller.milk.dispose();
    controller.startPrice.dispose();
    controller.bidIncrement.dispose();
    controller.auctionDuration.dispose();
    controller.fixedPrice.dispose();
    controller.city.dispose();
    controller.description.dispose();
  });
}

Future<XFile> _xFile(String name, List<int> bytes) async {
  final directory = await Directory.systemTemp.createTemp('animal-media-test-');
  addTearDown(() => directory.delete(recursive: true));
  final file = File('${directory.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(Uint8List.fromList(bytes));
  return XFile(file.path);
}
