import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Pushes a snapshot of today's progress to the Android home screen widget.
abstract final class WidgetService {
  static const String _qualifiedName =
      'com.cloudspire.chargegame.CloudspireWidgetProvider';

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  static Future<void> push({
    required int lightning,
    required int trialsDone,
    required int trialsTotal,
    required int streak,
    required int restorationPercent,
    required String headline,
  }) async {
    if (!_supported) return;
    try {
      await Future.wait(<Future<bool?>>[
        HomeWidget.saveWidgetData<String>('widget_lightning', '$lightning'),
        HomeWidget.saveWidgetData<String>(
          'widget_trials',
          '$trialsDone / $trialsTotal',
        ),
        HomeWidget.saveWidgetData<String>('widget_streak', '$streak'),
        HomeWidget.saveWidgetData<int>('widget_progress', restorationPercent),
        HomeWidget.saveWidgetData<String>('widget_headline', headline),
      ]);
      await HomeWidget.updateWidget(qualifiedAndroidName: _qualifiedName);
    } catch (error) {
      debugPrint('Home widget update skipped: $error');
    }
  }
}
