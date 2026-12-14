import 'package:flutter/foundation.dart';

/// Local diagnostics only. Never include user identifiers or raw SDK responses.
class AdDiagnostics {
  AdDiagnostics._();

  static void event(String message) {
    debugPrint('[LudoAds] $message');
  }
}
