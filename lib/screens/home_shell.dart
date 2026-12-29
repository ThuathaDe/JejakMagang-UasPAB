import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_models.dart';
import 'attendance_screen.dart';
import 'solutions_screen.dart';
import 'memo_ocr_screen.dart';
import 'cv_recap_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  final UserProfile profile;
  const HomeShell({super.key, required this.profile});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late UserProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  void _onProfileUpdated(UserProfile updated) {
    setState(() => _profile = updated);
  }

  @override
  Widget build(BuildContext context) {
    final isPembimbing = _profile.isPembimbing;

    final pages = [
      AttendanceScreen(profile: _profile),
      SolutionsScreen(profile: _profile),
      MemoOcrScreen(profile: _profile),
      if (!isPembimbing) CvRecapScreen(profile: _profile),
      ProfileScreen(profile: _profile, onUpdated: _onProfileUpdated),
    ];

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.fingerprint_rounded),
        label: isPembimbing ? 'Pantau' : 'Absen',
      ),
      const NavigationDestination(
        icon: Icon(Icons.psychology_alt_outlined),
        label: 'Solusi',
      ),
      const NavigationDestination(
        icon: Icon(Icons.document_scanner_outlined),
        label: 'Memo',
      ),
      if (!isPembimbing)
        const NavigationDestination(
          icon: Icon(Icons.badge_outlined),
          label: 'CV & Rekap',
        ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline),
        label: 'Profil',
      ),
    ];

    final safeIndex = _index >= pages.length ? 0 : _index;

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        indicatorColor: kPrimaryBlue.withOpacity(0.14),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}