import 'package:flutter/material.dart';

void main() => runApp(const LapaTrekApp());

class LapaTrekApp extends StatelessWidget {
  const LapaTrekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ЛапаТрек',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  static const List<Widget> _screens = [
    Center(child: Text('Профиль питомца')),
    Center(child: Text('Трекер процедур')),
    Center(child: Text('Журнал симптомов')),
    Center(child: Text('Сводка для врача')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ЛапаТрек')),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.pets), label: 'Профиль'),
          NavigationDestination(icon: Icon(Icons.event_available), label: 'Трекер'),
          NavigationDestination(icon: Icon(Icons.notes), label: 'Симптомы'),
          NavigationDestination(icon: Icon(Icons.medical_services), label: 'Врачу'),
        ],
      ),
    );
  }
}
