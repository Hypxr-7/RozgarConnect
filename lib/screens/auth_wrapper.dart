import 'package:flutter/material.dart';
import 'package:rozgar_connect/services/auth_service.dart';
import 'package:rozgar_connect/services/user_service.dart';
import 'package:rozgar_connect/models/user_type.dart';
import 'package:rozgar_connect/screens/sign_in_screen.dart';
import 'package:rozgar_connect/screens/employer_dashboard.dart';
import 'package:rozgar_connect/screens/labourer_dashboard.dart';
import 'package:rozgar_connect/screens/admin_dashboard.dart'; // 👈 NEW

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final userService = UserService();

    return StreamBuilder(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        print('🔍 AuthWrapper - Connection State: ${snapshot.connectionState}');
        print('🔍 AuthWrapper - Has Data: ${snapshot.hasData}');
        print('🔍 AuthWrapper - User: ${snapshot.data?.uid}');

        // Show loading indicator while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // If user is logged in, determine which dashboard to show
        if (snapshot.hasData) {
          print('✅ User is authenticated: ${snapshot.data!.uid}');
          final firebaseUser = snapshot.data!;

          return StreamBuilder(
            stream: userService.getUserProfileStream(firebaseUser.uid),
            builder: (context, userSnapshot) {
              print(
                  '🔍 UserProfile - Connection State: ${userSnapshot.connectionState}');
              print('🔍 UserProfile - Has Data: ${userSnapshot.hasData}');
              print('🔍 UserProfile - Data: ${userSnapshot.data?.userType}');

              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (userSnapshot.hasError) {
                print('❌ Error loading user profile: ${userSnapshot.error}');
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 60, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${userSnapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            await authService.signOut();
                          },
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (userSnapshot.hasData && userSnapshot.data != null) {
                final user = userSnapshot.data!;
                print('✅ Routing to ${user.userType} dashboard');

                // Check if account is disabled
                if (user.isDisabled) {
                  print('⚠️ Account is disabled, signing out');
                  // Sign out the disabled user
                  Future.microtask(() async {
                    await authService.signOut();
                  });
                  
                  return Scaffold(
                    body: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.block,
                              size: 80,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Account Disabled',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Your account has been disabled by an administrator. Please contact support for assistance.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 32),
                            ElevatedButton(
                              onPressed: () async {
                                await authService.signOut();
                              },
                              child: const Text('Back to Sign In'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                // 👇 NEW: route admin separately
                if (user.userType == UserType.admin) {
                  return AdminDashboard(user: user);
                } else if (user.userType == UserType.employer) {
                  return EmployerDashboard(user: user);
                } else {
                  return LabourerDashboard(user: user);
                }
              }

              // If no user profile found, show loading screen with timeout
              print('⚠️ No user profile found yet, waiting...');

              // Use a FutureBuilder with delay to add timeout logic
              return FutureBuilder(
                future: Future.delayed(const Duration(seconds: 5)),
                builder: (context, delaySnapshot) {
                  if (delaySnapshot.connectionState ==
                      ConnectionState.waiting) {
                    // Still within timeout period - show loading
                    return const Scaffold(
                      body: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Setting up your profile...'),
                          ],
                        ),
                      ),
                    );
                  } else {
                    // Timeout reached - profile still not found
                    return Scaffold(
                      body: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline,
                                  size: 80, color: Colors.orange),
                              const SizedBox(height: 16),
                              const Text(
                                'Profile Not Found',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Your profile could not be loaded. This may be due to a sync issue.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 32),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await authService.signOut();
                                },
                                icon: const Icon(Icons.logout),
                                label: const Text('Sign Out and Try Again'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                },
              );
            },
          );
        }

        print('❌ User is not authenticated');
        // If user is not logged in, show sign in screen
        return const SignInScreen();
      },
    );
  }
}
