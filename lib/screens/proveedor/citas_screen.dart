import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';

class CitasScreen extends StatefulWidget {
  final String proveedorId;
  const CitasScreen({super.key, required this.proveedorId});

  @override
  State<CitasScreen> createState() => _CitasScreenState();
}

class _CitasScreenState extends State<CitasScreen> {
  List<dynamic> _citas = [];
  bool _cargando = true;
  String _filtro = 'todos';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.servicios}/activos'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        final todos = jsonDecode(res.body)['servicios'] as List;
        setState(() {
          _citas = todos
              .where((s) => s['proveedor_id'] == widget.proveedorId)
              .toList();
          _cargando = false;
        });
      }
    } catch (_) {
      setState(() => _cargando = false);
    }
  }

  List<dynamic> get _filtradas {
    if (_filtro == 'todos') return _citas;
    return _citas.where((c) => c['estado'] == _filtro).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _header(),
        _filtros(),
        Expanded(
          child: _cargando
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF533AB7)),
                )
              : _filtradas.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('📅', style: TextStyle(fontSize: 60)),
                      const SizedBox(height: 16),
                      Text(
                        'Sin citas',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A0E5E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Las citas de clientes aparecerán aquí',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _cargar,
                  color: const Color(0xFF533AB7),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: _filtradas.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _citaCard(_filtradas[i]),
                  ),
                ),
        ),
      ],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Agenda de citas',
            style: GoogleFonts.nunito(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            '${_citas.length} citas en total',
            style: GoogleFonts.nunito(fontSize: 13, color: Colors.white60),
          ),
        ],
      ),
    );
  }

  Widget _filtros() {
    final opciones = [
      {'valor': 'todos', 'label': 'Todas'},
      {'valor': 'pendiente', 'label': 'Pendientes'},
      {'valor': 'asignado', 'label': 'Confirmadas'},
      {'valor': 'completado', 'label': 'Completadas'},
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

  Widget _citaCard(Map<String, dynamic> c) {
    final estado = c['estado'] ?? '';
    final completado = estado == 'completado';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEEDFE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.pets_rounded,
                  color: Color(0xFF533AB7),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c['cliente_nombre'] ?? '',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A0E5E),
                      ),
                    ),
                    Text(
                      c['mascota_nombre'] ?? '',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      (c['tipo'] ?? '')
                          .toString()
                          .replaceAll('_', ' ')
                          .toUpperCase(),
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        color: const Color(0xFF533AB7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: completado
                      ? const Color(0xFFEAF3DE)
                      : const Color(0xFFEEEDFE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  estado,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: completado
                        ? const Color(0xFF27500A)
                        : const Color(0xFF3C3489),
                  ),
                ),
              ),
            ],
          ),
          if (!completado && estado == 'asignado') ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () async {
                final token = await AuthService.obtenerToken();
                await http.patch(
                  Uri.parse('${ApiConfig.servicios}/${c['id']}/estado'),
                  headers: {
                    'Content-Type': 'application/json',
                    'Authorization': 'Bearer $token',
                  },
                  body: jsonEncode({'estado': 'completado'}),
                );
                _cargar();
              },
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'Marcar como completado',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
