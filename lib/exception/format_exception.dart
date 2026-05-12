class TFormatException implements Exception {
  final String _message;

  TFormatException(this._message);

  String get message => _message;
}
