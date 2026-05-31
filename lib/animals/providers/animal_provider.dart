import 'package:flutter/material.dart';

class AnimalProvider with ChangeNotifier {
  bool isLoading = false;

  void setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }
}
