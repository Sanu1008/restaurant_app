// lib/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';

class ApiService {
  // 1. Login
  Future<bool> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('${Config.baseUrl}/api/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'username': username, 'password': password}),
    );
    return response.statusCode == 200;
  }

  // 2. Fetch Tables
  Future<List<TableModel>> fetchTables() async {
    final response = await http.get(Uri.parse('${Config.baseUrl}/api/tables'));
    if (response.statusCode == 200) {
      List data = json.decode(response.body);
      return data.map((json) => TableModel.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load tables');
    }
  }

  // 3. Add Guest Group
  Future<void> addGuestGroup(int tableId, int guestCount, String username) async {
    await http.post(
      Uri.parse('${Config.baseUrl}/api/guest-groups'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'tableId': tableId,
        'guestCount': guestCount,
        'usernames': username,
      }),
    );
  }
}