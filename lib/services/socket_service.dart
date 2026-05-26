import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  static IO.Socket? _socket;

  static void conectar(String baseUrl) {
    _socket = IO.io(
      baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );
    _socket!.connect();
  }

  static void unirseAServicio(String servicioId) {
    _socket?.emit('unirse_servicio', servicioId);
  }

  static void enviarUbicacion(String servicioId, double lat, double lng) {
    _socket?.emit('ubicacion', {
      'servicio_id': servicioId,
      'latitud': lat,
      'longitud': lng,
    });
  }

  static void escucharUbicacion(Function(double lat, double lng) onUbicacion) {
    _socket?.on('ubicacion_actualizada', (data) {
      final lat = double.tryParse(data['latitud'].toString()) ?? 0;
      final lng = double.tryParse(data['longitud'].toString()) ?? 0;
      onUbicacion(lat, lng);
    });
  }

  static void desconectar() {
    _socket?.disconnect();
    _socket = null;
  }
}
