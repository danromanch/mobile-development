import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/dependencies/app_dependencies.dart';
import '../../../services/mqtt_service.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit() : super(ProfileLoading());

  Future<void> load() async {
    emit(ProfileLoading());
    final user = await AppDependencies.userRepository.getUser();
    if (user == null) {
      emit(ProfileLoggedOut());
      return;
    }
    emit(ProfileLoaded(user: user));
  }

  void startEditing() {
    final current = state;
    if (current is ProfileLoaded) emit(current.copyWith(isEditing: true));
  }

  void cancelEditing() {
    final current = state;
    if (current is ProfileLoaded) emit(current.copyWith(isEditing: false));
  }

  Future<void> saveChanges({
    required String name,
    required String email,
    required String phone,
  }) async {
    final current = state;
    if (current is! ProfileLoaded) return;
    emit(current.copyWith(isSaving: true));
    final updated = current.user.copyWith(name: name, email: email, phone: phone);
    await AppDependencies.userRepository.updateUser(updated);
    emit(ProfileLoaded(user: updated, justSaved: true));
  }

  Future<void> signOut() async {
    await MqttService.instance.disconnect();
    await AppDependencies.clearSession();
    emit(ProfileLoggedOut());
  }

  Future<void> deleteAccount() async {
    await MqttService.instance.disconnect();
    await AppDependencies.userRepository.deleteUser();
    await AppDependencies.clearSession();
    emit(ProfileLoggedOut());
  }
}
