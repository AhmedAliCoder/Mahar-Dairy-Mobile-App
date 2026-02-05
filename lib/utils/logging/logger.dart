import 'package:logger/logger.dart';

class TLoggerHelper {
  // Logger instance
  static final Logger _logger = Logger(
    printer: PrettyPrinter(),
    level: Level.debug,
  );

  // Debug log
  static void debug(String message) {
    _logger.d(message);
  }

  // Info log
  static void info(String message) {
    _logger.i(message);
  }

  // Warning log
  static void warning(String message) {
    _logger.w(message);
  }

  // Error log with optional stackTrace
  static void error(String message, {dynamic error, StackTrace? stackTrace}) {
    // If stackTrace is not provided, try to get current
    final st = stackTrace ?? StackTrace.current;
    _logger.e(message, error, st);
  }
}
