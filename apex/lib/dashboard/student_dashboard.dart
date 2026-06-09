// lib/screens/student/student_home.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../attendance/student_attendance_screen.dart';

class StudentHome extends StatelessWidget {
  final Map<String, dynamic> userData;
  const StudentHome({required this.userData, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome card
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
                    style: TextStyle(color: Colors.grey[600], fontSize: 15),
                  ),
                  if ((userData['enrollmentNo'] ?? '').isNotEmpty)
                    Text(
                      'Enrollment: ${userData['enrollmentNo']}',
                      style:
                          TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            const Text(
              'Attendance Status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            // ── CORE FIX: Real-time live session watcher ──
            Expanded(
              child: _LiveSessionWatcher(userData: userData),
            ),
          ],
        ),
      ),
    );
  }
}

/// Listens to Firestore in real-time for any live session
/// matching this student's course. Updates instantly when
/// teacher clicks "Start Session".
class _LiveSessionWatcher extends StatelessWidget {
  final Map<String, dynamic> userData;
  const _LiveSessionWatcher({required this.userData});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sessions')
          .where('status', isEqualTo: 'live')
          .where('course', isEqualTo: userData['course'])
          .snapshots(), // ← real-time listener, fires on every change
      builder: (context, snapshot) {

        // Still connecting to Firestore
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Firestore error
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red)),
          );
        }

        final sessions = snapshot.data?.docs ?? [];

        // ── NO LIVE SESSION ──
        if (sessions.isEmpty) {
          return _NoSessionCard();
        }

        // ── LIVE SESSION FOUND ──
        final session = sessions.first;
        final data = session.data() as Map<String, dynamic>;

        return _LiveSessionCard(
          session: session,
          sessionData: data,
          userData: userData,
        );
      },
    );
  }
}

/// Shown when no session is currently live
class _NoSessionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 64,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Active Session',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Waiting for your teacher to\nstart an attendance session...',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          // Subtle pulsing indicator to show it's watching live
          _WatchingIndicator(),
        ],
      ),
    );
  }
}

/// Animated "watching" dot to reassure student the app is live-listening
class _WatchingIndicator extends StatefulWidget {
  @override
  State<_WatchingIndicator> createState() => _WatchingIndicatorState();
}

class _WatchingIndicatorState extends State<_WatchingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    _anim = Tween(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Listening for live session...',
            style: TextStyle(color: Colors.green[700], fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Shown instantly when teacher starts a session
class _LiveSessionCard extends StatelessWidget {
  final DocumentSnapshot session;
  final Map<String, dynamic> sessionData;
  final Map<String, dynamic> userData;

  const _LiveSessionCard({
    required this.session,
    required this.sessionData,
    required this.userData,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Pulsing LIVE banner
        _PulsingLiveBanner(),
        const SizedBox(height: 20),

        // Session info card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.shade300, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person, color: Colors.green[700], size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Faculty: ${sessionData['facultyName']}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.book, color: Colors.green[700], size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Course: ${sessionData['course']}',
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Colors.orange[700], size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Must be within 500m of classroom',
                    style: TextStyle(
                        fontSize: 13, color: Colors.orange[800]),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Check if this student already marked attendance
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('sessions')
              .doc(session.id)
              .collection('attendance')
              .doc(userData['uid'] ?? '')
              .snapshots(),
          builder: (context, attSnap) {
            // Already marked
            if (attSnap.hasData && attSnap.data!.exists) {
              final attData =
                  attSnap.data!.data() as Map<String, dynamic>;
              final status = attData['status'];
              final distance =
                  (attData['distanceFromFaculty'] as num).toStringAsFixed(0);

              return _AlreadyMarkedCard(
                  status: status, distance: distance);
            }

            // Not yet marked — show Mark Present button
            return SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.location_on, size: 24),
                label: const Text(
                  'Mark Present',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudentAttendanceScreen(
                      studentId: userData['uid'] ?? '',
                      studentName: userData['name'],
                      course: userData['course'],
                      // Pass session directly so student lands on right session
                      preloadedSession: session,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Card shown after student has already marked attendance
class _AlreadyMarkedCard extends StatelessWidget {
  final String status;
  final String distance;
  const _AlreadyMarkedCard(
      {required this.status, required this.distance});

  @override
  Widget build(BuildContext context) {
    final isPresent = status == 'P';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isPresent ? Colors.green.shade100 : Colors.red.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isPresent ? Colors.green : Colors.red, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(
            isPresent ? Icons.check_circle : Icons.cancel,
            color: isPresent ? Colors.green[700] : Colors.red[700],
            size: 36,
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isPresent ? 'Marked Present ✅' : 'Marked Absent ❌',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isPresent ? Colors.green[800] : Colors.red[800],
                ),
              ),
              Text(
                'Distance from class: ${distance}m',
                style: TextStyle(
                    fontSize: 13,
                    color: isPresent
                        ? Colors.green[700]
                        : Colors.red[700]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Animated pulsing LIVE badge
class _PulsingLiveBanner extends StatefulWidget {
  @override
  State<_PulsingLiveBanner> createState() => _PulsingLiveBannerState();
}

class _PulsingLiveBannerState extends State<_PulsingLiveBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _scale = Tween(begin: 1.0, end: 1.06).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.shade600, Colors.green.shade400],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_tethering, color: Colors.white, size: 22),
            SizedBox(width: 8),
            Text(
              'ATTENDANCE IS LIVE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}