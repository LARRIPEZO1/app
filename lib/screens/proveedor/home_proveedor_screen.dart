import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';
import 'citas_screen.dart';
import 'productos_proveedor_screen.dart';

class HomeProveedorScreen extends StatefulWidget {
  const HomeProveedorScreen({super.key});

  @override
  State<HomeProveedorScreen> createState() => _HomeProveedorScreenState();
}

class _HomeProveedorScreenState extends State<HomeProveedorScreen> {
  Map<String, dynamic>? _usuario;
  Map<String, dynamic>? _perfil;
  List<dynamic> _solicitudes = [];
  bool _cargando = true;
  int _tabIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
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
    await _cargarPerfil();
    await _cargarSolicitudes();
  }

  Future<void> _cargarPerfil() async {
    try {
      final token = await AuthService.obtenerToken();
      final id = _usuario?['id'];
      if (id == null) return;
      final res = await http.get(
        Uri.parse('${ApiConfig.proveedores}/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _perfil = jsonDecode(res.body)['proveedor']);
      }
    } catch (_) {}
  }

  Future<void> _cargarSolicitudes() async {
    try {
      final token = await AuthService.obtenerToken();
      final id = _usuario?['id'];
      if (id == null) return;
      final res = await http.get(
        Uri.parse('${ApiConfig.servicios}/activos'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        final todos = jsonDecode(res.body)['servicios'] as List;
        setState(() {
          _solicitudes = todos
              .where(
                (s) => s['proveedor_id'] == id && s['estado'] == 'pendiente',
              )
              .toList();
          _cargando = false;
        });
      }
    } catch (_) {
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FF),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF533AB7)),
            )
          : SafeArea(
              child: Column(
                children: [
                  if (_tabIndex == 0) _header(),
                  Expanded(
                    child: IndexedStack(
                      index: _tabIndex,
                      children: [
                        _buildInicio(),
                        CitasScreen(proveedorId: _usuario?['id'] ?? ''),
                        ProductosProveedorScreen(
                          proveedorId: _usuario?['id'] ?? '',
                        ),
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
    final nombre = _perfil?['nombre'] ?? _usuario?['nombre'] ?? '';
    final plan = _perfil?['plan'] ?? 'basico';
    final esPremium = plan == 'premium';

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _perfil?['tipo'] ?? 'Proveedor',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              if (esPremium)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFD700).withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Text('👑', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        'Top Vet',
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFFD700),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  await AuthService.cerrarSesion();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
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
          // Stats rápidos
          Row(
            children: [
              _statChip(
                Icons.star_rounded,
                '${_perfil?['calificacion'] ?? '0.0'}',
                'Rating',
              ),
              const SizedBox(width: 8),
              _statChip(
                Icons.pending_actions_rounded,
                '${_solicitudes.length}',
                'Pendientes',
              ),
              const SizedBox(width: 8),
              _statChip(Icons.check_circle_rounded, '0', 'Hoy'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String valor, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.13),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(height: 2),
            Text(
              valor,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(fontSize: 10, color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInicio() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Solicitudes nuevas',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A0E5E),
            ),
          ),
          const SizedBox(height: 14),
          _solicitudes.isEmpty
              ? _emptyCard(
                  '📋',
                  'Sin solicitudes',
                  'Las solicitudes de clientes aparecerán aquí',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _solicitudes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _solicitudCard(_solicitudes[i]),
                ),
          const SizedBox(height: 24),
          Text(
            'Accesos rápidos',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A0E5E),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _accesoCard('📅', 'Citas', () => setState(() => _tabIndex = 1)),
              const SizedBox(width: 12),
              _accesoCard(
                '🛍️',
                'Productos',
                () => setState(() => _tabIndex = 2),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _solicitudCard(Map<String, dynamic> s) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEDFE),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  (s['tipo'] ?? '')
                      .toString()
                      .replaceAll('_', ' ')
                      .toUpperCase(),
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF3C3489),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF533AB7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Nuevo',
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _infoFila(Icons.person_rounded, s['cliente_nombre'] ?? ''),
                const SizedBox(height: 6),
                _infoFila(Icons.pets_rounded, s['mascota_nombre'] ?? ''),
                const SizedBox(height: 6),
                _infoFila(
                  Icons.location_on_rounded,
                  s['origen_direccion'] ?? '',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final token = await AuthService.obtenerToken();
                          await http.patch(
                            Uri.parse(
                              '${ApiConfig.servicios}/${s['id']}/estado',
                            ),
                            headers: {
                              'Content-Type': 'application/json',
                              'Authorization': 'Bearer $token',
                            },
                            body: jsonEncode({'estado': 'asignado'}),
                          );
                          _cargarSolicitudes();
                        },
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              'Confirmar cita',
                              style: GoogleFonts.nunito(
                                fontSize: 13,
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
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F4FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Center(
                            child: Text(
                              'Rechazar',
                              style: GoogleFonts.nunito(
                                fontSize: 13,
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

  Widget _buildPerfil() {
    final nombre = _perfil?['nombre'] ?? '';
    final email = _perfil?['email'] ?? '';
    final tel = _perfil?['telefono'] ?? '';
    final dir = _perfil?['direccion'] ?? '';
    final ciudad = _perfil?['ciudad'] ?? '';
    final plan = _perfil?['plan'] ?? 'basico';
    final calif = _perfil?['calificacion']?.toString() ?? '0.0';

    final planColor = plan == 'premium'
        ? const Color(0xFFBA7517)
        : plan == 'pro'
        ? const Color(0xFF533AB7)
        : Colors.grey;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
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
                      nombre.isNotEmpty ? nombre[0].toUpperCase() : 'V',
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
                    color: planColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: planColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    plan == 'premium'
                        ? '👑 Plan Premium'
                        : plan == 'pro'
                        ? '⭐ Plan Pro'
                        : '📦 Plan Básico',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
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
                _statBox('0', '📅', 'Citas hoy'),
                const SizedBox(width: 10),
                _statBox('0', '🛍️', 'Productos'),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _infoCard(Icons.phone_rounded, 'Teléfono', tel),
                const SizedBox(height: 10),
                _infoCard(Icons.location_on_rounded, 'Dirección', dir),
                const SizedBox(height: 10),
                _infoCard(Icons.location_city_rounded, 'Ciudad', ciudad),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    await AuthService.cerrarSesion();
                    if (mounted) {
                      Navigator.pushReplacementNamed(context, '/login');
                    }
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

  Widget _accesoCard(String emoji, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
            ],
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A0E5E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyCard(String emoji, String titulo, String subtitulo) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF533AB7).withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 10),
          Text(
            titulo,
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A0E5E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitulo,
            style: GoogleFonts.nunito(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _infoFila(IconData icon, String texto) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF533AB7), size: 16),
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
                color: const Color(0xFF533AB7),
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
              color: const Color(0xFFEEEDFE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF533AB7), size: 20),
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
                valor.isEmpty ? 'No especificado' : valor,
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

  Widget _bottomNav() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Inicio'},
      {'icon': Icons.calendar_month_rounded, 'label': 'Citas'},
      {'icon': Icons.inventory_2_rounded, 'label': 'Productos'},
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
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: activo
                        ? const Color(0xFF533AB7).withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i]['icon'] as IconData,
                        color: activo ? const Color(0xFF533AB7) : Colors.grey,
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
                          color: activo ? const Color(0xFF533AB7) : Colors.grey,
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
