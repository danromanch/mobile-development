import 'package:flutter/material.dart';

import '../../../core/models/user_model.dart';
import '../../../core/validators/auth_validator.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../data/services/api_service.dart';
import '../../../services/connectivity_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final phone = _phoneController.text.trim();
      final password = _passwordController.text;
      final user = UserModel(name: name, email: email, phone: phone, password: password);

      final online = await ConnectivityService.instance.hasConnection();

      if (online) {
        try {
          final result = await const ApiService()
              .register(name: name, email: email, password: password);
          final token = result['token'] as String;
          await AppDependencies.userRepository.saveUser(user);
          await AppDependencies.saveToken(token);
          await AppDependencies.saveSession(email);
          if (!mounted) return;
          await navigator.pushReplacementNamed('/home');
          return;
        } catch (e) {
          if (e.toString().toLowerCase().contains('already exists')) {
            messenger.showSnackBar(const SnackBar(
              content: Text('Email already registered. Please sign in.'),
              backgroundColor: Colors.orange,
            ));
            return;
          }
          // Server/network error → save locally and continue
        }
      }

      // Offline: register locally only.
      await AppDependencies.userRepository.saveUser(user);
      await AppDependencies.saveSession(email);
      if (!mounted) return;
      await navigator.pushReplacementNamed('/home');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create account'),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Full name',
                hint: 'John Doe',
                icon: Icons.person_outline,
                controller: _nameController,
                validator: AuthValidator.validateName,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Email',
                hint: 'you@example.com',
                icon: Icons.mail_outline,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: AuthValidator.validateEmail,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Phone',
                hint: '+380 XX XXX XX XX',
                icon: Icons.phone_outlined,
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                validator: AuthValidator.validatePhone,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Password',
                hint: '••••••••',
                obscure: true,
                icon: Icons.lock_outline,
                controller: _passwordController,
                validator: AuthValidator.validatePassword,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Confirm password',
                hint: '••••••••',
                obscure: true,
                icon: Icons.lock_outline,
                controller: _confirmController,
                validator: (v) => AuthValidator.validateConfirmPassword(
                  v,
                  _passwordController.text,
                ),
              ),
              const SizedBox(height: 32),
              AppButton(
                label: _isLoading ? 'Creating account…' : 'Create account',
                onTap: _isLoading ? null : _register,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account?'),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Sign in'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
