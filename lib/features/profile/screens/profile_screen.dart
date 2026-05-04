import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/validators/auth_validator.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../services/mqtt_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  UserModel? _user;
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _loadUser();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final user = await AppDependencies.userRepository.getUser();
    if (!mounted) return;
    if (user == null) {
      await Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    setState(() {
      _user = user;
      _nameController.text = user.name;
      _emailController.text = user.email;
      _phoneController.text = user.phone;
      _isLoading = false;
    });
  }

  Future<void> _saveChanges() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_user == null) return;

    setState(() => _isSaving = true);

    final updated = _user!.copyWith(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    await AppDependencies.userRepository.updateUser(updated);

    if (!mounted) return;
    setState(() {
      _user = updated;
      _isEditing = false;
      _isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully.')),
    );
  }

  void _cancelEdit() {
    setState(() {
      _nameController.text = _user?.name ?? '';
      _emailController.text = _user?.email ?? '';
      _phoneController.text = _user?.phone ?? '';
      _isEditing = false;
    });
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account'),
        content: const Text(
          'This will permanently remove all your data. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await MqttService.instance.disconnect();
    await AppDependencies.userRepository.deleteUser();
    await AppDependencies.clearSession();

    if (!mounted) return;
    await Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Sign out',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await MqttService.instance.disconnect();
    await AppDependencies.clearSession();

    if (!mounted) return;
    await Navigator.pushReplacementNamed(context, '/login');
  }

  String get _initials {
    final name = _user?.name ?? '';
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: false,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _isEditing = true),
              tooltip: 'Edit profile',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _ProfileAvatar(initials: _initials),
              const SizedBox(height: 8),
              Text(
                _user?.name ?? '',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                _user?.email ?? '',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppTheme.subtle),
              ),
              const SizedBox(height: 32),
              AppTextField(
                label: 'Full name',
                icon: Icons.person_outline,
                controller: _nameController,
                readOnly: !_isEditing,
                validator: _isEditing ? AuthValidator.validateName : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Email',
                icon: Icons.mail_outline,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                readOnly: !_isEditing,
                validator: _isEditing ? AuthValidator.validateEmail : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Phone',
                icon: Icons.phone_outlined,
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                readOnly: !_isEditing,
                validator: _isEditing ? AuthValidator.validatePhone : null,
              ),
              const SizedBox(height: 32),
              if (_isEditing) ...[
                AppButton(
                  label: _isSaving ? 'Saving…' : 'Save changes',
                  onTap: _isSaving ? null : _saveChanges,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Cancel',
                  outlined: true,
                  onTap: _cancelEdit,
                ),
              ] else ...[
                AppButton(
                  label: 'Sign out',
                  outlined: true,
                  onTap: _signOut,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _deleteAccount,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: const BorderSide(color: Colors.red),
                    foregroundColor: Colors.red,
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Delete account'),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 48,
      backgroundColor: AppTheme.accent,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
