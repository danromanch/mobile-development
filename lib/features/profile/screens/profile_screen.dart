import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app_theme.dart';
import '../../../core/validators/auth_validator.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit()..load(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    if (name.isEmpty) return '?';
    final p = name.trim().split(' ');
    return (p.length >= 2 ? '${p[0][0]}${p[1][0]}' : p[0][0]).toUpperCase();
  }

  Future<void> _confirmDelete(BuildContext ctx) async {
    if (await showDialog<bool>(
          context: ctx,
          builder: (c) => AlertDialog(
            title: const Text('Delete account'),
            content: const Text('This will permanently remove all your data. This cannot be undone.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
            ],
          ),
        ) ==
        true && ctx.mounted) {
      ctx.read<ProfileCubit>().deleteAccount();
    }
  }

  void _onSave(BuildContext ctx) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ctx.read<ProfileCubit>().saveChanges(name: _nameCtrl.text.trim(), email: _emailCtrl.text.trim(), phone: _phoneCtrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (p, c) => c is ProfileLoggedOut || (c is ProfileLoaded && c.justSaved) || (p is ProfileLoading && c is ProfileLoaded) || (p is ProfileLoaded && p.isEditing && c is ProfileLoaded && !c.isEditing),
      listener: (ctx, state) {
        if (state is ProfileLoggedOut) { Navigator.pushReplacementNamed(ctx, '/login'); return; }
        if (state is ProfileLoaded) {
          _nameCtrl.text = state.user.name;
          _emailCtrl.text = state.user.email;
          _phoneCtrl.text = state.user.phone;
          if (state.justSaved) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Profile updated successfully.')));
        }
      },
      builder: (ctx, state) {
        if (state is! ProfileLoaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile'),
            centerTitle: false,
            actions: [
              if (!state.isEditing)
                IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Edit profile', onPressed: () => ctx.read<ProfileCubit>().startEditing()),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  CircleAvatar(radius: 48, backgroundColor: AppTheme.accent, child: Text(_initials(state.user.name), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700))),
                  const SizedBox(height: 8),
                  Text(state.user.name, style: Theme.of(ctx).textTheme.headlineMedium),
                  Text(state.user.email, style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: AppTheme.subtle)),
                  const SizedBox(height: 32),
                  AppTextField(label: 'Full name', icon: Icons.person_outline, controller: _nameCtrl, readOnly: !state.isEditing, validator: state.isEditing ? AuthValidator.validateName : null),
                  const SizedBox(height: 16),
                  AppTextField(label: 'Email', icon: Icons.mail_outline, controller: _emailCtrl, keyboardType: TextInputType.emailAddress, readOnly: !state.isEditing, validator: state.isEditing ? AuthValidator.validateEmail : null),
                  const SizedBox(height: 16),
                  AppTextField(label: 'Phone', icon: Icons.phone_outlined, controller: _phoneCtrl, keyboardType: TextInputType.phone, readOnly: !state.isEditing, validator: state.isEditing ? AuthValidator.validatePhone : null),
                  const SizedBox(height: 32),
                  if (state.isEditing) ...[
                    AppButton(label: state.isSaving ? 'Saving…' : 'Save changes', onTap: state.isSaving ? null : () => _onSave(ctx)),
                    const SizedBox(height: 12),
                    AppButton(label: 'Cancel', outlined: true, onTap: () => ctx.read<ProfileCubit>().cancelEditing()),
                  ] else ...[
                    AppButton(label: 'Sign out', outlined: true, onTap: () => ctx.read<ProfileCubit>().signOut()),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => _confirmDelete(ctx),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), side: const BorderSide(color: Colors.red), foregroundColor: Colors.red, textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      child: const Text('Delete account'),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
