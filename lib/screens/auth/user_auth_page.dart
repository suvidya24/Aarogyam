import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/auth/forgot_password_dialog.dart';
import 'package:aarogyam/utils/auth_error_handler.dart';
import 'package:aarogyam/widgets/auth_shell.dart';
import 'package:aarogyam/widgets/password_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UserAuthPage extends StatefulWidget {
  const UserAuthPage({super.key, required this.onMoveNext});
  final VoidCallback onMoveNext;

  @override
  State<UserAuthPage> createState() => _UserAuthPageState();
}

class _UserAuthPageState extends State<UserAuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final auth = context.read<AppAuthProvider>();
      if (_isLogin) {
        await auth.signIn(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          expectedRole: 'patient',
        );
      } else {
        await auth.signUp(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          role: 'patient',
          subRole: 'Patient',
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Auth Error: $e\n$stackTrace');
      if (!mounted) return;
      context.read<AppAuthProvider>().setError(e.toString());
      AuthErrorHandler.showErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: AuthShell(
        title: _isLogin ? 'Patient Login' : 'Create Patient Account',
        subtitle: 'Friendly access for users and families',
        trailing: FilledButton.tonalIcon(
          onPressed: widget.onMoveNext,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('Hospital Portal'),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (!_isLogin)
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Enter valid name' : null,
                ),
              if (!_isLogin) const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Please enter a valid email address.';
                  final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                  if (!emailRegex.hasMatch(v.trim())) {
                    return 'Please enter a valid email address.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              PasswordTextField(
                controller: _passwordCtrl,
                label: 'Password',
                validator: (v) {
                  if (v == null || v.length < 8) {
                    return 'Password must contain at least 8 characters.';
                  }
                  return null;
                },
              ),
              if (!_isLogin) const SizedBox(height: 12),
              if (!_isLogin)
                PasswordTextField(
                  controller: _confirmCtrl,
                  label: 'Confirm Password',
                  validator: (v) => v != _passwordCtrl.text ? 'Passwords do not match' : null,
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isLogin ? 'Login' : 'Create Account'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () async {
                          setState(() => _loading = true);
                          try {
                            await context.read<AppAuthProvider>().signInWithGoogle(
                                  expectedRole: 'patient',
                                  defaultSubRole: 'Patient',
                                );
                          } catch (e, stackTrace) {
                            debugPrint('Google Auth Error: $e\n$stackTrace');
                            if (!context.mounted) return;
                            context.read<AppAuthProvider>().setError(e.toString());
                            AuthErrorHandler.showErrorDialog(context, e);
                          } finally {
                            if (mounted) setState(() => _loading = false);
                          }
                        },
                  icon: const Icon(Icons.g_mobiledata),
                  label: const Text('Continue with Google'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(_isLogin ? 'Create Account' : 'Already have an account? Login'),
              ),
              if (_isLogin)
                TextButton(
                  onPressed: () => showForgotPasswordDialog(context),
                  child: const Text('Forgot Password?'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
