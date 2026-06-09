// lib/screens/teacher/teacher_home.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // ← ADD THIS
import '../attendance/teacher_session_screen.dart';
import 'monthly_sheet_screen.dart';

class TeacherHome extends StatelessWidget {
  final Map<String, dynamic> userData;
  const TeacherHome({required this.userData, super.key});

  @override
  Widget build(BuildContext context) {
    // ── FIX: Get uid from Firebase Auth directly ──
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.indigo.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${userData['name']}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Course: ${userData['course']}',
                    style: TextStyle(
                        color: Colors.grey[600], fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            _DashboardButton(
              icon: Icons.play_circle_fill,
              label: 'Start Attendance Session',
              color: Colors.green,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TeacherSessionScreen(
                    facultyId: uid,            // ← uses real Auth uid
                    facultyName: userData['name'],
                    course: userData['course'],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _DashboardButton(
              icon: Icons.table_chart,
              label: 'Generate Monthly Sheet',
              color: Colors.indigo,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MonthlySheetScreen(course: userData['course']),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DashboardButton(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap,
      super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 16)),
        style: ElevatedButton.styleFrom(
            backgroundColor: color, foregroundColor: Colors.white),
        onPressed: onTap,
      ),
    );
  }
}