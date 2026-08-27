import 'package:flutter/material.dart';

import 'aether/aether_router.dart';
import 'core/theme.dart';
import 'ui/loading/loading_screen.dart';

class CloudspireApp extends StatelessWidget {
  const CloudspireApp({super.key, this.router});

  final AetherRouter? router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cloudspire Charge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: LoadingScreen(router: router),
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.25,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
