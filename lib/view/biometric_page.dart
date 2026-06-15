import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/controllers/auth_controller.dart';
import 'package:pokedexapp/controllers/biometric_controller.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class BiometricPage extends StatefulWidget {
  const BiometricPage({super.key});

  @override
  State<BiometricPage> createState() => _BiometricPageState();
}

class _BiometricPageState extends State<BiometricPage> {
  @override
  void initState() {
    super.initState();
    // Otomatis panggil biometrik saat layar muncul
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BiometricController>().checkAvailability();
      _authenticate();
    });
  }

  void _authenticate() async {
    final bio = context.read<BiometricController>();
    final auth = context.read<AuthController>();

    final authenticated = await bio.authenticate();
    if (authenticated && mounted) {
      final success = await auth.biometricLogin();
      if (success && mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final userName = auth.currentUser?.fullName ?? 'User';

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.style, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 24),
            Text(
              'Selamat Datang Kembali,',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.onSurfaceVariant,
                  ),
            ),
            Text(
              userName,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
            ),
            const SizedBox(height: 48),

            // Fingerprint icon
            Consumer<BiometricController>(
              builder: (context, bio, _) {
                return Column(
                  children: [
                    GestureDetector(
                      onTap: _authenticate,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.surfaceContainer,
                          border: Border.all(
                            color: bio.status == 'AUTHENTICATED'
                                ? AppTheme.tertiary
                                : AppTheme.primary.withValues(alpha: 0.4),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.2),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.fingerprint,
                          size: 48,
                          color: bio.status == 'AUTHENTICATED'
                              ? AppTheme.tertiary
                              : AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Ketuk untuk masuk',
                      style: TextStyle(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    if (bio.status.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        bio.status,
                        style: TextStyle(
                          color: bio.status == 'AUTHENTICATED'
                              ? AppTheme.tertiary
                              : AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 100),

            // Login with other account
            TextButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                await context.read<AuthController>().logout();
                if (mounted) {
                  navigator.pushReplacementNamed(AppRoutes.login);
                }
              },
              child: const Text(
                'Masuk dengan akun lain',
                style: TextStyle(color: AppTheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}