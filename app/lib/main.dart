import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'feed/feed_screen.dart';
import 'gallery/gallery_screen.dart' deferred as gallery;
import 'observability/sentry_bootstrap.dart';
import 'theme/theme.dart';

Future<void> main() async {
  // Space Grotesk and Inter are bundled (assets/google_fonts), so never fetch fonts at run time.
  GoogleFonts.config.allowRuntimeFetching = false;
  await runWithSentry(() => const PaperTokApp());
}

final bool _isGallery = Uri.base.path.replaceAll(RegExp(r'/+$'), '') == '/gallery';

class PaperTokApp extends StatelessWidget {
  const PaperTokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PaperReels',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // On wide screens (desktop browser) keep a phone-shaped column in the middle.
      builder: (context, child) => ColoredBox(
        color: Colors.black,
        child: _isGallery
            ? child
            : Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: child)),
      ),
      // /gallery is a hidden QA page (the worker serves the SPA for unknown paths); nothing links to it.
      home: _isGallery ? const _LazyGallery() : const FeedScreen(),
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
