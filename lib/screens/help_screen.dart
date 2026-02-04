import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        title: const Text("Field Manual 📖"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "PROTOCOL GUIDE",
            style: TextStyle(
              color: Colors.greenAccent,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 15),

          _faqItem(
            "What is the '1 Hour Rule'?",
            "To prevent stress, the app will display 'SYSTEM SLEEPING' if your college starts in more than 1 hour. It only wakes up and shows the countdown 60 minutes before your shift starts.",
          ),
          _faqItem(
            "How do Deadlines work?",
            "The app calculates deadlines based on your Schedule. If you have an assignment due on Monday, the app knows your college starts at 9:00 AM on Monday, so the deadline is set exactly to that time.",
          ),
          _faqItem(
            "What is 'Panic Mode'?",
            "When a task is due within 24 hours, the card turns red/orange and a live second-by-second countdown timer appears.",
          ),
          _faqItem(
            "How do I log work?",
            "Click 'Log Intel' on the home screen. Select the subjects you had today, choose 'Assignment' or 'Practical', and set the due date.",
          ),

          const SizedBox(height: 30),
          const Text(
            "SUPPORT",
            style: TextStyle(
              color: Colors.blueAccent,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                const Icon(Icons.headset_mic, color: Colors.white, size: 40),
                const SizedBox(height: 10),
                const Text(
                  "Need Backup?",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Contact HQ for bug reports or feature requests.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54),
                ),
                const SizedBox(height: 15),
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Sending encrypted signal to HQ... 📡"),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                  ),
                  child: const Text(
                    "CONTACT SUPPORT",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _faqItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
