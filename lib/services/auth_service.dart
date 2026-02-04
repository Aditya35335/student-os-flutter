import 'dart:math'; // ✅ ADDED for Random ID
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ ADDED for Database
import 'package:firebase_auth/firebase_auth.dart';
// FORCE the app to use the plugin by naming it 'signIn'
import 'package:google_sign_in/google_sign_in.dart' as signIn;

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance; // ✅ ADDED

  String? _verificationId;
  static const bool _emailAndPhoneDisabled = true;

  // ✅ NEW: GENERATE 10-DIGIT AGENT ID
  String _generateAgentId() {
    var r = Random();
    const chars = '0123456789';
    return List.generate(10, (index) => chars[r.nextInt(chars.length)]).join();
  }

  // ================= EMAIL =================
  Future<void> signUpWithEmail(String email, String password) async {
    if (_emailAndPhoneDisabled)
      throw "Email signup is temporarily disabled. Please use Google Sign-In.";
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // ✅ ADDED: Create User Doc on Email Signup
      if (cred.user != null) {
        await _db.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'email': email,
          'appUserId': _generateAgentId(), // Generate ID
          'createdAt': FieldValue.serverTimestamp(),
          'streak': 0,
        });
      }

      await cred.user!.sendEmailVerification();
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use')
        throw "Email already registered. Please login.";
      throw e.message ?? "Signup failed";
    }
  }

  Future<void> loginWithEmail(String email, String password) async {
    if (_emailAndPhoneDisabled)
      throw "Email login is temporarily disabled. Please use Google Sign-In.";
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await cred.user!.reload();
      if (_auth.currentUser != null && !_auth.currentUser!.emailVerified)
        throw "Email not verified";
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password')
        throw "Wrong email or password";
      throw e.message ?? "Login failed";
    }
  }

  Future<void> resendEmailVerification() async {
    if (_emailAndPhoneDisabled)
      throw "Email verification is temporarily disabled.";
    final user = _auth.currentUser;
    if (user == null) throw "Please login first";
    await user.reload();
    if (user.emailVerified) throw "Email already verified";
    await user.sendEmailVerification();
  }

  Future<void> resetPassword(String email) async {
    if (_emailAndPhoneDisabled) throw "Password reset is temporarily disabled.";
    if (email.isEmpty) throw "Email required";
    await _auth.sendPasswordResetEmail(email: email);
  }

  // ================= GOOGLE LOGIN (FIXED & UPGRADED) =================
  Future<void> loginWithGoogle() async {
    // Uses the alias 'signIn' to avoid conflicts
    final googleSignIn = signIn.GoogleSignIn();

    await googleSignIn.signOut();
    if (await googleSignIn.isSignedIn()) {
      await googleSignIn.disconnect();
    }

    final googleUser = await googleSignIn.signIn();

    if (googleUser == null) throw "Google login cancelled";

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _auth.signInWithCredential(
      credential,
    );
    final User? user = userCredential.user;

    // ✅ ADDED: Database Logic to Generate/Repair ID
    if (user != null) {
      final userDoc = await _db.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        // Create new user with 10-digit ID
        await _db.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'name': user.displayName,
          'photoURL': user.photoURL,
          'appUserId': _generateAgentId(), // 🔥 The Magic ID
          'createdAt': FieldValue.serverTimestamp(),
          'streak': 0,
          'lastLogDate': '',
        });
      } else {
        // Repair existing user if ID is missing
        if (!userDoc.data()!.containsKey('appUserId')) {
          await _db.collection('users').doc(user.uid).update({
            'appUserId': _generateAgentId(),
          });
        }
      }
    }
  }

  // ================= PHONE OTP =================
  Future<void> sendOtp({
    required String phone,
    required Function() onCodeSent,
    required Function(String error) onError,
  }) async {
    if (_emailAndPhoneDisabled) {
      onError(
        "Phone OTP login is temporarily disabled. Please use Google Sign-In.",
      );
      return;
    }
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) =>
            onError(e.message ?? "OTP failed"),
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          onCodeSent();
        },
        codeAutoRetrievalTimeout: (String verificationId) =>
            _verificationId = verificationId,
      );
    } catch (e) {
      onError(e.toString());
    }
  }

  Future<void> verifyOtp(String otp) async {
    if (_emailAndPhoneDisabled)
      throw "Phone OTP verification is temporarily disabled.";
    if (_verificationId == null) throw "OTP not requested";
    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: otp,
    );
    await _auth.signInWithCredential(credential);
  }

  // ================= SESSION & LOGOUT =================
  User? get currentUser => _auth.currentUser;
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> logout() async {
    await signIn.GoogleSignIn().signOut();
    await _auth.signOut();
  }
}
