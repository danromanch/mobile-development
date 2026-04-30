import '../../core/models/user_model.dart';

abstract class AbstractUserRepository {
  Future<void> saveUser(UserModel user);
  Future<UserModel?> getUser();
  Future<void> updateUser(UserModel user);
  Future<void> deleteUser();
  Future<bool> validateCredentials(String email, String password);
}
