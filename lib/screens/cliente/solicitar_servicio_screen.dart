import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';
import '../../services/mascotas_service.dart';
import 'tracking_screen.dart';

class SolicitarServicioScreen extends StatefulWidget {
  const SolicitarServicioScreen({super.key});

  @override
  State<SolicitarServicioScreen> createState() =>
      _SolicitarServicioScreenState();
}

class _SolicitarServicioScreenState extends State<SolicitarServicioScreen> {
  List<dynamic> _mascotas = [];
  String? _mascotaSeleccionada;
  String _tipoServicio = 'traslado';
  String _metodoPago = 'efectivo';
  bool _cargando = false;
  bool _cargandoDatos = true;

  final _origenCtrl = TextEditingController();
  final _destinoCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  final _precios = {'traslado': 18.00, 'paseo': 12.00, 'bano_corte': 25.00};
  final _duraciones = {'traslado': null, 'paseo': 30, 'bano_corte': 60};

  @override
  void initState() {
    super.initState();
    _cargarMascotas();
  }

  @override
  void dispose() {
    _origenCtrl.dispose();
    _destinoCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarMascotas() async {
    final mascotas = await MascotasService.obtenerMascotas();
    setState(() {
      _mascotas = mascotas;
      _mascotaSeleccionada = mascotas.isNotEmpty ? mascotas[0]['id'] : null;
      _cargandoDatos = false;
    });
  }

  Future<void> _solicitarServicio() async {
    if (_mascotaSeleccionada == null) {
      _snack('Primero agrega una mascota');
      return;
    }
    if (_origenCtrl.text.isEmpty) {
      _snack('Ingresa la dirección de origen');
      return;
    }
    if (_tipoServicio != 'paseo' && _destinoCtrl.text.isEmpty) {
      _snack('Ingresa la dirección de destino');
      return;
    }

    setState(() => _cargando = true);

    final token = await AuthService.obtenerToken();
    final response = await http.post(
      Uri.parse(ApiConfig.servicios),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'mascota_id': _mascotaSeleccionada,
        'tipo': _tipoServicio,
        'origen_direccion': _origenCtrl.text,
        'destino_direccion': _destinoCtrl.text,
        'precio': _precios[_tipoServicio],
        'duracion_min': _duraciones[_tipoServicio],
        'metodo_pago': _metodoPago,
        'notas': _notasCtrl.text,
      }),
    );

