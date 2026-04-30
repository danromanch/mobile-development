import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/abstract_delivery_repository.dart';
import '../repositories/abstract_user_repository.dart';
import '../repositories/local_delivery_repository.dart';
import '../repositories/local_user_repository.dart';
import '../storage/abstract_storage.dart';
import '../storage/shared_prefs_storage.dart';

class AppDependencies {
  AppDependencies._();

  static late final AbstractUserRepository userRepository;
  static late final AbstractStorage _storage;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _storage = SharedPrefsStorage(prefs);
    userRepository = LocalUserRepository(_storage);
  }

  static AbstractDeliveryRepository deliveryRepositoryFor(String userId) =>
      LocalDeliveryRepository(_storage, userId);
}
