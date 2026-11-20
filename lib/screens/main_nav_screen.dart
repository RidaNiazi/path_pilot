import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import 'auth_profile_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _selectedIndex = 0;

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AuthProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    // Placeholder tabs for Members 2, 3, and 4 to replace with their screens
    final List<Widget> screens = [
      // Tab 0: Screen 3 (Member 2 - Dashboard & Skill Gap)
      _MemberPlaceholderTab(
        uid: uid,
        title: 'Screen 3: Dashboard & Skill-Gap',
        assignedTo: 'Member 2',
        icon: Icons.dashboard_rounded,
      ),
      // Tab 1: Screen 4 (Member 3 - Goal Roadmap)
      _MemberPlaceholderTab(
        uid: uid,
        title: 'Screen 4: Goal Roadmap',
        assignedTo: 'Member 3',
        icon: Icons.alt_route_rounded,
      ),
      // Tab 2: Screen 5 (Member 3 - Document Wallet)
      _MemberPlaceholderTab(
        uid: uid,
        title: 'Screen 5: Document Readiness',
        assignedTo: 'Member 3',
        icon: Icons.folder_copy_rounded,
      ),
      // Tab 3: Screen 6 (Member 4 - Opportunity Tracker)
      _MemberPlaceholderTab(
        uid: uid,
        title: 'Screen 6: Opportunity Tracker',
        assignedTo: 'Member 4',
        icon: Icons.work_outline_rounded,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('PathPilot'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _signOut,
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.alt_route_outlined),
            selectedIcon: Icon(Icons.alt_route_rounded),
            label: 'Roadmap',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_copy_rounded),
            label: 'Docs',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work_rounded),
            label: 'Tracker',
          ),
        ],
      ),
    );
  }
}

class _MemberPlaceholderTab extends StatelessWidget {
  final String? uid;
  final String title;
  final String assignedTo;
  final IconData icon;

  const _MemberPlaceholderTab({
    required this.uid,
    required this.title,
    required this.assignedTo,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (uid == null) return const Center(child: Text('Not logged in'));

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 48, color: AppTheme.primaryIndigo),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Assigned to $assignedTo',
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                    if (data != null) ...[
                      const Divider(height: 28),
                      Text(
                        'Logged in as: ${data['name'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Goal: ${data['selectedGoal'] ?? ''}',
                        style: const TextStyle(color: AppTheme.secondaryTeal),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}