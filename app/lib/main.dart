import 'package:material_ui/material_ui.dart';

import 'feed/feed_screen.dart';
import 'theme/theme.dart';

void main() {
  runApp(const PaperTokApp());
}

class PaperTokApp extends StatelessWidget {
  const PaperTokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PaperTok',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // On wide screens (desktop browser) keep a phone-shaped column in the middle.
      builder: (context, child) => ColoredBox(
        color: Colors.black,
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: child)),
      ),
      home: const FeedScreen(),
    );
  }
}
