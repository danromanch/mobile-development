import '../../core/models/user_model.dart';
import '../storage/abstract_storage.dart';
import 'abstract_user_repository.dart';

class LocalUserRepository implements AbstractUserRepository {
  LocalUserRepository(this._storage);

  final AbstractStorage _storage;

  static const _userKey = 'user_data';

  @override
  Future<void> saveUser(UserModel user) =>
      _storage.write(_userKey, user.toJsonString());

  @override
  Future<UserModel?> getUser() async {
    final data = await _storage.read(_userKey);
    if (data == null) return null;
    return UserModel.fromJsonString(data);
  }

  @override
  Future<void> updateUser(UserModel user) =>
      _storage.write(_userKey, user.toJsonString());

  @override
  Future<void> deleteUser() => _storage.delete(_userKey);

  @override
  Future<bool> validateCredentials(String email, String password) async {
    final user = await getUser();
    if (user == null) return false;
    return user.email == email.trim() && user.password == password;
  }
}
