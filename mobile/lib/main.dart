import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/analysis_provider.dart';
import 'screens/home_screen.dart';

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
        theme: ThemeData(
            colorSchemeSeed: const Color(0xFF1B998B),
            useMaterial3: true),
        home: const HomeScreen(),
      );
}
