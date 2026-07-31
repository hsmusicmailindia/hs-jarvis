import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'theme/app_theme.dart';

class HsMusicApp extends StatelessWidget {
  const HsMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HS MUSIC AI',
      theme: AppTheme.darkTheme,
      home: const MainShell(),
    );
  }
}