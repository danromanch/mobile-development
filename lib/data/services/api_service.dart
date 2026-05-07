import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/models/delivery_model.dart';

class ApiService {
  // Android emulator  → http://10.0.2.2:8080/api
  // iOS simulator     → http://localhost:8080/api
  // Physical device   → http://<your-LAN-IP>:8080/api
  static const String _base = 'http://10.0.2.2:8080/api';

  final String? token;

  const ApiService({this.token});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await http
        .post(
          Uri.parse('$_base/register'),
          headers: _headers,
          body: jsonEncode({'name': name, 'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 201) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(res.body.trim());
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await http
        .post(
          Uri.parse('$_base/login'),
          headers: _headers,
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) return jsonDecode(res.body) as Map<String, dynamic>;
    throw Exception(res.body.trim());
  }

  Future<List<DeliveryModel>> fetchDeliveries() async {
    final res = await http
        .get(Uri.parse('$_base/deliveries'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List)
          .map((e) => DeliveryModel.fromApi(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load deliveries (${res.statusCode})');
  }

  Future<DeliveryModel> addDelivery(DeliveryModel d) async {
    final res = await http
        .post(
          Uri.parse('$_base/deliveries'),
          headers: _headers,
          body: jsonEncode({
            'cell': d.cell,
            'sender_name': d.senderName,
            'item_description': d.itemDescription,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 201) {
      return DeliveryModel.fromApi(jsonDecode(res.body) as Map<String, dynamic>);
    }
    throw Exception(res.body.trim());
  }

  Future<void> removeDelivery(int id) async {
    final res = await http
        .delete(
          Uri.parse('$_base/deliveries'),
          headers: _headers,
          body: jsonEncode({'id': id}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 204) {
      throw Exception('Failed to remove delivery (${res.statusCode})');
    }
  }
}
