import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/auth/auth_cubit.dart';
import '../../bloc/auth/auth_state.dart';
import '../widgets/brand_logo.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _phoneController = TextEditingController();
  final _companyController = TextEditingController();
  String? _avatarPath;

  String? _validateName(String value) {
    if (value.trim().isEmpty) return 'Name is required';
    if (value.trim().length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  String? _validateEmail(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Email is required';
    if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
    return null;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  String? _validatePhone(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Phone number is required';
    final normalized = v.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    if (normalized.length < 7 || normalized.length > 15) return 'Enter a valid phone number';
    return null;
  }

  String? _validateCompany(String value) {
    if (value.trim().isEmpty) return 'Company is required';
    return null;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state.error != null && state.error!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error!)));
        }
        if (state.message != null && state.message!.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) {
        final user = state.user;
        if (user == null) {
          return const Center(child: Text('No profile loaded', style: TextStyle(color: AppColors.textSecondary)));
        }

        if (_phoneController.text != (user.phoneNumber ?? '')) _phoneController.text = user.phoneNumber ?? '';
        _avatarPath ??= user.avatar;
        if ((user.avatar ?? '').isNotEmpty && _avatarPath != user.avatar) {
          _avatarPath = user.avatar;
        }
        final companyValue = (user.additionalData['company'] ?? '').toString();
        if (_companyController.text != companyValue) _companyController.text = companyValue;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(child: BrandLogo(fontSize: 24, compact: true)),
            const SizedBox(height: 14),
            Column(
              children: [
                GestureDetector(
                  onTap: () => _showPhotoSourcePicker(context),
                  child: Stack(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
                        child: ClipOval(
                          child: _buildAvatarImage(user.initials),
                        ),
                      ),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  user.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  '${(user.phoneNumber ?? '').isEmpty ? 'No phone yet' : user.phoneNumber}  •  ${user.email}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Profile Details',
              subtitle: 'Company and account metadata.',
              children: [
                _InfoLine(label: 'Role', value: (user.role ?? 'dispatcher').toUpperCase()),
                _InfoLine(label: 'Company', value: (user.additionalData['company'] ?? 'Not set').toString()),
                _InfoLine(label: 'Member Since', value: '${user.createdAt.year}-${user.createdAt.month.toString().padLeft(2, '0')}-${user.createdAt.day.toString().padLeft(2, '0')}'),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Settings',
              subtitle: 'Update your personal information and credentials.',
              children: [
                _SettingRow(
                  icon: Icons.person_outline,
                  label: 'Change Name',
                  onTap: () => _showUpdateDialog(
                    context,
                    title: 'Change Name',
                    controller: TextEditingController(text: user.name),
                    hint: 'Enter full name',
                    validator: _validateName,
                    onSave: (value) => context.read<AuthCubit>().updateProfile(name: value),
                  ),
                ),
                _SettingRow(
                  icon: Icons.mail_outline,
                  label: 'Change Email',
                  onTap: () => _showSensitiveUpdateDialog(
                    context,
                    title: 'Change Email',
                    fieldHint: 'Enter new email',
                    valueValidator: _validateEmail,
                    onSave: (newValue, currentPassword) => context.read<AuthCubit>().updateProfile(email: newValue, currentPassword: currentPassword),
                  ),
                ),
                _SettingRow(
                  icon: Icons.lock_outline,
                  label: 'Change Password',
                  onTap: () => _showSensitiveUpdateDialog(
                    context,
                    title: 'Change Password',
                    fieldHint: 'Enter new password',
                    obscureNewValue: true,
                    valueValidator: _validatePassword,
                    onSave: (newValue, currentPassword) => context.read<AuthCubit>().updateProfile(password: newValue, currentPassword: currentPassword),
                  ),
                ),
                _SettingRow(
                  icon: Icons.phone_outlined,
                  label: 'Change Phone Number',
                  onTap: () => _showUpdateDialog(
                    context,
                    title: 'Change Phone Number',
                    controller: _phoneController,
                    hint: 'Enter new phone number',
                    validator: _validatePhone,
                    onSave: (value) => context.read<AuthCubit>().updateProfile(phoneNumber: value),
                  ),
                ),
                _SettingRow(
                  icon: Icons.business_outlined,
                  label: 'Change Company',
                  onTap: () => _showUpdateDialog(
                    context,
                    title: 'Change Company',
                    controller: _companyController,
                    hint: 'Enter company name',
                    validator: _validateCompany,
                    onSave: (value) => context.read<AuthCubit>().updateProfile(additionalData: {'company': value}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _VerificationStatusCard(
              emailVerified: user.emailVerified,
              email: user.email,
              isLoading: state.isLoading,
              onSendVerification: () => context.read<AuthCubit>().sendVerificationEmail(),
              onRefreshStatus: () => context.read<AuthCubit>().refreshProfile(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: state.isLoading ? null : context.read<AuthCubit>().signOut,
                child: const Text('LOG OUT'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAvatarImage(String initials) {
    if (_avatarPath == null || _avatarPath!.isEmpty) {
      return Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28)));
    }

    if (_avatarPath!.startsWith('http')) {
      return Image.network(
        _avatarPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28))),
      );
    }

    if (!kIsWeb) {
      return Image.file(
        File(_avatarPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28))),
      );
    }

    return Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28)));
  }

  Future<void> _showPhotoSourcePicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () async {
                Navigator.pop(context);
                await _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                await _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(source: source, imageQuality: 85);
      if (xFile == null || !mounted) return;

      setState(() => _avatarPath = xFile.path);
      await context.read<AuthCubit>().updateProfile(avatar: xFile.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not set profile photo. Please allow camera/gallery permission.')),
      );
    }
  }

  Future<void> _showUpdateDialog(
    BuildContext context, {
    required String title,
    required TextEditingController controller,
    required String hint,
    required Future<bool> Function(String value) onSave,
    String? Function(String value)? validator,
    bool obscureText = false,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(title),
            content: TextField(
              controller: controller,
              obscureText: obscureText,
              decoration: InputDecoration(hintText: hint, errorText: errorText),
              onChanged: (_) {
                if (errorText != null) {
                  setDialogState(() => errorText = null);
                }
              },
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  final value = controller.text.trim();
                  final error = validator?.call(value);
                  if (error != null) {
                    setDialogState(() => errorText = error);
                    return;
                  }
                  final ok = await onSave(value);
                  if (context.mounted && ok) Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSensitiveUpdateDialog(
    BuildContext context, {
    required String title,
    required String fieldHint,
    required Future<bool> Function(String newValue, String currentPassword) onSave,
    String? Function(String value)? valueValidator,
    bool obscureNewValue = false,
  }) async {
    final valueController = TextEditingController();
    final currentPasswordController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) {
        String? newValueError;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: valueController,
                  obscureText: obscureNewValue,
                  decoration: InputDecoration(hintText: fieldHint, errorText: newValueError),
                  onChanged: (_) {
                    if (newValueError != null) {
                      setDialogState(() => newValueError = null);
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: currentPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(hintText: 'Current password'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  final newValue = valueController.text.trim();
                  final currentPassword = currentPasswordController.text.trim();
                  final error = valueValidator?.call(newValue);
                  if (error != null) {
                    setDialogState(() => newValueError = error);
                    return;
                  }
                  final ok = await onSave(newValue, currentPassword);
                  if (context.mounted && ok) Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SettingRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 18, color: AppColors.textPrimary))),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _VerificationStatusCard extends StatelessWidget {
  final bool emailVerified;
  final String email;
  final bool isLoading;
  final VoidCallback onSendVerification;
  final VoidCallback onRefreshStatus;
  const _VerificationStatusCard({
    required this.emailVerified,
    required this.email,
    required this.isLoading,
    required this.onSendVerification,
    required this.onRefreshStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Verification Status', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 3),
          Text('Email: $email', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
            child: Text(emailVerified ? 'Email Verified' : 'Email Verification Pending', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isLoading ? null : onRefreshStatus,
                  child: const Text('Refresh Status'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: emailVerified || isLoading ? null : onSendVerification,
                  child: const Text('Send Verification'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
