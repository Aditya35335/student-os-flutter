import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'splash_screen.dart'; // REQUIRED: To fetch data after login

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final AuthService auth = AuthService();
  bool agreedToTerms = false;
  bool googleLoading = false;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /* ================= TERMS ================= */

  void _showTerms() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF121212),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const Text(
              "Terms & Conditions",
              style: TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            const Expanded(
              child: SingleChildScrollView(
                child: Text(
                  "StudyFlow is a student productivity app.\n\n"
                  "• Google Sign-In is used for authentication\n"
                  "• Email & Phone login are temporarily disabled\n"
                  "• We do not store passwords\n"
                  "• Profile data is stored locally on your device\n"
                  "• Misuse or abuse may lead to suspension\n\n"
                  "By continuing, you agree to these terms.",
                  style: TextStyle(color: Colors.white70, height: 1.6),
                ),
              ),
            ),
            CheckboxListTile(
              value: agreedToTerms,
              onChanged: (v) => setState(() => agreedToTerms = v ?? false),
              activeColor: Colors.blueAccent,
              checkColor: Colors.black,
              title: const Text(
                "I agree to the Terms & Conditions",
                style: TextStyle(color: Colors.white),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }

  /* ================= DISABLED LOGIN POPUP ================= */

  void _disabledPopup() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("🚧 Temporarily Disabled"),
        content: const Text(
          "Email and Phone login are temporarily unavailable.\n\n"
          "Please use Google Sign-In for now.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF0F2027),
                  Color(0xFF203A43),
                  Color(0xFF2C5364),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(position: _slide, child: _glassCard()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 360,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.school, size: 60, color: Colors.white),
              const SizedBox(height: 10),
              const Text(
                "StudyFlow",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 28),

              /* ===== GOOGLE LOGIN ===== */
              ElevatedButton.icon(
                onPressed: (!agreedToTerms || googleLoading)
                    ? null
                    : () async {
                        setState(() => googleLoading = true);
                        try {
                          await auth.loginWithGoogle();
                        } catch (e) {
                          setState(() => googleLoading = false);
                          _error(e.toString());
                          return;
                        }

                        if (!mounted) return;
                        setState(() => googleLoading = false);

                        // REDIRECT TO SPLASH, NOT HOME
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SplashScreen(),
                          ),
                        );
                      },
                icon: googleLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.g_mobiledata, size: 32),
                label: const Text("Continue with Google"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              /* ===== DISABLED EMAIL LOGIN ===== */
              OutlinedButton.icon(
                onPressed: _disabledPopup,
                icon: const Icon(Icons.email),
                label: const Text("Continue with Email"),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white38),
                ),
              ),

              const SizedBox(height: 10),

              /* ===== DISABLED PHONE LOGIN ===== */
              OutlinedButton.icon(
                onPressed: _disabledPopup,
                icon: const Icon(Icons.phone),
                label: const Text("Continue with Phone"),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white38),
                ),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: _showTerms,
                child: const Text(
                  "Terms & Conditions",
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _error(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Error"),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}
