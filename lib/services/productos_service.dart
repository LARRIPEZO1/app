import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api.dart';
import '../services/auth_service.dart';

class ProductosService {
  static Future<List<dynamic>> obtenerDestacados() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.productos}/destacados'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['productos'];
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
