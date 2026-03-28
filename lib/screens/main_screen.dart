import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:task_manager_app/constants/app_colors.dart';
import 'package:task_manager_app/constants/app_styles.dart';
import 'package:task_manager_app/screens/tasks_screen.dart';
import 'package:task_manager_app/screens/overdue_tasks_screen.dart';
import 'package:task_manager_app/screens/settings_screen.dart';
import 'package:task_manager_app/screens/profile_screen.dart';
import 'package:task_manager_app/services/quote_service.dart';
import 'package:task_manager_app/screens/add_edit_task_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final user = FirebaseAuth.instance.currentUser!;
  String _avatarPath = '';
  String _displayName = '';

  final List<Widget> _screens = const [
    TasksScreen(),
    OverdueTasksScreen(),
    SizedBox.shrink(), // placeholder for quote button
    SettingsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (mounted) {
      setState(() {
        if (doc.exists) {
          _avatarPath = doc.data()?['avatarPath'] ?? '';
          _displayName = doc.data()?['displayName'] ?? user.email!.split('@').first;
        } else {
          _displayName = user.email!.split('@').first;
          _avatarPath = '';
        }
      });
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      _showQuoteDialog();
    } else {
      setState(() {
        _selectedIndex = index;
      });
      // Reload user data when switching to Tasks or Overdue (they show the header)
      if (index == 0 || index == 1) {
        _loadUserData();
      }
    }
  }

  Future<void> _showQuoteDialog() async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final quote = await QuoteService.fetchMotivationalQuote().timeout(
        const Duration(seconds: 10),
        onTimeout: () => 'Fetching quote took too long. Please try again.',
      );

      if (!mounted) return;
      Navigator.pop(context); // close loader

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.auto_awesome, color: AppColors.primary),
              SizedBox(width: 8),
              Text('✨ Inspiration ✨'),
            ],
          ),
          content: Text(quote, style: Theme.of(context).textTheme.bodyMedium),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) Navigator.pop(context); // close loader
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch quote: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showHeader = _selectedIndex == 0 || _selectedIndex == 1;
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyMedium!.color!;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (showHeader)
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 20,
                  right: 20,
                  bottom: 8,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        // Navigate to profile and reload when back
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProfileScreen()),
                        );
                        await _loadUserData(); // reload after returning
                      },
                      child: CircleAvatar(
                        radius: 24,
                        backgroundImage: _avatarPath.isNotEmpty
                            ? AssetImage(_avatarPath)
                            : null,
                        child: _avatarPath.isEmpty
                            ? const Icon(Icons.person, size: 28)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, $_displayName!',
                            style: AppStyles.heading2.copyWith(
                              fontSize: 18,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'Ready to conquer your tasks?',
                            style: TextStyle(
                              color: textColor.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _screens[_selectedIndex],
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.task), label: 'Tasks'),
          const BottomNavigationBarItem(icon: Icon(Icons.warning), label: 'Overdue'),
          BottomNavigationBarItem(
            icon: ImageIcon(
              AssetImage('assets/app-icon/icon.png'), // your logo
              size: 24,
            ),
            label: 'Quote',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
          const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AddEditTaskScreen()),
                );
                if (result == true && mounted) {
                  // Refresh will happen via stream
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
              backgroundColor: AppColors.primary,
            )
          : null,
    );
  }
}