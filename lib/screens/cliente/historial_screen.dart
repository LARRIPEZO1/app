import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/servicios_service.dart';
import 'tracking_screen.dart';
import 'calificar_screen.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  List<dynamic> _servicios = [];
  bool _cargando = true;
  String _filtro = 'todos';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final servicios = await ServiciosService.obtenerMisServicios();
    setState(() {
      _servicios = servicios;
      _cargando = false;
    });
  }

  List<dynamic> get _filtrados {
    if (_filtro == 'todos') return _servicios;
    return _servicios.where((s) => s['estado'] == _filtro).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FF),
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            _filtros(),
            Expanded(
              child: _cargando
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF533AB7),
                      ),
                    )
                  : _filtrados.isEmpty
                  ? _empty()
                  : RefreshIndicator(
                      onRefresh: _cargar,
                      color: const Color(0xFF533AB7),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: _filtrados.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _servicioCard(_filtrados[i]),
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mis servicios',
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${_servicios.length} servicios en total',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtros() {
    final opciones = [
      {'valor': 'todos', 'label': 'Todos'},
      {'valor': 'pendiente', 'label': 'Pendientes'},
      {'valor': 'en_curso', 'label': 'En curso'},
      {'valor': 'completado', 'label': 'Completados'},
      {'valor': 'cancelado', 'label': 'Cancelados'},
    ];

    return SizedBox(
      height: 50,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemCount: opciones.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sel = _filtro == opciones[i]['valor'];
          return GestureDetector(
            onTap: () => setState(() => _filtro = opciones[i]['valor']!),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? const Color(0xFF533AB7) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Text(
                opciones[i]['label']!,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : Colors.grey,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _servicioCard(Map<String, dynamic> s) {
    final estado = s['estado'] ?? '';
    final completado = estado == 'completado';
    final enCurso = [
      'pendiente',
      'asignado',
      'en_camino',
      'recogido',
      'en_curso',
    ].contains(estado);

    final colores = {
      'completado': [const Color(0xFFEAF3DE), const Color(0xFF27500A)],
      'cancelado': [const Color(0xFFFCEBEB), const Color(0xFFE24B4A)],
      'pendiente': [const Color(0xFFFAEEDA), const Color(0xFF633806)],
      'en_curso': [const Color(0xFFEEEDFE), const Color(0xFF3C3489)],
      'en_camino': [const Color(0xFFEEEDFE), const Color(0xFF3C3489)],
      'asignado': [const Color(0xFFEEEDFE), const Color(0xFF3C3489)],
    };
    final color =
        colores[estado] ?? [const Color(0xFFEEEDFE), const Color(0xFF3C3489)];

    final iconos = {
      'traslado': Icons.directions_car_rounded,
      'paseo': Icons.directions_walk_rounded,
      'bano_corte': Icons.cut_rounded,
    };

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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEDFE),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    iconos[s['tipo']] ?? Icons.pets_rounded,
                    color: const Color(0xFF533AB7),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (s['tipo'] ?? '')
                            .toString()
                            .replaceAll('_', ' ')
                            .toUpperCase(),
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1A0E5E),
                        ),
                      ),
                      Text(
                        s['mascota_nombre'] ?? '',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      if (s['transportista_nombre'] != null)
                        Text(
                          '👤 ${s['transportista_nombre']}',
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color[0],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        estado,
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: color[1],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'S/. ${s['precio'] ?? ''}',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1A0E5E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Botones acción
          if (completado || enCurso)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Row(
                children: [
                  if (enCurso)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TrackingScreen(servicioId: s['id']),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFF533AB7),
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Ver en mapa',
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF533AB7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (completado)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CalificarScreen(servicio: s),
                          ),
                        ).then((_) => _cargar()),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFBA7517),
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Calificar',
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFBA7517),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (completado)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SolicitarRepetirScreen(servicio: s),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.replay_rounded,
                                color: Color(0xFF1D9E75),
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Repetir',
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1D9E75),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🐾', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          Text(
            'Sin servicios aún',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A0E5E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Solicita tu primer traslado o paseo',
            style: GoogleFonts.nunito(fontSize: 13, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// Placeholder para repetir servicio
class SolicitarRepetirScreen extends StatelessWidget {
  final Map<String, dynamic> servicio;
  const SolicitarRepetirScreen({super.key, required this.servicio});

  @override
  Widget build(BuildContext context) => const SizedBox();
}
