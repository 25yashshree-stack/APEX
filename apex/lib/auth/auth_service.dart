import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // SIGN UP
  Future<String> signup({
    required String name,
    required String rollNo,
    required String email,
    required String password,
    required String department,
    required String year,
  }) async {

    try {

      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      String uid = userCredential.user!.uid;

      await _firestore.collection('students').doc(uid).set({
        'uid': uid,
        'name': name,
        'rollNo': rollNo,
        'email': email,
        'department': department,
        'year': year,
        'role': 'student',
        'createdAt': Timestamp.now(),
      });

      return 'success';

    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Signup failed';
    }
  }

  // LOGIN
  // In auth_service.dart, update the login() method:

Future<Map<String, dynamic>> login({
  required String email,
  required String password,
}) async {
  final cred = await _auth.signInWithEmailAndPassword(
      email: email, password: password);

  final userDoc = await _db
      .collection('users')
      .doc(cred.user!.uid)
      .get();

  final data = userDoc.data()!;
  data['uid'] = cred.user!.uid; // ← inject uid so all screens can use it
  return data;
}

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }
}