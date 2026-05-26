import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api.dart';
import 'auth_service.dart';

class FcmService {
  static final _messaging = FirebaseMessaging.instance;

  static Future<void> inicializar() async {
    // Pedir permisos
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Obtener token y guardarlo en el backend
    final token = await _messaging.getToken();
    if (token != null) await _guardarToken(token);

    // Escuchar cuando se renueva el token
    _messaging.onTokenRefresh.listen(_guardarToken);

    // Notificación cuando la app está en primer plano
    FirebaseMessaging.onMessage.listen((mensaje) {
      print('Notificación recibida: ${mensaje.notification?.title}');
    });
  }

  static Future<void> _guardarToken(String token) async {
    try {
      final authToken = await AuthService.obtenerToken();
      final rol = await AuthService.obtenerRol();
      if (authToken == null) return;

      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/tokens/guardar'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'fcm_token': token, 'tipo': rol}),
      );
    } catch (_) {}
  }
}
