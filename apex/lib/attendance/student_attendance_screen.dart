// lib/screens/student/student_attendance_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';

class StudentAttendanceScreen extends StatefulWidget {
  final String studentId;
  final String studentName;
  final String course;
  final DocumentSnapshot? preloadedSession; // ← NEW: passed from home screen

  const StudentAttendanceScreen({
    required this.studentId,
    required this.studentName,
    required this.course,
    this.preloadedSession,
    super.key,
  });

  @override
  State<StudentAttendanceScreen> createState() =>
      _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState
    extends State<StudentAttendanceScreen> {
  bool _marking = false;
  String _statusMessage = '';
  bool _isPresent = false;

  Stream<QuerySnapshot> get _liveSessions => FirebaseFirestore.instance
      .collection('sessions')
      .where('status', isEqualTo: 'live')
      .where('course', isEqualTo: widget.course)
      .snapshots();

  Future<void> _markAttendance(DocumentSnapshot sessionDoc) async {
    setState(() => _marking = true);

    try {
      // 1. Request GPS permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _marking = false;
            _statusMessage = '❌ Location permission denied.';
          });
          return;
        }
      }

      // 2. Get student position
      Position studentPos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final data = sessionDoc.data() as Map<String, dynamic>;
      final double facultyLat = data['facultyLat'];
      final double facultyLng = data['facultyLng'];

      // 3. Calculate distance
      double distance = Geolocator.distanceBetween(
        studentPos.latitude,
        studentPos.longitude,
        facultyLat,
        facultyLng,
      );

      // 4. GPS gate: within 500m = Present, else Absent
      final String status = distance <= 500 ? 'P' : 'A';

      // 5. Write to Firestore
      await FirebaseFirestore.instance
          .collection('sessions')
          .doc(sessionDoc.id)
          .collection('attendance')
          .doc(widget.studentId)
          .set({
        'studentId': widget.studentId,
        'studentName': widget.studentName,
        'status': status,
        'markedAt': Timestamp.now(),
        'lat': studentPos.latitude,
        'lng': studentPos.longitude,
        'distanceFromFaculty': distance,
      });

      setState(() {
        _isPresent = status == 'P';
        _statusMessage = status == 'P'
            ? '✅ Present! You are ${distance.toStringAsFixed(0)}m away.'
            : '❌ Absent. You are ${distance.toStringAsFixed(0)}m away — must be within 500m.';
      });
    } catch (e) {
      setState(() => _statusMessage = '❌ Error: $e');
    }

    setState(() => _marking = false);
  }

  @override
  Widget build(BuildContext context) {
    // If session was passed from home, use it directly without re-querying
    if (widget.preloadedSession != null) {
      return _buildAttendanceUI(context, widget.preloadedSession!);
    }

    // Otherwise stream for a live session (fallback)
    return Scaffold(
      appBar: AppBar(title: const Text('Mark Attendance')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _liveSessions,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final sessions = snapshot.data!.docs;
          if (sessions.isEmpty) {
            return const Center(
              child: Text('No live session found for your course.'),
            );
          }
          return _buildAttendanceUI(context, sessions.first);
        },
      ),
    );
  }

  Widget _buildAttendanceUI(
      BuildContext context, DocumentSnapshot session) {
    final data = session.data() as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(title: const Text('Mark Attendance')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_tethering, size: 72, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'Attendance is LIVE',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Course: ${data['course']}',
                style: TextStyle(fontSize: 16, color: Colors.grey[700])),
            Text('Faculty: ${data['facultyName']}',
                style: TextStyle(fontSize: 16, color: Colors.grey[700])),
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Text(
                '📍 You must be within 500m of the classroom',
                style: TextStyle(color: Colors.orange[800], fontSize: 13),
              ),
            ),
            const SizedBox(height: 40),

            // Status result after marking
            if (_statusMessage.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isPresent
                      ? Colors.green.shade50
                      : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _isPresent ? Colors.green : Colors.red),
                ),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _isPresent
                        ? Colors.green[800]
                        : Colors.red[800],
                  ),
                ),
              ),

            // Mark present button (hidden after marking)
            if (_statusMessage.isEmpty)
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  icon: _marking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.location_on),
                  label: Text(
                    _marking ? 'Verifying Location...' : 'Mark Present',
                    style: const TextStyle(fontSize: 18),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _marking ? null : () => _markAttendance(session),
                ),
              ),
          ],
        ),
      ),
    );
  }
}