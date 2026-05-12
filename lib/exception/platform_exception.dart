class TPlatformException {
  final String code;

  TPlatformException(this.code);

  String get message {
    switch (code) {
      case 'network_error':
        return 'Network error. Please try again.';
      case 'invalid_credentials':
        return 'Invalid credentials provided.';
      default:
        return 'Platform error occurred.';
    }
  }
}
