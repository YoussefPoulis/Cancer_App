import 'package:flutter/material.dart';
import 'cancer_prediction_page.dart';

void main() {
  runApp(CancerClassifierApp());
}

class CancerClassifierApp extends StatefulWidget {
  @override
  _CancerClassifierAppState createState() => _CancerClassifierAppState();
}

class _CancerClassifierAppState extends State<CancerClassifierApp> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cancer Classifier',
      debugShowCheckedModeBanner: false,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: CancerPredictionPage(
        toggleTheme: () {
          setState(() {
            _isDarkMode = !_isDarkMode;
          });
        },
        isDarkMode: _isDarkMode,
      ),
    );
  }
}
