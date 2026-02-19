import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Signup User
  Future<String?> signup(String name, String email, String password) async {
    try {
      UserCredential userCred =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Save user in Firestore
      await _db.collection("users").doc(userCred.user!.uid).set({
        "name": name,
        "email": email,
        "rewardPoints": 0,
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Login User
  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }
}