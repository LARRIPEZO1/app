import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api.dart';
import '../services/auth_service.dart';

class ProveedoresService {
  static Future<List<dynamic>> obtenerActivos() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.proveedores}/activos'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['proveedores'];
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
