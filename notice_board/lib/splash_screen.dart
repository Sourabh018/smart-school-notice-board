import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'login_screen.dart';
import 'parent_home.dart';
import 'admin_dashboard.dart';
import 'teacher_home.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    // ─── Wait for splash display ───
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final auth = Provider.of<AppAuthProvider>(context, listen: false);

    // ─── Wait until auth is initialized ───
    if (!auth.initialized) {
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return !auth.initialized;
      });
    }

    if (!mounted) return;

    // ─── Role-based Navigation ───
    if (!auth.isLoggedIn) {
      // Not logged in → Login Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else if (auth.role == 'admin') {
      // Admin → Admin Dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
      );
    } else if (auth.role == 'teacher') {
      // Teacher → Teacher Home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TeacherHomeScreen()),
      );
    } else if (auth.role == 'parent') {
      // Parent → Parent Home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ParentHomeScreen()),
      );
    } else {
      // Unknown role → Login Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            
            // ─── App Logo ───
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                // ✅ Updated: withOpacity → withValues
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.campaign,
                size: 80,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),

            // ─── App Name ───
            const Text(
              'Notice Board',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),

            // ─── Subtitle ───
            Text(
              'School Communication App',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 48),

            // ─── Loading Indicator ───
            const CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 3,
            ),
            
          ],
        ),
      ),
    );
  }
}