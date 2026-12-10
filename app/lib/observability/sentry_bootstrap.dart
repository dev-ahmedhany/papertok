import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Set with `--dart-define=SENTRY_DSN=...` (empty = Sentry is off).
const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

/// Set with `--dart-define=SENTRY_RELEASE=papertok@<version>+<build>`.
const String sentryRelease = String.fromEnvironment('SENTRY_RELEASE');

/// Sentry only runs in release builds that were given a DSN.
/// Debug and profile builds never send anything.
bool sentryEnabled({required bool releaseMode, required String dsn}) =>
    releaseMode && dsn.isNotEmpty;

/// Starts [appBuilder] with Sentry when enabled, otherwise just `runApp`.
///
/// [initSentry] exists so tests can prove the decision without a network.
Future<void> runWithSentry(
  Widget Function() appBuilder, {
  bool? releaseMode,
  String? dsn,
  Future<void> Function(FlutterOptionsConfiguration, AppRunner?)? initSentry,
}) async {
  final enabled = sentryEnabled(
    releaseMode: releaseMode ?? kReleaseMode,
    dsn: dsn ?? sentryDsn,
  );
  if (!enabled) {
    runApp(appBuilder());
    return;
  }

  await (initSentry ?? _defaultInit)(
    (options) {
      options.dsn = dsn ?? sentryDsn;
      if (sentryRelease.isNotEmpty) options.release = sentryRelease;
      options.environment = 'production';
      options.tracesSampleRate = 0;
    },
    () => runApp(appBuilder()),
  );
}

Future<void> _defaultInit(
  FlutterOptionsConfiguration options,
  AppRunner? appRunner,
) =>
    SentryFlutter.init(options, appRunner: appRunner);
