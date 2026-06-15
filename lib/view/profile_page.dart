import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/view/widgets/bottom_nav_bar.dart';
import 'package:pokedexapp/controllers/auth_controller.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Consumer<AuthController>(
                  builder: (context, auth, _) {
                    return Column(
                      children: [
                        _buildProfileHero(context, auth),
                        const SizedBox(height: 32),
                        _buildAccountSettings(context, auth),
                        const SizedBox(height: 16),
                        _buildToolsSection(context),
                        const SizedBox(height: 16),
                        _buildAcademicSection(context),
                        const SizedBox(height: 16),
                        _buildLogoutButton(context, auth),
                        const SizedBox(height: 80),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.4),
        border: Border(bottom: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Text('Profile', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppTheme.primary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildProfileHero(BuildContext context, AuthController auth) {
    final user = auth.currentUser;
    return Column(
      children: [
        GestureDetector(
          onTap: () => _pickImage(context, auth),
          child: Stack(
            children: [
              Container(
                width: 128,
                height: 128,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppTheme.primary, AppTheme.tertiary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.background, width: 4),
                  ),
                  child: ClipOval(
                    child: user?.profileImagePath != null
                        ? Image.file(File(user!.profileImagePath!), fit: BoxFit.cover)
                        : Container(
                            color: AppTheme.surfaceContainerHigh,
                            child: const Icon(Icons.person, size: 48, color: AppTheme.primary),
                          ),
                  ),
                ),
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryContainer,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                  ),
                  child: const Icon(Icons.edit, size: 16, color: AppTheme.onPrimaryContainer),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(user?.fullName ?? 'User', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(user?.email ?? '', style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _buildAccountSettings(BuildContext context, AuthController auth) {
    final user = auth.currentUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PENGATURAN AKUN', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.outline, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _buildSettingItem(
                Icons.person_outline,
                'Edit Profil',
                user?.fullName ?? 'Ubah nama & username',
                () async {
                  await Navigator.pushNamed(context, AppRoutes.editProfile);
                  // Refresh happens automatically via Provider
                },
              ),
              Divider(height: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.2)),
              _buildSettingItem(
                Icons.lock_outline,
                'Ubah Password',
                '••••••••••••',
                () => Navigator.pushNamed(context, AppRoutes.changePassword),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToolsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('TOOLS', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.outline, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _buildSettingItem(Icons.payments, 'Konversi Mata Uang', 'USD, IDR, JPY', () => Navigator.pushNamed(context, AppRoutes.currency), iconColor: AppTheme.tertiary),
              Divider(height: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.2)),
              _buildSettingItem(Icons.schedule, 'Konversi Waktu', 'WIB, WITA, WIT, London', () => Navigator.pushNamed(context, AppRoutes.timezone), iconColor: AppTheme.tertiary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAcademicSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('AKADEMIK', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.outline, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.zero,
          borderColor: AppTheme.tertiary.withValues(alpha: 0.2),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, AppRoutes.saranKesan),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.tertiary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.school, color: AppTheme.tertiary),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pesan & Kesan MK TPM', style: TextStyle(fontWeight: FontWeight.w600)),
                          Text('Feedback mata kuliah', style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward, color: AppTheme.tertiary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthController auth) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          await auth.logout();
          if (context.mounted) {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          }
        },
        icon: const Icon(Icons.logout),
        label: const Text('Keluar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.error,
          side: BorderSide(color: AppTheme.error.withValues(alpha: 0.3)),
          backgroundColor: AppTheme.errorContainer.withValues(alpha: 0.1),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildSettingItem(IconData icon, String title, String subtitle, VoidCallback onTap, {Color? iconColor}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (iconColor ?? AppTheme.primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor ?? AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.outlineVariant),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context, AuthController auth) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512);
    if (image != null) {
      await auth.updateProfileImage(image.path);
    }
  }
}
