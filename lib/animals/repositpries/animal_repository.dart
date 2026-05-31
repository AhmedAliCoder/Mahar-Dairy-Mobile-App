import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/animal_model.dart';

class AnimalRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Upload Single Image
  Future<String> uploadImage(File file, String path) async {
    final ref = _storage.ref().child(path);

    await ref.putFile(file);

    return await ref.getDownloadURL();
  }

  /// Upload Multiple Images
  Future<List<String>> uploadMultipleImages(
    List<File> files,
    String folder,
  ) async {
    List<String> urls = [];

    for (var file in files) {
      final url = await uploadImage(
        file,
        '$folder/${DateTime.now().millisecondsSinceEpoch}',
      );

      urls.add(url);
    }

    return urls;
  }

  /// Upload Video
  Future<String> uploadVideo(File file, String path) async {
    final ref = _storage.ref().child(path);

    await ref.putFile(file);

    return await ref.getDownloadURL();
  }

  /// Add Animal
  Future<void> addAnimal(AnimalModel animal) async {
    await _db.collection('animals').doc(animal.id).set(animal.toMap());
  }
}
