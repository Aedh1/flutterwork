import 'package:flutter/material.dart';
import 'screens/morse_screen.dart';
import 'screens/map_screen.dart';
import 'screens/medical_screen.dart';
import 'screens/survival_guide_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SurviLink',
      theme: base.copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0F12),
        colorScheme: base.colorScheme.copyWith(
          primary: const Color(0xFFFF8C42),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    MorseScreen(),
    MapScreen(),
    MedicalScreen(),
    SurvivalGuideScreen(),
  ];

  void _onTap(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _pages[_selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: _onTap,
      selectedItemColor: const Color(0xFFFF8C42), // orange vif sélectionné
      unselectedItemColor: Colors.white70,        // icônes non sélectionnées en blanc semi-transparent
      backgroundColor: const Color(0xFF0B0F12),   // même fond sombre que le Scaffold
      type: BottomNavigationBarType.fixed,        // garde toutes les icônes visibles
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.radio), label: "Morse"),
        BottomNavigationBarItem(icon: Icon(Icons.map), label: "Carte"),
        BottomNavigationBarItem(icon: Icon(Icons.medical_services), label: "Dossier"),
        BottomNavigationBarItem(icon: Icon(Icons.book), label: "Guide"),
      ],
    ),

    );
  }
}
