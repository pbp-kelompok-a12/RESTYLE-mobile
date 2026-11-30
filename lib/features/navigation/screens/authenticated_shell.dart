import 'package:flutter/material.dart';

import '../../auth/screens/profile_screen.dart';
import '../../closet/screens/closet_screen.dart';
import '../widgets/floating_nav_bar.dart';
import '../../mixmatch/screens/mixmatch_screen.dart';
import '../../planner/screens/planner_screen.dart';
import 'section_placeholder_screen.dart';

class AuthenticatedShell extends StatefulWidget {
  const AuthenticatedShell({
    this.initialIndex = 4,
    super.key,
  });

  final int initialIndex;

  @override
  State<AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<AuthenticatedShell> {
  static const _pageCount = 5;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _pageCount - 1).toInt();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          PlannerScreen(isActive: _currentIndex == 0),
          const MixMatchScreen(),
          const ClosetScreen(),
          const SectionPlaceholderScreen(
            title: 'Community',
            icon: Icons.groups_rounded,
          ),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: FloatingNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
