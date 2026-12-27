import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/analysis_provider.dart';
import 'screens/root_shell.dart';
import 'theme.dart';

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => AnalysisProvider()..init(),
    child: const CvMatchApp(),
  ),
);

class CvMatchApp extends StatelessWidget {
  const CvMatchApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CVMatch',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: context.select<AnalysisProvider, ThemeMode>((p) => p.themeMode),
    home: const RootShell(),
  );
}
