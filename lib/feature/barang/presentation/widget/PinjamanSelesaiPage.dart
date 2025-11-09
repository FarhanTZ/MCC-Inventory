import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
// Import HomePage

import '../../../home/pages/home.dart'; // Sesuaikan dengan path yang benar

class PinjamanSelesaiPage extends StatefulWidget {
  const PinjamanSelesaiPage({Key? key}) : super(key: key);

  @override
  _PinjamanSelesaiPageState createState() => _PinjamanSelesaiPageState();
}

class _PinjamanSelesaiPageState extends State<PinjamanSelesaiPage> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  void _navigateToHome() async {
    if (!_isNavigating) {
      _isNavigating = true;
      await Future.delayed(const Duration(seconds: 5), () {
        if (mounted) {
          // Navigasi langsung ke HomePage
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const HomePage()),
            (route) => false, // Hapus semua route sebelumnya
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/animation/Verifty.json',
              width: 200,
              height: 200,
              repeat: true,
              animate: true,
            ),
            const SizedBox(height: 20),
            const Text(
              'Pinjaman Berhasil!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF001A72),
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                'Pengajuan pinjaman Anda telah berhasil diproses. Anda akan diarahkan ke halaman utama dalam beberapa detik.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}