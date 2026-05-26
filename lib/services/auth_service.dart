import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class AuthService {
  static Future<Map<String, dynamic>> registrar({
    required String nombre,
    required String email,
    required String telefono,
    required String password,
    required String ciudad,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.usuarios}/registro'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'email': email,
          'telefono': telefono,
          'password': password,
          'ciudad': ciudad,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        await guardarToken(data['token']);
        return {'exito': true, 'data': data};
      } else {
        return {'exito': false, 'error': data['error']};
      }
    } catch (e) {
      return {'exito': false, 'error': 'Error de conexión con el servidor'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.usuarios}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await guardarToken(data['token']);
        await guardarUsuario(data['usuario']);
        return {'exito': true, 'data': data};
      } else {
        return {'exito': false, 'error': data['error']};
      }
    } catch (e) {
      return {'exito': false, 'error': 'Error de conexión con el servidor'};
    }
  }

  static Future<void> guardarToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> guardarUsuario(Map<String, dynamic> usuario) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('usuario', jsonEncode(usuario));
  }

  static Future<String?> obtenerToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, dynamic>?> obtenerUsuario() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('usuario');
    if (data == null) return null;
    return jsonDecode(data);
  }

  static Future<String> obtenerRol() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('usuario');

    if (data == null) return 'cliente';

    final usuario = jsonDecode(data);

    return usuario['rol'] ?? 'cliente';
  }

  static Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('usuario');
  }

  static Future<bool> estaLogueado() async {
    final token = await obtenerToken();
    return token != null;
  }
}
