import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const String baseUrl =
      "https://om-backend-sxzp.onrender.com"; // deployed on render.com

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "password": password}),
    );

    return jsonDecode(response.body);
  }

  /// SIGNUP
  Future<Map<String, dynamic>> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/signup"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "email": email, "password": password}),
    );

    return jsonDecode(response.body);
  }

  /// DELETE ACCOUNT
  Future<void> deleteAccount() async {
    const storage = FlutterSecureStorage();
    final token = await storage.read(
      key: 'jwt_token',
    ); //jwt-token is in local storage

    if (token != null && token.isNotEmpty) {
      final response = await http
          .delete(
            Uri.parse(
              "$baseUrl/delete-account",
            ), // <-- Apne Go route se match kar lena (e.g. /delete-account ya /account)
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception("Server returned ${response.statusCode}");
      }
    }
  }
}
