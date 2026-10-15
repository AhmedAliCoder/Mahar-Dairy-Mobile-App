import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';

class AnimalController {
  final AnimalRepository repository = AnimalRepository();

  Future<void> addAnimal({
    required String animalType,
    required String breed,
    required String gender,
    required String age,
    required String color,
    required String weight,
    required String healthStatus,
    required String milkPerDay,
    required String lactationPeriod,
    required String saleType,
    required String startPrice,
    required String city,
    required String area,
    required String description,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile videoFile,
  }) async {
    await repository.addAnimal(
      fields: {
        'animalType': animalType,
        'breed': breed,
        'gender': gender,
        'age': age,
        'color': color,
        'weight': weight,
        'healthStatus': healthStatus,
        'milkPerDay': milkPerDay,
        'lactationPeriod': lactationPeriod,
        'saleType': saleType,
        'startPrice': startPrice,
        'city': city,
        'area': area,
        'description': description,
      },
      mainImage: mainImage,
      extraImages: extraImages,
      video: videoFile,
    );
  }
}
