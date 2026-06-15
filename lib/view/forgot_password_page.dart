import 'package:flutter/material.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/services/database_service.dart';
import 'package:pokedexapp/services/encryption_service.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _fullnameCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();

  bool _isVerified = false;
  bool _isLoading = false;
  bool _obscure = true;

  void _verifyUser() async {
    if (_usernameCtrl.text.isEmpty || _fullnameCtrl.text.isEmpty) {
      _showError('Isi username dan nama lengkap sesuai akun kamu');
      return;
    }

    setState(() => _isLoading = true);
    final user = DatabaseService.getUser(_usernameCtrl.text.trim());
    setState(() => _isLoading = false);

    if (user != null &&
        user.fullName.toLowerCase() == _fullnameCtrl.text.trim().toLowerCase()) {
      setState(() => _isVerified = true);
    } else {
      _showError('Data tidak cocok. Pastikan username dan nama lengkap benar.');
    }
  }

  void _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final user = DatabaseService.getUser(_usernameCtrl.text.trim());
      if (user != null) {
        final newSalt = EncryptionService.generateSalt();
        final newHash = EncryptionService.hashPassword(
          _newPasswordCtrl.text.trim(),
          newSalt,
        );
        user.passwordHash = newHash;
        user.salt = newSalt;
        await DatabaseService.updateUser(user);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Password berhasil direset! Silakan login.'),
              backgroundColor: AppTheme.tertiaryContainer,
            ),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      _showError('Gagal mereset password');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.errorContainer,
      ),
    );
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _fullnameCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reset Password',
          style: TextStyle(color: AppTheme.onSurface),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),

              // App Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.lock_reset, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                _isVerified ? 'Buat Password Baru' : 'Verifikasi Identitas',
                style: teks.headlineSmall?.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isVerified
                    ? 'Identitas terverifikasi! Masukkan password baru kamu.'
                    : 'Masukkan data akun kamu untuk verifikasi',
                style: teks.bodyMedium?.copyWith(
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.8),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Form Card
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: _isVerified ? _buildResetForm() : _buildVerifyForm(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tahap 1: Verifikasi Identitas
  Widget _buildVerifyForm() {
    return Column(
      children: [
        TextField(
          controller: _usernameCtrl,
          style: const TextStyle(color: AppTheme.onSurface),
          decoration: const InputDecoration(
            labelText: 'Username',
            labelStyle: TextStyle(color: AppTheme.outline),
            prefixIcon: Icon(Icons.person_outline, color: AppTheme.outline),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _fullnameCtrl,
          style: const TextStyle(color: AppTheme.onSurface),
          decoration: const InputDecoration(
            labelText: 'Nama Lengkap',
            labelStyle: TextStyle(color: AppTheme.outline),
            prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.outline),
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _verifyUser,
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Verifikasi Akun'),
          ),
        ),
      ],
    );
  }

  // Tahap 2: Input Password Baru
  Widget _buildResetForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _newPasswordCtrl,
            obscureText: _obscure,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: InputDecoration(
              labelText: 'Password Baru',
              labelStyle: const TextStyle(color: AppTheme.outline),
              prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: AppTheme.outline,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => v!.length < 8 ? 'Minimal 8 karakter' : null,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _resetPassword,
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan Password Baru'),
            ),
          ),
        ],
      ),
    );
  }
}
