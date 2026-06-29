import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/prescription_provider.dart';
import 'package:aarogyam/providers/chat_provider.dart';
import 'package:aarogyam/providers/notification_provider.dart';
import 'package:aarogyam/providers/report_provider.dart';
import 'package:aarogyam/screens/auth/auth_gateway_screen.dart';
import 'package:aarogyam/screens/dashboard/admin_dashboard.dart';
import 'package:aarogyam/screens/dashboard/doctor_dashboard.dart';
import 'package:aarogyam/screens/dashboard/patient_dashboard.dart';
import 'package:aarogyam/screens/splash_screen.dart';
import 'package:aarogyam/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AarogyamApp extends StatelessWidget {
  const AarogyamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppAuthProvider()),
        ChangeNotifierProvider(create: (_) => AppointmentProvider()),
        ChangeNotifierProvider(create: (_) => PrescriptionProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Aarogyam',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const SplashScreen(),
      ),
    );
  }
}

class AppEntryScreen extends StatelessWidget {
  const AppEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppAuthProvider>(
      builder: (context, auth, _) {
        if (auth.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 1. If not authenticated or Firebase user is null, show Auth Screen immediately.
        // This prevents attempting to resolve roles for non-existent users.
        if (!auth.isAuthenticated || auth.firebaseUser == null) {
          return const AuthGatewayScreen();
        }

        // 2. If authenticated but profile/role is still loading, show loader.
        if (auth.appUser == null) {
          // Profile failed to load due to permission/network error
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  const Text('Failed to load profile data.'),
                  if (auth.authError != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        auth.authError!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => auth.refreshUser(),
                    child: const Text('Retry Connection'),
                  ),
                  TextButton(
                    onPressed: () => auth.signOut(),
                    child: const Text('Log Out'),
                  ),
                ],
              ),
            ),
          );
        }
        // 4. Resolve role and navigate to the appropriate dashboard.
        final role = auth.appUser!.role.trim();
        final subRole = auth.appUser!.subRole?.trim();

        if (role == 'patient') {
          if (subRole == 'Patient') {
            return const PatientDashboard();
          } else {
            return const Scaffold(
              body: Center(
                child: Text('Access Denied. Invalid role configuration.'),
              ),
            );
          }
        } else if (role == 'staff') {
          switch (subRole) {
            case 'Senior Doctor':
            case 'Junior Doctor':
              return const DoctorDashboard();
            case 'Admin':
              return const AdminDashboard();
            default:
              return const Scaffold(
                body: Center(
                  child: Text('Access Denied. Unknown Staff role.'),
                ),
              );
          }
        } else {
          return const Scaffold(
            body: Center(
              child: Text('Access Denied. Unable to resolve role.'),
            ),
          );
        }
      },
    );
  }
}
