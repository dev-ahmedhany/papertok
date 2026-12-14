import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'feed/feed_screen.dart';
import 'gallery/gallery_screen.dart' deferred as gallery;
import 'l10n/l10n.dart';
import 'observability/sentry_bootstrap.dart';
import 'theme/theme.dart';

Future<void> main() async {
  // Space Grotesk and Inter are bundled (assets/google_fonts), so never fetch fonts at run time.
  // Arabic, Devanagari and CJK text uses the platform's fonts (the web engine's Noto fallback).
  GoogleFonts.config.allowRuntimeFetching = false;
  // The language picked in the You sheet, before the first frame (no flash of the device language).
  WidgetsFlutterBinding.ensureInitialized();
  await appLanguage.load().timeout(
    const Duration(seconds: 2),
    onTimeout: () {},
  );
  await runWithSentry(() => const PaperTokApp());
}

final bool _isGallery =
    Uri.base.path.replaceAll(RegExp(r'/+$'), '') == '/gallery';

class PaperTokApp extends StatelessWidget {
  const PaperTokApp({super.key, this.language, this.home});

  /// Tests pass their own; the app uses [appLanguage].
  final LanguageController? language;

  /// Tests: the first screen inside the real app shell (default: the feed).
  final Widget? home;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: language ?? appLanguage,
    builder: (context, code, _) => _app(code),
  );

  Widget _app(String? code) {
    return MaterialApp(
      title: 'PaperReels',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // The ten UI languages: the one picked in the You sheet, else the device's (unsupported -> English).
      // Right-to-left (Arabic) follows from the locale.
      locale: code == null ? null : Locale(code),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeListResolutionCallback: (locales, _) => resolveAppLocale(locales),
      // On wide screens (desktop browser) keep a phone-shaped column in the middle.
      builder: (context, child) => ColoredBox(
        color: Colors.black,
        child: _isGallery
            ? child
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: child,
                ),
              ),
      ),
      // /gallery is a hidden QA page (the worker serves the SPA for unknown paths); nothing links to it.
      home: home ?? (_isGallery ? const _LazyGallery() : const FeedScreen()),
    );
  }
}

/// The QA gallery is a deferred library: a normal visit never downloads it.
class _LazyGallery extends StatelessWidget {
  const _LazyGallery();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: gallery.loadLibrary(),
    builder: (context, snap) => snap.connectionState == ConnectionState.done
        ? gallery.GalleryScreen()
        : const Scaffold(body: Center(child: CircularProgressIndicator())),
  );
}
