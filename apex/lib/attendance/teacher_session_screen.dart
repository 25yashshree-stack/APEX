// teacher_session_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';

class TeacherSessionScreen extends StatefulWidget {
  final String facultyId;
  final String facultyName;
  const TeacherSessionScreen({super.key, required this.facultyId, required this.facultyName, required course});

  @override
  State<TeacherSessionScreen> createState() => _TeacherSessionScreenState();
}

class _TeacherSessionScreenState extends State<TeacherSessionScreen> {
  final _courseController = TextEditingController();
  String? _activeSessionId;
  bool _sessionLive = false;

  Future<void> _startSession() async {
    // 1. Get faculty GPS location
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enable GPS first')));
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);

    // 2. Create Firestore session document
    final docRef = await FirebaseFirestore.instance.collection('sessions').add({
      'facultyId': widget.facultyId,
      'facultyName': widget.facultyName,
      'course': _courseController.text.trim(),
      'date': Timestamp.now(),
      'status': 'live',
      'facultyLat': position.latitude,
      'facultyLng': position.longitude,
    });

    setState(() {
      _activeSessionId = docRef.id;
      _sessionLive = true;
    });
  }

  Future<void> _endSession() async {
    if (_activeSessionId == null) return;

    // Mark all students who never responded as Absent
    final attendanceDocs = await FirebaseFirestore.instance
        .collection('sessions')
        .doc(_activeSessionId)
        .collection('attendance')
        .get();

    // Close session
    await FirebaseFirestore.instance
        .collection('sessions')
        .doc(_activeSessionId)
        .update({'status': 'closed'});

    setState(() => _sessionLive = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Start Attendance Session')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _courseController,
              decoration: InputDecoration(labelText: 'Course Name'),
            ),
            SizedBox(height: 20),
            if (!_sessionLive)
              ElevatedButton.icon(
                icon: Icon(Icons.play_arrow),
                label: Text('Start Session'),
                onPressed: _startSession,
              ),
            if (_sessionLive) ...[
              Text('Session Live — ID: $_activeSessionId',
                  style: TextStyle(color: Colors.green)),
              SizedBox(height: 12),
              // Live attendance list
              Expanded(child: _LiveAttendanceList(sessionId: _activeSessionId!)),
              ElevatedButton.icon(
                icon: Icon(Icons.stop),
                label: Text('End Session'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: _endSession,
              ),
            ]
          ],
        ),
      ),
    );
  }
}

// Real-time list of who marked present
class _LiveAttendanceList extends StatelessWidget {
  final String sessionId;
  const _LiveAttendanceList({required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sessions')
          .doc(sessionId)
          .collection('attendance')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();
        final docs = snapshot.data!.docs;
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data() as Map<String, dynamic>;
            return ListTile(
              leading: Icon(
                d['status'] == 'P' ? Icons.check_circle : Icons.cancel,
                color: d['status'] == 'P' ? Colors.green : Colors.red,
              ),
              title: Text(d['studentName'] ?? ''),
              subtitle: Text('Distance: ${d['distanceFromFaculty']?.toStringAsFixed(0) ?? '?'} m'),
              trailing: Chip(
                label: Text(d['status']),
                backgroundColor: d['status'] == 'P'
                    ? Colors.green.shade100
                    : Colors.red.shade100,
              ),
            );
          },
        );
      },
    );
  }
}