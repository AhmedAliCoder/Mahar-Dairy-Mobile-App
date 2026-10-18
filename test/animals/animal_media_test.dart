import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
import 'package:mahar_dairy_farm/animals/utils/animal_media.dart';

void main() {
  test('sets the supported image MIME type from its filename extension', () async {
    final file = await AnimalMedia.createMultipartFile(
      'mainImage',
      await _xFile('cow.PNG', [0x89, 0x50]),
    );

    expect(file.filename, 'cow.PNG');
    expect(file.contentType.type, 'image');
    expect(file.contentType.subtype, 'png');
  });

  test('sets the supported video MIME type from its filename extension', () async {
    final file = await AnimalMedia.createMultipartFile(
      'video',
      await _xFile('animal.MOV', [0, 0]),
    );

    expect(file.filename, 'animal.MOV');
    expect(file.contentType.type, 'video');
    expect(file.contentType.subtype, 'quicktime');
  });

  test('rejects unsupported media extensions', () async {
    await expectLater(
      AnimalMedia.createMultipartFile(
        'mainImage',
        XFile('animal.gif'),
      ),
      throwsException,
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
