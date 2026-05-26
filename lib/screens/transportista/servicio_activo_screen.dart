import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';
import '../../services/socket_service.dart';

class ServicioActivoScreen extends StatefulWidget {
  final Map<String, dynamic> servicio;
  const ServicioActivoScreen({super.key, required this.servicio});

  @override
  State<ServicioActivoScreen> createState() => _ServicioActivoScreenState();
}

class _ServicioActivoScreenState extends State<ServicioActivoScreen> {
  GoogleMapController? _mapController;
  LatLng? _miPosicion;
  StreamSubscription<Position>? _posicionSub;
  String _estado = 'asignado';
  bool _cargando = false;

  final _estados = [
    {
      'key': 'asignado',
      'label': 'Ir a recoger',
      'next': 'en_camino',
      'color': Color(0xFF533AB7),
    },
    {
      'key': 'en_camino',
      'label': 'Mascota recogida',
      'next': 'recogido',
      'color': Color(0xFF533AB7),
    },
    {
      'key': 'recogido',
      'label': 'Iniciar servicio',
      'next': 'en_curso',
      'color': Color(0xFF1D9E75),
    },
    {
      'key': 'en_curso',
      'label': 'Finalizar',
      'next': 'completado',
      'color': Color(0xFF1D9E75),
    },
    {
      'key': 'completado',
      'label': 'Completado ✓',
      'next': null,
      'color': Color(0xFF1D9E75),
    },
  ];

  @override
  void initState() {
    super.initState();
    _estado = widget.servicio['estado'] ?? 'asignado';
    _iniciarGPS();
  }

  @override
  void dispose() {
    _posicionSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  void _iniciarGPS() {
    SocketService.conectar(ApiConfig.socketUrl);
    SocketService.unirseAServicio(widget.servicio['id']);

    _posicionSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen((pos) {
          final latLng = LatLng(pos.latitude, pos.longitude);
          setState(() => _miPosicion = latLng);

          // Enviar ubicación en tiempo real al cliente
          SocketService.enviarUbicacion(
            widget.servicio['id'],
            pos.latitude,
            pos.longitude,
          );

          _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
        });
  }

  Future<void> _cambiarEstado(String nuevoEstado) async {
    setState(() => _cargando = true);
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.patch(
        Uri.parse('${ApiConfig.servicios}/${widget.servicio['id']}/estado'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'estado': nuevoEstado}),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _estado = nuevoEstado);
        if (nuevoEstado == 'completado') {
          _posicionSub?.cancel();
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) Navigator.pop(context);
        }
      }
    } catch (_) {}
    setState(() => _cargando = false);
  }

  Map<String, dynamic> get _estadoActual => _estados.firstWhere(
    (e) => e['key'] == _estado,
    orElse: () => _estados[0],
  );

  @override
  Widget build(BuildContext context) {
    final info = _estadoActual;
    final color = info['color'] as Color;

    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      body: SafeArea(
        child: Column(
          children: [
            _header(color),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _mapaCard(),
                    const SizedBox(height: 14),
                    _infoServicioCard(),
                    const SizedBox(height: 14),
                    _timelineCard(),
                    const SizedBox(height: 20),
                    if (info['next'] != null) _botonAccion(info, color),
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

  Widget _header(Color color) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.9), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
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
                  'Servicio en curso',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  widget.servicio['cliente_nombre'] ?? '',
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
                  'GPS activo',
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

  Widget _mapaCard() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: _miPosicion == null
            ? Container(
                color: const Color(0xFFE8F5E9),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        color: Color(0xFF1D9E75),
                        strokeWidth: 2,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Obteniendo GPS...',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _miPosicion!,
                  zoom: 16,
                ),
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                markers: {
                  Marker(
                    markerId: const MarkerId('yo'),
                    position: _miPosicion!,
                    infoWindow: const InfoWindow(title: '📍 Tu ubicación'),
                  ),
                },
                onMapCreated: (ctrl) => _mapController = ctrl,
              ),
      ),
    );
  }

  Widget _infoServicioCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          _fila(
            Icons.person_rounded,
            'Cliente',
            widget.servicio['cliente_nombre'] ?? '',
          ),
          _div(),
          _fila(
            Icons.pets_rounded,
            'Mascota',
            widget.servicio['mascota_nombre'] ?? '',
          ),
          _div(),
          _fila(
            Icons.location_on_rounded,
            'Origen',
            widget.servicio['origen_direccion'] ?? '',
          ),
          if ((widget.servicio['destino_direccion'] ?? '').isNotEmpty) ...[
            _div(),
            _fila(
              Icons.flag_rounded,
              'Destino',
              widget.servicio['destino_direccion'] ?? '',
            ),
          ],
          _div(),
          _fila(
            Icons.attach_money_rounded,
            'Ganancia',
            'S/. ${((double.tryParse(widget.servicio['precio'].toString()) ?? 0) * 0.85).toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }

  Widget _timelineCard() {
    final orden = _estados.map((e) => e['key'] as String).toList();
    final idx = orden.indexOf(_estado);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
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
          ..._estados.asMap().entries.map((e) {
            final i = e.key;
            final paso = e.value;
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
                    if (i < _estados.length - 1)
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
                    paso['label'] as String,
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

  Widget _botonAccion(Map info, Color color) {
    return GestureDetector(
      onTap: _cargando ? null : () => _cambiarEstado(info['next'] as String),
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.8), color]),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: _cargando
              ? const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                )
              : Text(
                  info['label'] as String,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _fila(IconData icon, String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF1D9E75), size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            valor,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A0E5E),
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    ),
  );

  Widget _div() => Divider(color: Colors.grey.shade100, height: 1);
}
