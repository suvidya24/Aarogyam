import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/auth/forgot_password_dialog.dart';
import 'package:aarogyam/utils/auth_error_handler.dart';
import 'package:aarogyam/widgets/auth_shell.dart';
import 'package:aarogyam/widgets/password_text_field.dart';
import 'package:aarogyam/widgets/role_selection_cards.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class StaffAuthPage extends StatefulWidget {
  const StaffAuthPage({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  State<StaffAuthPage> createState() => _StaffAuthPageState();
}

class _StaffAuthPageState extends State<StaffAuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;
  String _selectedRole = 'Senior Doctor';

  static const roleOptions = [
    RoleOption(label: 'Admin', icon: Icons.admin_panel_settings_rounded),
    RoleOption(label: 'Senior Doctor', icon: Icons.medical_services_rounded),
    RoleOption(label: 'Junior Doctor', icon: Icons.local_hospital_rounded),
  ];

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
          expectedRole: 'staff',
        );
      } else {
        await auth.signUp(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          role: 'staff',
          subRole: _selectedRole,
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
    final width = MediaQuery.sizeOf(context).width;
    final showHeroPanel = width > 980;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeroPanel)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 20, top: 8),
                child: _StaffIllustrationPanel(isLogin: _isLogin),
              ),
            ),
          Expanded(
            flex: showHeroPanel ? 2 : 1,
            child: AuthShell(
              title: _isLogin ? 'Hospital Staff Login' : 'Create Staff Account',
              subtitle: 'Professional access for doctors and admins',
              trailing: FilledButton.tonalIcon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
                label: const Text('User Portal'),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    if (!_isLogin)
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Full Name'),
                        validator: (v) =>
                            (v == null || v.trim().length < 3) ? 'Enter valid name' : null,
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
                    if (!_isLogin) const SizedBox(height: 18),
                    if (!_isLogin)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Select Your Hospital Role',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (!_isLogin) const SizedBox(height: 10),
                    if (!_isLogin)
                      RoleSelectionCards(
                        options: roleOptions,
                        selectedRole: _selectedRole,
                        onChanged: (value) => setState(() => _selectedRole = value),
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
                            : Text(_isLogin ? 'Login as Staff' : 'Create Staff Account'),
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
                                        expectedRole: 'staff',
                                        defaultSubRole: _selectedRole,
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
                      child:
                          Text(_isLogin ? 'Create Staff Account' : 'Already have account? Login'),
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
          ),
        ],
      ),
    );
  }
}

class _StaffIllustrationPanel extends StatelessWidget {
  const _StaffIllustrationPanel({required this.isLogin});

  final bool isLogin;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B7FAB), Color(0xFF1D4E89), Color(0xFF204C5D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.monitor_heart_rounded, color: Colors.white, size: 44),
          const SizedBox(height: 18),
          Text(
            isLogin ? 'Hospital Operations Portal' : 'Create Staff Access Securely',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'Manage doctors, appointments, analytics, and healthcare workflows with a premium SaaS-grade interface.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 40),
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white.withValues(alpha: 0.12),
            ),
            child: const Center(
              child: Icon(Icons.local_hospital_rounded, color: Colors.white, size: 78),
            ),
          ),
        ],
      ),
    );
  }
}
