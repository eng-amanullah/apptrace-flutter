import '../../apptrace.dart';

/// Web-safe stub for `enableGlobalHttpOverrides`.
void installGlobalHttpOverrides([AppTrace? trace]) {
  // No-op on Web where `dart:io` HttpOverrides is unavailable.
}
