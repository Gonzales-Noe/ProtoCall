import 'package:flutter/material.dart';
import 'screens/weather_screen.dart';

void main() {
  runApp(const ProtocallApp());
}

class ProtocallApp extends StatelessWidget {
  const ProtocallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ProtoCall',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const WeatherScreen(),
    );
  }
}
