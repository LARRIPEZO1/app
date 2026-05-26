import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';
import '../../services/socket_service.dart';

class TrackingScreen extends StatefulWidget {
  final String servicioId;
  const TrackingScreen({super.key, required this.servicioId});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  Map<String, dynamic>? _servicio;
  GoogleMapController? _mapController;
  LatLng? _posicionTransportista;
  final Set<Marker> _markers = {};
  bool _cargando = true;
  Timer? _timer;

  final _estados = {
    'pendiente': {
      'label': 'Buscando transportista...',
      'color': Color(0xFFBA7517),
      'emoji': '🔍',
    },
    'asignado': {
      'label': 'Transportista asignado',
      'color': Color(0xFF533AB7),
      'emoji': '✅',
    },
    'en_camino': {
      'label': 'En camino a recogerte',
      'color': Color(0xFF533AB7),
      'emoji': '🚗',
    },
    'recogido': {
      'label': 'Mascota recogida',
      'color': Color(0xFF1D9E75),
      'emoji': '🐾',
    },
    'en_curso': {
      'label': 'Servicio en curso',
      'color': Color(0xFF1D9E75),
      'emoji': '⚡',
    },
    'completado': {
      'label': 'Servicio completado',
      'color': Color(0xFF1D9E75),
      'emoji': '🎉',
    },
    'cancelado': {
      'label': 'Servicio cancelado',
      'color': Color(0xFFE24B4A),
      'emoji': '❌',
    },
  };

  @override
  void initState() {
    super.initState();
    _cargarServicio();
    _conectarSocket();
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _cargarServicio(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mapController?.dispose();
    SocketService.desconectar();
    super.dispose();
  }

  void _conectarSocket() {
    SocketService.conectar(ApiConfig.socketUrl);
    SocketService.unirseAServicio(widget.servicioId);
    SocketService.escucharUbicacion((lat, lng) {
      final pos = LatLng(lat, lng);
      setState(() {
        _posicionTransportista = pos;
        _markers.removeWhere((m) => m.markerId.value == 'transportista');
        _markers.add(
          Marker(
            markerId: const MarkerId('transportista'),
            position: pos,
            infoWindow: const InfoWindow(title: '🚗 Transportista'),
          ),
        );
      });
      _mapController?.animateCamera(CameraUpdate.newLatLng(pos));
    });
  }

  Future<void> _cargarServicio() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.servicios}/${widget.servicioId}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _servicio = jsonDecode(res.body)['servicio'];
          _cargando = false;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F5FF),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF533AB7)),
        ),
      );
    }

    final estado = _servicio?['estado'] ?? 'pendiente';
    final estadoInfo = _estados[estado] ?? _estados['pendiente']!;
    final color = estadoInfo['color'] as Color;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FF),
      body: SafeArea(
        child: Column(
          children: [
            _header(estadoInfo, color),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _mapaReal(),
                    const SizedBox(height: 14),
                    _infoCard(),
                    if (_servicio?['transportista_nombre'] != null) ...[
                      const SizedBox(height: 14),
                      _transportistaCard(),
                    ],
                    const SizedBox(height: 14),
                    _timeline(estado),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapaReal() {
    final posInicial =
        _posicionTransportista ?? const LatLng(-6.0456, -76.9744);

    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: posInicial,
                zoom: 15,
              ),
              markers: _markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              onMapCreated: (ctrl) => _mapController = ctrl,
            ),
            if (_posicionTransportista == null)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Esperando al transportista...',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(Map estadoInfo, Color color) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${estadoInfo['emoji']} Seguimiento',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  estadoInfo['label'] as String,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'En vivo',
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    return _card(
      child: Column(
        children: [
          _fila(
            Icons.pets_rounded,
            'Mascota',
            _servicio?['mascota_nombre'] ?? '',
          ),
          _divider(),
          _fila(
            Icons.directions_car_rounded,
            'Servicio',
            (_servicio?['tipo'] ?? '').toString().toUpperCase(),
          ),
          _divider(),
          _fila(
            Icons.attach_money_rounded,
            'Precio',
            'S/. ${_servicio?['precio'] ?? ''}',
          ),
          _divider(),
          _fila(
            Icons.payment_rounded,
            'Pago',
            _servicio?['pago_metodo'] == 'efectivo'
                ? '💵 Efectivo'
                : '📱 MercadoPago',
          ),
        ],
      ),
    );
  }

  Widget _transportistaCard() {
    return _card(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFEEEDFE),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                (_servicio?['transportista_nombre'] ?? 'T')[0].toUpperCase(),
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF533AB7),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _servicio?['transportista_nombre'] ?? '',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A0E5E),
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFBA7517),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_servicio?['transportista_calificacion'] ?? ''}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _iconBtn(
            Icons.phone_rounded,
            const Color(0xFFEEEDFE),
            const Color(0xFF533AB7),
          ),
          const SizedBox(width: 8),
          _iconBtn(
            Icons.chat_rounded,
            const Color(0xFFE1F5EE),
            const Color(0xFF1D9E75),
          ),
        ],
      ),
    );
  }

  Widget _timeline(String estadoActual) {
    final pasos = [
      {'key': 'pendiente', 'label': 'Servicio solicitado'},
      {'key': 'asignado', 'label': 'Transportista asignado'},
      {'key': 'en_camino', 'label': 'En camino a recogerte'},
      {'key': 'recogido', 'label': 'Mascota recogida'},
      {'key': 'en_curso', 'label': 'Servicio en curso'},
      {'key': 'completado', 'label': 'Completado'},
    ];
    final idx = pasos.indexWhere((p) => p['key'] == estadoActual);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progreso',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A0E5E),
            ),
          ),
          const SizedBox(height: 14),
          ...pasos.asMap().entries.map((e) {
            final i = e.key;
            final hecho = i <= idx;
            final activo = i == idx;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: hecho
                            ? const Color(0xFF1D9E75)
                            : const Color(0xFFF5F4FF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: hecho
                              ? const Color(0xFF1D9E75)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Icon(
                        hecho ? Icons.check_rounded : Icons.circle,
                        color: hecho ? Colors.white : Colors.grey.shade300,
                        size: hecho ? 14 : 6,
                      ),
                    ),
                    if (i < pasos.length - 1)
                      Container(
                        width: 2,
                        height: 26,
                        color: hecho && i < idx
                            ? const Color(0xFF1D9E75)
                            : Colors.grey.shade200,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 26),
                  child: Text(
                    e.value['label']!,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                      color: activo
                          ? const Color(0xFF1A0E5E)
                          : hecho
                          ? Colors.grey
                          : Colors.grey.shade400,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
      ],
    ),
    child: child,
  );

  Widget _fila(IconData icon, String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF533AB7), size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
        ),
        const Spacer(),
        Text(
          valor,
          style: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A0E5E),
          ),
        ),
      ],
    ),
  );

  Widget _iconBtn(IconData icon, Color bg, Color color) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: 20),
  );

  Widget _divider() => Divider(color: Colors.grey.shade100, height: 1);
}
