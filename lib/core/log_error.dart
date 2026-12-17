import 'package:flutter/foundation.dart';

void logError(String message, Object error, [StackTrace? stackTrace]) {
  if (!kDebugMode) return;
  debugPrint('$message: $error');
  if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
}
