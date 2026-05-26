import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api.dart';
import '../services/auth_service.dart';

class ServiciosService {
  static Future<List<dynamic>> obtenerMisServicios() async {
    try {
      final token = await AuthService.obtenerToken();
      final response = await http.get(
        Uri.parse(ApiConfig.servicios),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['servicios'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}
