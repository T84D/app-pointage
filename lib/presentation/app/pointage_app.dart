import 'package:flutter/material.dart';

import '../../features/attendance/presentation/attendance_page.dart';
import '../../features/classes/presentation/classes_page.dart';
import '../../features/history/presentation/history_page.dart';
import '../../features/import_export/presentation/import_export_page.dart';
import '../../features/students/presentation/students_page.dart';
import 'home_page.dart';

class PointageApp extends StatelessWidget {
  const PointageApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF176B63),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Pointage',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        cardTheme: CardThemeData(
          color: colorScheme.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE1E9E7)),
          ),
        ),
      ),
      home: const _ApplicationShell(),
    );
  }
}

class _ApplicationShell extends StatefulWidget {
  const _ApplicationShell();

  @override
  State<_ApplicationShell> createState() => _ApplicationShellState();
}

class _ApplicationShellState extends State<_ApplicationShell> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    HomePage(),
    ClassesPage(),
    StudentsPage(),
    AttendancePage(),
    HistoryPage(),
    ImportExportPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              minWidth: 88,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              labelType: NavigationRailLabelType.all,
              scrollable: true,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFFE1F0ED),
                  child: Icon(Icons.fact_check_outlined, color: Color(0xFF176B63)),
                ),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Accueil'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.meeting_room_outlined),
                  selectedIcon: Icon(Icons.meeting_room),
                  label: Text('Classes'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: Text('Élèves'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.how_to_reg_outlined),
                  selectedIcon: Icon(Icons.how_to_reg),
                  label: Text('Pointage'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: Text('Historique'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.swap_vert_outlined),
                  selectedIcon: Icon(Icons.swap_vert),
                  label: Text('CSV'),
                ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _pages[_selectedIndex],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
