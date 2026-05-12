class TFirebaseException {
  final String code;

  TFirebaseException(this.code);

  String get message {
    switch (code) {
      case 'unknown':
        return 'An unknown Firebase error occurred.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return 'Firebase error. Please try again.';
    }
  }
}
