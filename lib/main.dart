import 'package:flutter/material.dart';

import 'navigation.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const HaraApp());

class HaraApp extends StatelessWidget {
  const HaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حارة المثقفين',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [routeObserver],
      theme: buildAppTheme(),
      // التطبيق كله من اليمين للشمال.
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const HomeScreen(),
    );
  }
}
