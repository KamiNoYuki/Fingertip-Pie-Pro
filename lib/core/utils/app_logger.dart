import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Log fixed event names only, never credentials or HTTP payloads.
final appLogger = Logger(
  level: kDebugMode ? Level.debug : Level.off,
  printer: SimplePrinter(printTime: false),
);
