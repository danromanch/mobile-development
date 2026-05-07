import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:torch_plugin/torch_plugin.dart';

import '../../../core/validators/auth_validator.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(),
      child: const _RegisterView(),
    );
  }
}

class _RegisterView extends StatefulWidget {
  const _RegisterView();

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _torchOn = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccess) {
          Navigator.pushReplacementNamed(context, '/home');
        } else if (state is AuthFailure) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.message),
            backgroundColor: Colors.orange,
          ));
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Create account'),
            centerTitle: false,
            actions: [
              IconButton(
                icon: Icon(_torchOn ? Icons.flashlight_on : Icons.flashlight_off),
                tooltip: 'Toggle flashlight',
                onPressed: () async {
                  if (_torchOn) {
                    await TorchPlugin.offLight(context);
                  } else {
                    await TorchPlugin.onLight(context);
                  }
                  if (!mounted) return;
                  setState(() => _torchOn = !_torchOn);
                },
              ),
            ],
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
                    validator: (v) => AuthValidator.validateConfirmPassword(v, _passwordController.text),
                  ),
                  const SizedBox(height: 32),
                  AppButton(
                    label: isLoading ? 'Creating account…' : 'Create account',
                    onTap: isLoading ? null : () => _submit(context),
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
      },
    );
  }
}