    setState(() => _cargando = false);

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TrackingScreen(servicioId: data['servicio']['id']),
          ),
        );
      }
    } else {
      _snack('Error al solicitar el servicio');
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.nunito()),
        backgroundColor: const Color(0xFF533AB7),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<LatLng?> _abrirMapaSelector() async {
    return await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => const _MapaSelectorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FF),
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: _cargandoDatos
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF533AB7),
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _seccionTipoServicio(),
                          const SizedBox(height: 20),
                          _seccionMascota(),
                          const SizedBox(height: 20),
                          _seccionDirecciones(),
                          const SizedBox(height: 20),
                          _seccionPago(),
                          const SizedBox(height: 20),
                          _seccionNotas(),
                          const SizedBox(height: 20),
                          _resumenPrecio(),
                          const SizedBox(height: 20),
                          _botonSolicitar(),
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

  Widget _header() {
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
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Solicitar servicio',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Elige el servicio para tu mascota',
                style: GoogleFonts.nunito(fontSize: 12, color: Colors.white60),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seccionTipoServicio() {
    final tipos = [
      {'valor': 'traslado', 'emoji': '🚗', 'label': 'Traslado'},
      {'valor': 'paseo', 'emoji': '🚶', 'label': 'Paseo'},
      {'valor': 'bano_corte', 'emoji': '✂️', 'label': 'Baño/Corte'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de servicio',
          style: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A0E5E),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: tipos.map((t) {
            final sel = _tipoServicio == t['valor'];
            return Expanded(
              child: GestureDetector(
                onTap: () =>
                    setState(() => _tipoServicio = t['valor'] as String),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF533AB7) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: sel
                            ? const Color(0xFF533AB7).withOpacity(0.3)
                            : Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        t['emoji'] as String,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t['label'] as String,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : const Color(0xFF1A0E5E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _seccionMascota() {
    return _card(
      titulo: 'Tu mascota',
      icono: Icons.pets_rounded,
      child: _mascotas.isEmpty
          ? Text(
              'No tienes mascotas registradas',
              style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
            )
          : DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _mascotaSeleccionada,
                isExpanded: true,
                borderRadius: BorderRadius.circular(14),
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1A0E5E),
                ),
                items: _mascotas.map<DropdownMenuItem<String>>((m) {
                  return DropdownMenuItem(
                    value: m['id'] as String,
                    child: Row(
                      children: [
                        Text(
                          m['especie'] == 'perro' ? '🐶' : '🐱',
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 10),
                        Text(m['nombre'] ?? ''),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _mascotaSeleccionada = v),
              ),
            ),
    );
  }

  Widget _seccionDirecciones() {
    return _card(
      titulo: 'Dirección',
      icono: Icons.location_on_rounded,
      child: Column(
        children: [
          _campoUbicacion(
            _origenCtrl,
            'Toca para elegir origen',
            Icons.my_location_rounded,
          ),
          if (_tipoServicio != 'paseo') ...[
            const SizedBox(height: 12),
            _campoUbicacion(
              _destinoCtrl,
              'Toca para elegir destino',
              Icons.location_on_rounded,
            ),
          ],
        ],
      ),
    );
  }

  Widget _seccionPago() {
    return _card(
      titulo: 'Método de pago',
      icono: Icons.payment_rounded,
      child: Row(
        children: [
          _opcionPago('efectivo', '💵', 'Efectivo'),
          const SizedBox(width: 10),
          _opcionPago('mercadopago', '📱', 'MercadoPago'),
        ],
      ),
    );
  }

  Widget _opcionPago(String valor, String emoji, String label) {
    final sel = _metodoPago == valor;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _metodoPago = valor),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFFEEEDFE) : const Color(0xFFF5F4FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: sel ? const Color(0xFF533AB7) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: sel ? const Color(0xFF533AB7) : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _seccionNotas() {
    return _card(
      titulo: 'Notas adicionales',
      icono: Icons.notes_rounded,
      child: TextField(
        controller: _notasCtrl,
        maxLines: 3,
        style: GoogleFonts.nunito(fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Ej: Mi perro es tranquilo, lleva su correa...',
          hintStyle: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
          filled: true,
          fillColor: const Color(0xFFF5F4FF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _resumenPrecio() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Precio estimado',
                style: GoogleFonts.nunito(fontSize: 13, color: Colors.white70),
              ),
              Text(
                'S/. ${_precios[_tipoServicio]?.toStringAsFixed(2)}',
                style: GoogleFonts.nunito(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _metodoPago == 'efectivo' ? '💵 Efectivo' : '📱 MercadoPago',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonSolicitar() {
    return GestureDetector(
      onTap: _cargando ? null : _solicitarServicio,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1D9E75), Color(0xFF0F6E56)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1D9E75).withOpacity(0.4),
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
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Confirmar y buscar',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _campoUbicacion(
    TextEditingController ctrl,
    String hint,
    IconData icon,
  ) {
    return GestureDetector(
      onTap: () async {
        final pos = await _abrirMapaSelector();
        if (pos != null) {
          ctrl.text =
              '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
        }
      },
      child: AbsorbPointer(child: _campo(ctrl, hint, icon)),
    );
  }

  Widget _card({
    required String titulo,
    required IconData icono,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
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
          Row(
            children: [
              Icon(icono, color: const Color(0xFF533AB7), size: 18),
              const SizedBox(width: 8),
              Text(
                titulo,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A0E5E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _campo(TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.nunito(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
        prefixIcon: Icon(icon, color: const Color(0xFF533AB7), size: 20),
        filled: true,
        fillColor: const Color(0xFFF5F4FF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF533AB7), width: 1.5),
        ),
      ),
    );
  }
}

class _MapaSelectorScreen extends StatefulWidget {
  const _MapaSelectorScreen();

  @override
  State<_MapaSelectorScreen> createState() => _MapaSelectorScreenState();
}

class _MapaSelectorScreenState extends State<_MapaSelectorScreen> {
  LatLng _posicion = const LatLng(-6.0456, -76.9744);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _posicion, zoom: 15),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomControlsEnabled: false,
            onTap: (pos) => setState(() => _posicion = pos),
            markers: {
              Marker(
                markerId: const MarkerId('seleccion'),
                position: _posicion,
              ),
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.touch_app_rounded,
                      color: Color(0xFF533AB7),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Toca el mapa para elegir la ubicación',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context, _posicion),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    'Confirmar ubicación',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
