import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../core/models/user_model.dart';
import '../../../core/validators/auth_validator.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../data/services/api_service.dart';
import '../../../services/connectivity_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    try {
      final online = await ConnectivityService.instance.hasConnection();

      if (online) {
        try {
          final result = await const ApiService().login(email: email, password: password);
          final token = result['token'] as String;
          final apiUser = result['user'] as Map<String, dynamic>;
          final user = UserModel(
            name: apiUser['name'] as String,
            email: apiUser['email'] as String,
            phone: '',
            password: password,
          );
          await AppDependencies.userRepository.saveUser(user);
          await AppDependencies.saveToken(token);
          await AppDependencies.saveSession(email);
          if (!mounted) return;
          await navigator.pushReplacementNamed('/home');
          return;
        } catch (e) {
          final msg = e.toString().toLowerCase();
          if (msg.contains('invalid credentials') || msg.contains('unauthorized')) {
            messenger.showSnackBar(const SnackBar(
              content: Text('Invalid email or password.'),
              backgroundColor: Colors.redAccent,
            ));
            return;
          }
          // Server/network error → fall through to local credential check
        }
      }

      // Offline or server unreachable: validate locally cached credentials.
      final valid = await AppDependencies.userRepository
          .validateCredentials(email, password);
      if (!mounted) return;
      if (valid) {
        await AppDependencies.saveSession(email);
        await navigator.pushReplacementNamed('/home');
      } else {
        messenger.showSnackBar(const SnackBar(
          content: Text('Invalid email or password.'),
          backgroundColor: Colors.redAccent,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                const _AppLogo(),
                const SizedBox(height: 40),
                Text(
                  'Welcome back',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to your Smart Mailbox',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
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
                  label: 'Password',
                  hint: '••••••••',
                  obscure: true,
                  icon: Icons.lock_outline,
                  controller: _passwordController,
                  validator: AuthValidator.validatePassword,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: _isLoading ? 'Signing in…' : 'Sign In',
                  onTap: _isLoading ? null : _signIn,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Create account',
                  outlined: true,
                  onTap: () => Navigator.pushNamed(context, '/register'),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.mark_email_unread_outlined,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'SmartBox',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
        ),
      ],
    );
  }
}
