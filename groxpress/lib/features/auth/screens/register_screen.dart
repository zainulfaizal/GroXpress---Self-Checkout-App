import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/gro_text_field.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_storage.dart';
import 'package:groxpress/features/customer/shell/customer_shell.dart';
import 'package:groxpress/features/admin/screens/admin_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _doRegister() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final confirm = _confirmPassword.text;

    // Make sure all fields are filled
    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    // Confirm password must match password
    if (password != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // Send registration data to Laravel
      await ApiService().register(name: name, email: email, password: password);

      final role = await AuthStorage.role();
      if (!mounted) return;

      // Redirect based on the role returned by backend
      if (role == 'admin' || role == 'staff' || role == 'manager') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => AdminShell()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CustomerShell()),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: Column(
        children: [
          // Green header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 64, 16, 22),
            decoration: AppTheme.greenHeader(),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GroXpress',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Create your account to start shopping.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Registration form
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Register',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),

                GroTextField(
                  controller: _name,
                  label: 'Full Name',
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                const SizedBox(height: 12),

                GroTextField(
                  controller: _email,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                const SizedBox(height: 12),

                GroTextField(
                  controller: _password,
                  label: 'Password',
                  obscureText: true,
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
                const SizedBox(height: 12),

                GroTextField(
                  controller: _confirmPassword,
                  label: 'Confirm Password',
                  obscureText: true,
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                ),
                const SizedBox(height: 16),

                PrimaryButton(
                  text: _loading ? 'Creating...' : 'Create account',
                  onPressed: _loading ? null : _doRegister,
                ),
                const SizedBox(height: 12),

                PrimaryButton(
                  text: 'Back to login',
                  outlined: true,
                  onPressed: _loading ? null : () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}