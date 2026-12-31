import 'package:flutter/material.dart';

import 'features/map/map_page.dart';
import 'navigation/app_navigator.dart';
import 'theme/app_theme.dart';

void main() => runApp(const VoltHubApp());

class VoltHubApp extends StatelessWidget {
  const VoltHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoltHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      navigatorObservers: [AppNavigator.routeObserver],
      home: const MapPage(),
    );
  }
}
