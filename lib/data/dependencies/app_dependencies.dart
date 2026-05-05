import 'package:shared_preferences/shared_preferences.dart';

import '../../services/connectivity_service.dart';
import '../repositories/abstract_delivery_repository.dart';
import '../repositories/abstract_user_repository.dart';
import '../repositories/hybrid_delivery_repository.dart';
import '../repositories/local_delivery_repository.dart';
import '../repositories/local_user_repository.dart';
import '../services/api_service.dart';
import '../storage/abstract_storage.dart';
import '../storage/shared_prefs_storage.dart';

class AppDependencies {
  AppDependencies._();

  static late final AbstractUserRepository userRepository;
  static late final AbstractStorage _storage;
  static ApiService _api = const ApiService();
  static ApiService get api => _api;

  static const _sessionKey = 'session_active_email';
  static const _tokenKey = 'auth_token';

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _storage = SharedPrefsStorage(prefs);
    userRepository = LocalUserRepository(_storage);

    final token = await _storage.read(_tokenKey);
    _api = ApiService(token: token);

    ConnectivityService.instance.startMonitoring();
  }

  static AbstractDeliveryRepository deliveryRepositoryFor(String userId) =>
      HybridDeliveryRepository(
        _api,
        LocalDeliveryRepository(_storage, userId),
        ConnectivityService.instance,
      );

  static Future<void> saveToken(String token) async {
    await _storage.write(_tokenKey, token);
    _api = ApiService(token: token);
  }

  static Future<void> clearToken() async {
    await _storage.delete(_tokenKey);
    _api = const ApiService();
  }

  static Future<void> saveSession(String email) =>
      _storage.write(_sessionKey, email);

  static Future<String?> getSession() => _storage.read(_sessionKey);

  static Future<void> clearSession() async {
    await clearToken();
    await _storage.delete(_sessionKey);
  }
}
