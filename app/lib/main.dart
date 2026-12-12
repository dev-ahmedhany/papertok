import 'package:material_ui/material_ui.dart';

import 'feed/feed_screen.dart';
import 'gallery/gallery_screen.dart';
import 'observability/sentry_bootstrap.dart';
import 'theme/theme.dart';

Future<void> main() async {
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
      home: _isGallery ? const GalleryScreen() : const FeedScreen(),
    );
  }
}
