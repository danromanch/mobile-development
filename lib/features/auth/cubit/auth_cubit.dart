import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/user_model.dart';
import '../../../data/dependencies/app_dependencies.dart';
import '../../../services/connectivity_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  Future<void> signIn(String email, String password) async {
    emit(AuthLoading());
    try {
      final online = await ConnectivityService.instance.hasConnection();
      if (online) {
        try {
          final result = await AppDependencies.api.login(email: email, password: password);
          final token = result['token'] as String;
          final raw = result['user'] as Map<String, dynamic>;
          await AppDependencies.userRepository.saveUser(UserModel(
            name: raw['name'] as String,
            email: raw['email'] as String,
            phone: '',
            password: password,
          ));
          await AppDependencies.saveToken(token);
          await AppDependencies.saveSession(email);
          emit(AuthSuccess());
          return;
        } catch (e) {
          final msg = e.toString().toLowerCase();
          if (msg.contains('invalid credentials') || msg.contains('unauthorized')) {
            emit(AuthFailure('Invalid email or password.'));
            return;
          }
          // Server unreachable → fall through to local check
        }
      }
      final valid = await AppDependencies.userRepository.validateCredentials(email, password);
      if (valid) {
        await AppDependencies.saveSession(email);
        emit(AuthSuccess());
      } else {
        emit(AuthFailure('Invalid email or password.'));
      }
    } catch (_) {
      emit(AuthFailure('An unexpected error occurred.'));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    emit(AuthLoading());
    try {
      final user = UserModel(name: name, email: email, phone: phone, password: password);
      final online = await ConnectivityService.instance.hasConnection();
      if (online) {
        try {
          final result = await AppDependencies.api.register(name: name, email: email, password: password);
          final token = result['token'] as String;
          await AppDependencies.userRepository.saveUser(user);
          await AppDependencies.saveToken(token);
          await AppDependencies.saveSession(email);
          emit(AuthSuccess());
          return;
        } catch (e) {
          if (e.toString().toLowerCase().contains('already exists')) {
            emit(AuthFailure('Email already registered. Please sign in.'));
            return;
          }
          // Server unreachable → save locally
        }
      }
      await AppDependencies.userRepository.saveUser(user);
      await AppDependencies.saveSession(email);
      emit(AuthSuccess());
    } catch (_) {
      emit(AuthFailure('Registration failed. Please try again.'));
    }
  }
}
