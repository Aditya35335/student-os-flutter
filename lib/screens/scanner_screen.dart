import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/friend_service.dart';
import 'chat_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isProcessing = false;

  // 🔥 Controller initialized without complex stream listeners to avoid errors
  final MobileScannerController cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
  );

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  void _handleScan(String? rawCode) async {
    if (_isProcessing || rawCode == null) return;
    setState(() => _isProcessing = true);

    try {
      // 1. Get Firebase UID from the Scanned Agent ID
      String? targetUid = await FriendService.getFirebaseUidFromAppUid(rawCode);

      if (targetUid == null) {
        _showError("Invalid Agent ID");
        return;
      }

      // 2. Check if already friends
      bool isFriend = await FriendService.isFriend(targetUid);

      if (isFriend) {
        // JOIN CHAT (Already Friends)
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => ChatScreen(friendUid: targetUid)),
          );
        }
      } else {
        // SEND REQUEST (Not Friends)
        await FriendService.sendFriendRequest(rawCode);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("REQUEST SENT SUCCESSFULLY 🚀"),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      String error = e.toString().replaceAll("Exception: ", "");
      if (error.contains("pending")) {
        if (mounted) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Request already pending.")),
        );
      } else {
        _showError(error);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isProcessing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "SCAN AGENT",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        actions: [
          // 🔥 FAIL-SAFE TORCH BUTTON
          // Instead of listening to the state (which causes errors), we just toggle it.
          IconButton(
            icon: const Icon(Icons.flash_on, color: Colors.white),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                _handleScan(barcodes.first.rawValue);
              }
            },
          ),
          // Overlay UI
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _isProcessing
                      ? Colors.greenAccent
                      : const Color(0xFF4CC9F0),
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: _isProcessing
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Colors.greenAccent,
                      ),
                    )
                  : null,
            ),
          ),
          const Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Text(
              "Align Agent Badge within frame",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
