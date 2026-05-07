import '../../../core/models/user_model.dart';

sealed class ProfileState {
  const ProfileState();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    required this.user,
    this.isEditing = false,
    this.isSaving = false,
    this.justSaved = false,
  });

  final UserModel user;
  final bool isEditing;
  final bool isSaving;
  final bool justSaved;

  ProfileLoaded copyWith({
    UserModel? user,
    bool? isEditing,
    bool? isSaving,
    bool? justSaved,
  }) =>
      ProfileLoaded(
        user: user ?? this.user,
        isEditing: isEditing ?? this.isEditing,
        isSaving: isSaving ?? this.isSaving,
        justSaved: justSaved ?? this.justSaved,
      );
}

class ProfileError extends ProfileState {
  const ProfileError(this.message);
  final String message;
}

class ProfileLoggedOut extends ProfileState {
  const ProfileLoggedOut();
}
