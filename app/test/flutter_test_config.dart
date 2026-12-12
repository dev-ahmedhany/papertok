import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:papertok/theme/theme.dart';

/// Runs before every test file. The app bundles Space Grotesk and Inter (assets/google_fonts)
/// and never fetches fonts at run time, so tests load the same files up front: otherwise they
/// finish loading in the middle of a test and schedule a frame after the widget tree is gone.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final w in [
    FontWeight.w300,
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
  ]) {
    display(14, weight: w);
    body(14, weight: w);
  }
  await GoogleFonts.pendingFonts();
  await testMain();
}
