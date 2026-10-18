import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';

class AnimalProvider with ChangeNotifier {
  AnimalProvider({
    Future<List<AnimalModel>> Function({
      String? status,
      String? saleType,
      String? type,
      String? search,
      int limit,
      int offset,
      bool publicOnly,
    })?
    fetchAnimals,
    Future<void> Function({
      required String animalId,
      required String action,
      String note,
    })?
    moderateAnimal,
  }) : _fetchAnimals = fetchAnimals ?? AnimalRepository.instance.fetchAnimals,
       _moderateAnimal =
           moderateAnimal ?? AnimalRepository.instance.moderateAnimal;

  final Future<List<AnimalModel>> Function({
    String? status,
    String? saleType,
    String? type,
    String? search,
    int limit,
    int offset,
    bool publicOnly,
  })
  _fetchAnimals;
  final Future<void> Function({
    required String animalId,
    required String action,
    String note,
  })
  _moderateAnimal;

  List<AnimalModel> animals = [];
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;

  Future<void> loadAnimals({
    String? status,
    String? saleType,
    String? type,
    String? search,
    bool publicOnly = true,
    int limit = 20,
    int offset = 0,
    bool refresh = false,
  }) async {
    if (isLoading && !refresh) return;

    if (refresh) {
      isRefreshing = true;
    } else {
      isLoading = true;
    }
    errorMessage = null;
    notifyListeners();

    try {
      final data = await _fetchAnimals(
        status: status,
        saleType: saleType,
        type: type,
        search: search,
        limit: limit,
        offset: offset,
        publicOnly: publicOnly,
      );
      animals = data;
    } catch (error) {
      animals = [];
      errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> moderateAnimal({
    required String animalId,
    required String action,
    String note = '',
  }) async {
    await _moderateAnimal(animalId: animalId, action: action, note: note);
    animals = animals.where((animal) => animal.id != animalId).toList();
    notifyListeners();
  }

  void setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }
}
