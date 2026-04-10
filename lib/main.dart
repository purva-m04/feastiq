import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database/app_database.dart';
import 'providers/events_provider.dart';
import 'screens/dashboard_screen.dart' show DashboardScreen;
import 'screens/events_screen.dart' show EventsScreen;
import 'screens/assistant_screen.dart';
import 'widgets/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  await AppDatabase.instance.database;
  runApp(const FeastIQApp());
}

class FeastIQApp extends StatelessWidget {
  const FeastIQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EventsProvider()),
      ],
      child: MaterialApp(
        title: 'FeastIQ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: const MainNavScreen(),
      ),
    );
  }
}

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late List<AnimationController> _iconControllers;
  late List<Animation<double>> _iconScales;

  static const List<Widget> _pages = [
    DashboardScreen(),
    EventsScreen(),
    AssistantScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _iconControllers = List.generate(
      3,
          (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      ),
    );
    _iconScales = _iconControllers
        .map((c) =>
        Tween<double>(begin: 1.0, end: 1.25).animate(
          CurvedAnimation(parent: c, curve: Curves.easeOut),
        ))
        .toList();
    _iconControllers[0].forward();
  }

  @override
  void dispose() {
    for (final c in _iconControllers) c.dispose();
    super.dispose();
  }

  void _onTabTap(int i) {
    if (i == _currentIndex) return;
    _iconControllers[_currentIndex].reverse();
    setState(() => _currentIndex = i);
    _iconControllers[i].forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: _CinematicNav(
        currentIndex: _currentIndex,
        iconScales: _iconScales,
        onTap: _onTabTap,
      ),
    );
  }
}

class _CinematicNav extends StatelessWidget {
  final int currentIndex;
  final List<Animation<double>> iconScales;
  final ValueChanged<int> onTap;

  const _CinematicNav({
    required this.currentIndex,
    required this.iconScales,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.event_note_outlined, Icons.event_note_rounded, 'Events'),
      (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'Assistant'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      child: Row(
        children: List.generate(items.length, (i) {
          final selected = i == currentIndex;
          final item = items[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedBuilder(
                animation: iconScales[i],
                builder: (_, __) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      width: selected ? 52 : 40,
                      height: 36,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.accent
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        selected ? item.$2 : item.$1,
                        color: selected
                            ? Colors.white
                            : Colors.white38,
                        size: 20 * iconScales[i].value,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 10,
                        letterSpacing: 0.5,
                        color: selected ? AppColors.accent : Colors.white24,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                      child: Text(item.$3),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}