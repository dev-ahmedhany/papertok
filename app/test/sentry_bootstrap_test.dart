import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:papertok/observability/sentry_bootstrap.dart';

void main() {
  test('sentryEnabled only in release with a DSN', () {
    expect(
      sentryEnabled(releaseMode: true, dsn: 'https://k@o0.ingest.sentry.io/0'),
      isTrue,
    );
    expect(sentryEnabled(releaseMode: true, dsn: ''), isFalse);
    expect(
      sentryEnabled(releaseMode: false, dsn: 'https://k@o0.ingest.sentry.io/0'),
      isFalse,
    );
  });

  testWidgets('debug/profile build does NOT init Sentry, just runs the app', (
    tester,
  ) async {
    var inited = false;
    await runWithSentry(
      () => const Directionality(
        textDirection: TextDirection.ltr,
        child: Text('hi'),
      ),
      releaseMode: false,
      dsn: 'https://k@o0.ingest.sentry.io/0',
      initSentry: (_, _) async => inited = true,
    );
    expect(inited, isFalse);
  });

  testWidgets('release build without DSN does NOT init Sentry', (tester) async {
    var inited = false;
    await runWithSentry(
      () => const SizedBox(),
      releaseMode: true,
      dsn: '',
      initSentry: (_, _) async => inited = true,
    );
    expect(inited, isFalse);
  });

  test('release build with DSN inits Sentry as production', () async {
    var inited = false;
    String? env;
    await runWithSentry(
      () => const SizedBox(),
      releaseMode: true,
      dsn: 'https://k@o0.ingest.sentry.io/0',
      initSentry: (config, _) async {
        inited = true;
        final o = SentryFlutterOptions();
        config(o);
        env = o.environment;
      },
    );
    expect(inited, isTrue);
    expect(env, 'production');
  });
}
