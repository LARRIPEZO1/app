import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';
import '../../services/socket_service.dart';
import 'servicio_activo_screen.dart';
import '../../services/fcm_service.dart';

class HomeTransportistaScreen extends StatefulWidget {
  const HomeTransportistaScreen({super.key});

  @override
  State<HomeTransportistaScreen> createState() =>
      _HomeTransportistaScreenState();
}

class _HomeTransportistaScreenState extends State<HomeTransportistaScreen> {
  Map<String, dynamic>? _usuario;
  Map<String, dynamic>? _perfil;
  List<dynamic> _solicitudes = [];
  bool _disponible = false;
  bool _cargando = true;
  Timer? _timer;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    FcmService.inicializar();
    _cargarDatos();
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _cargarSolicitudes(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    final usuario = await AuthService.obtenerUsuario();
    setState(() => _usuario = usuario);
    await _cargarSolicitudes();
    await _cargarPerfil();
  }

  Future<void> _cargarSolicitudes() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.servicios}/activos'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _solicitudes = jsonDecode(
            res.body,
          )['servicios'].where((s) => s['estado'] == 'pendiente').toList();
          _cargando = false;
        });
      }
    } catch (_) {
      setState(() => _cargando = false);
    }
  }

  Future<void> _cargarPerfil() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.transportistas}/perfil/yo'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _perfil = jsonDecode(res.body)['transportista']);
      }
    } catch (_) {}
  }

  Future<void> _toggleDisponible() async {
    setState(() => _disponible = !_disponible);
    if (_disponible) _iniciarEnvioUbicacion();
  }

  void _iniciarEnvioUbicacion() {
    SocketService.conectar(ApiConfig.socketUrl);
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      if (_disponible) {
        SocketService.enviarUbicacion('global', pos.latitude, pos.longitude);
      }
    });
  }

  Future<void> _aceptarServicio(Map<String, dynamic> servicio) async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.patch(
        Uri.parse('${ApiConfig.servicios}/${servicio['id']}/estado'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'estado': 'asignado'}),
      );
      if (res.statusCode == 200 && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ServicioActivoScreen(servicio: servicio),
          ),
        ).then((_) => _cargarSolicitudes());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      body: SafeArea(
        child: Column(
          children: [
            if (_tabIndex != 1 && _tabIndex != 2) _header(),
            Expanded(
              child: _cargando
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF1D9E75),
                      ),
                    )
                  : IndexedStack(
                      index: _tabIndex,
                      children: [
                        _buildSolicitudes(),
                        _buildHistorial(),
                        _buildPerfil(),
                      ],
                    ),
            ),
            _bottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final nombre = _usuario?['nombre']?.split(' ')[0] ?? 'Transportista';
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF085041), Color(0xFF1D9E75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hola, $nombre 👋',
                    style: GoogleFonts.nunito(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Panel de transportista',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () async {
                  await AuthService.cerrarSesion();
                  if (mounted)
                    Navigator.pushReplacementNamed(context, '/login');
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Toggle disponibilidad
          GestureDetector(
            onTap: _toggleDisponible,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.13),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _disponible ? '🟢 Disponible' : '🔴 No disponible',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _disponible
                            ? 'Recibes solicitudes ahora'
                            : 'Activa para recibir solicitudes',
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 26,
                    decoration: BoxDecoration(
                      color: _disponible
                          ? Colors.white
                          : Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 200),
                      alignment: _disponible
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.all(3),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: _disponible
                              ? const Color(0xFF1D9E75)
                              : Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSolicitudes() {
    return _solicitudes.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🐾', style: TextStyle(fontSize: 60)),
                const SizedBox(height: 16),
                Text(
                  'Sin solicitudes aún',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF085041),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _disponible
                      ? 'Las solicitudes aparecerán aquí'
                      : 'Actívate para recibir solicitudes',
                  style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: _solicitudes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _solicitudCard(_solicitudes[i]),
          );
  }

  Widget _solicitudCard(Map<String, dynamic> s) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          // Header tarjeta
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F5EE),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.directions_car_rounded,
                      color: Color(0xFF085041),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      (s['tipo'] ?? '')
                          .toString()
                          .replaceAll('_', ' ')
                          .toUpperCase(),
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF085041),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D9E75),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Nueva',
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Cuerpo
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _infoFila(Icons.person_rounded, s['cliente_nombre'] ?? ''),
                const SizedBox(height: 8),
                _infoFila(Icons.pets_rounded, s['mascota_nombre'] ?? ''),
                const SizedBox(height: 8),
                _infoFila(
                  Icons.location_on_rounded,
                  s['origen_direccion'] ?? '',
                ),
                if (s['destino_direccion'] != null &&
                    s['destino_direccion'].toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _infoFila(Icons.flag_rounded, s['destino_direccion']),
                ],
                const SizedBox(height: 12),
                // Precio
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF085041), Color(0xFF1D9E75)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tu ganancia',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        'S/. ${((double.tryParse(s['precio'].toString()) ?? 0) * 0.85).toStringAsFixed(2)}',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _aceptarServicio(s),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF085041), Color(0xFF1D9E75)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              'Aceptar',
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {},
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F4FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Center(
                            child: Text(
                              'Rechazar',
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorial() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF085041), Color(0xFF1D9E75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mi historial',
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Todos tus servicios realizados',
                style: GoogleFonts.nunito(fontSize: 13, color: Colors.white60),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('📋', style: TextStyle(fontSize: 60)),
                const SizedBox(height: 16),
                Text(
                  'Sin servicios aún',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF085041),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tus servicios completados aparecerán aquí',
                  style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPerfil() {
    final nombre = _perfil?['nombre'] ?? _usuario?['nombre'] ?? '';
    final email = _perfil?['email'] ?? _usuario?['email'] ?? '';
    final telefono = _perfil?['telefono'] ?? '';
    final ciudad = _perfil?['ciudad'] ?? '';
    final vehiculo = _perfil?['vehiculo'] ?? 'No especificado';
    final placa = _perfil?['placa'] ?? 'No especificada';
    final calif = _perfil?['calificacion']?.toString() ?? '0.0';
    final certif = _perfil?['certificado'] == true;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF085041), Color(0xFF1D9E75)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      nombre.isNotEmpty ? nombre[0].toUpperCase() : 'T',
                      style: GoogleFonts.nunito(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  nombre,
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  email,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        certif ? Icons.verified_rounded : Icons.pending_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        certif
                            ? 'Transportista certificado'
                            : 'Pendiente de certificación',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _statBox(calif, '⭐', 'Calificación'),
                const SizedBox(width: 10),
                _statBox('0', '🚗', 'Servicios'),
                const SizedBox(width: 10),
                _statBox('100%', '⏰', 'Puntualidad'),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _infoCard(Icons.phone_rounded, 'Teléfono', telefono),
                const SizedBox(height: 10),
                _infoCard(Icons.location_city_rounded, 'Ciudad', ciudad),
                const SizedBox(height: 10),
                _infoCard(Icons.directions_car_rounded, 'Vehículo', vehiculo),
                const SizedBox(height: 10),
                _infoCard(Icons.badge_rounded, 'Placa', placa),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    await AuthService.cerrarSesion();
                    if (mounted)
                      Navigator.pushReplacementNamed(context, '/login');
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCEBEB),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: Color(0xFFE24B4A),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Cerrar sesión',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFE24B4A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String valor, String emoji, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text(
              valor,
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF085041),
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(IconData icon, String label, String valor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE1F5EE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF1D9E75), size: 20),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.nunito(fontSize: 11, color: Colors.grey),
              ),
              Text(
                valor,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A0E5E),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoFila(IconData icon, String texto) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1D9E75), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: const Color(0xFF1A0E5E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bottomNav() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Inicio'},
      {'icon': Icons.history_rounded, 'label': 'Historial'},
      {'icon': Icons.person_rounded, 'label': 'Perfil'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final activo = _tabIndex == i;
              return GestureDetector(
                onTap: () => setState(() => _tabIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: activo
                        ? const Color(0xFF1D9E75).withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i]['icon'] as IconData,
                        color: activo ? const Color(0xFF1D9E75) : Colors.grey,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i]['label'] as String,
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: activo
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: activo ? const Color(0xFF1D9E75) : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
