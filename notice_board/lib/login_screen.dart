import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'parent_home.dart';
import 'register_screen.dart';
import 'admin_dashboard.dart';
import 'teacher_home.dart'; // ✅ NEW: Teacher home screen

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();

  // ─── NEW: Track selected role tab ───
  String _selectedRole  = 'parent'; // 'parent' | 'teacher' | 'admin'
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      return;
    }

    final auth = Provider.of<AppAuthProvider>(context, listen: false);
    final success = await auth.login(
      _emailController.text,
      _passwordController.text,
    );

    if (success && mounted) {
      final actualRole = auth.role;

      // ─── Role mismatch check ───
      if (actualRole != _selectedRole) {
        await auth.logout(); // sign out immediately
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'This account is registered as "$actualRole". '
                'Please select the correct role tab.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      _navigateByRole(actualRole);
    }
  }

  // ─── Route user to correct home screen ───
  void _navigateByRole(String role) {
    final Widget destination;

    switch (role) {
      case 'admin':
        destination = const AdminDashboard();
        break;
      case 'teacher':
        destination = const TeacherHomeScreen();
        break;
      case 'student':
      case 'parent':
      default:
        destination = const ParentHomeScreen();
        break;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ─── Logo ───
                const Icon(
                  Icons.campaign,
                  size: 70,
                  color: Colors.indigo,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Notice Board',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to continue',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 30),

                // ─── NEW: Role Selector Tabs ───
                _buildRoleSelector(),
                const SizedBox(height: 30),

                // ─── Email ───
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Password ───
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                ),
                const SizedBox(height: 12),

                // ─── Error Message ───
                if (auth.errorMessage.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            auth.errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // ─── Login Button ───
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: auth.isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: auth.isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(
                            'Login as ${_selectedRole[0].toUpperCase()}'
                            '${_selectedRole.substring(1)}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Register Links ───
                _buildRegisterLinks(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Role selector (Parent / Teacher / Admin) ───
  Widget _buildRoleSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          _roleTab('parent',  Icons.family_restroom, 'Parent'),
          _roleTab('teacher', Icons.school,           'Teacher'),
          _roleTab('admin',   Icons.admin_panel_settings, 'Admin'),
        ],
      ),
    );
  }

  Widget _roleTab(String role, IconData icon, String label) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.indigo : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.indigo,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.indigo,
                  fontSize: 12,
                  fontWeight: isSelected
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterLinks() {
    if (_selectedRole == 'parent') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('New parent? '),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RegisterScreen(),
              ),
            ),
            child: const Text(
              'Register here',
              style: TextStyle(
                color: Colors.indigo,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    if (_selectedRole == 'teacher') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('New teacher? '),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TeacherRegisterScreen(),
              ),
            ),
            child: const Text(
              'Register here',
              style: TextStyle(
                color: Colors.indigo,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    // Admin: no self-registration
    return const Text(
      'Admin accounts are managed by the system.',
      style: TextStyle(color: Colors.grey, fontSize: 13),
      textAlign: TextAlign.center,
    );
  }
}