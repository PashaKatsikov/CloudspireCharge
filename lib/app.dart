import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'ui/loading/loading_screen.dart';

class CloudspireApp extends StatelessWidget {
  const CloudspireApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cloudspire Charge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const LoadingScreen(),
      builder: (BuildContext context, Widget? child) {
        // Trials and stats stay readable no matter how large the system font is.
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
