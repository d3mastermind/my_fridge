import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fridge/design.dart';
import 'fridge/fridge_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  runApp(const MyFridgeApp());
}

class MyFridgeApp extends StatelessWidget {
  const MyFridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My fridge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        scaffoldBackgroundColor: Palette.backgroundBottom,
        colorScheme: ColorScheme.fromSeed(seedColor: Palette.navy, surface: Palette.backgroundTop),
      ),
      home: const FridgeScreen(),
    );
  }
}
