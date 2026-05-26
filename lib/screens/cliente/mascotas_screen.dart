import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/mascotas_service.dart';
import '../../services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';

class MascotasScreen extends StatefulWidget {
  const MascotasScreen({super.key});

  @override
  State<MascotasScreen> createState() => _MascotasScreenState();
}

class _MascotasScreenState extends State<MascotasScreen> {
  List<dynamic> _mascotas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final mascotas = await MascotasService.obtenerMascotas();
    setState(() {
      _mascotas = mascotas;
      _cargando = false;
    });
  }

  void _mostrarFormulario({Map<String, dynamic>? mascota}) {
    final nombreCtrl = TextEditingController(text: mascota?['nombre'] ?? '');
    final razaCtrl = TextEditingController(text: mascota?['raza'] ?? '');
    final edadCtrl = TextEditingController(
      text: mascota?['edad']?.toString() ?? '',
    );
    final pesoCtrl = TextEditingController(
      text: mascota?['peso']?.toString() ?? '',
    );
    final notasCtrl = TextEditingController(text: mascota?['notas'] ?? '');
    String especie = mascota?['especie'] ?? 'perro';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  mascota == null ? 'Nueva mascota' : 'Editar mascota',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1A0E5E),
                  ),
                ),
                const SizedBox(height: 20),

                // Selector especie
                Text(
                  'Tipo',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A0E5E),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children:
                      [
                        {'valor': 'perro', 'emoji': '🐶', 'label': 'Perro'},
                        {'valor': 'gato', 'emoji': '🐱', 'label': 'Gato'},
                        {'valor': 'ave', 'emoji': '🐦', 'label': 'Ave'},
                        {'valor': 'otro', 'emoji': '🐾', 'label': 'Otro'},
                      ].map((e) {
                        final sel = especie == e['valor'];
                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setModal(() => especie = e['valor'] as String),
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: sel
                                    ? const Color(0xFF533AB7)
                                    : const Color(0xFFF5F4FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: sel
                                      ? const Color(0xFF533AB7)
                                      : Colors.transparent,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    e['emoji'] as String,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    e['label'] as String,
                                    style: GoogleFonts.nunito(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: sel ? Colors.white : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 16),

                _campo(nombreCtrl, 'Nombre', Icons.pets_rounded),
                const SizedBox(height: 12),
                _campo(razaCtrl, 'Raza', Icons.category_outlined),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _campo(
                        edadCtrl,
                        'Edad (años)',
                        Icons.cake_outlined,
                        TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _campo(
                        pesoCtrl,
                        'Peso (kg)',
                        Icons.monitor_weight_outlined,
                        TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _campo(
                  notasCtrl,
                  'Notas para el paseador',
                  Icons.notes_rounded,
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      final token = await AuthService.obtenerToken();
                      if (mascota == null) {
                        await http.post(
                          Uri.parse(ApiConfig.mascotas),
                          headers: {
                            'Content-Type': 'application/json',
                            'Authorization': 'Bearer $token',
                          },
                          body: jsonEncode({
                            'nombre': nombreCtrl.text,
                            'especie': especie,
                            'raza': razaCtrl.text,
                            'edad': int.tryParse(edadCtrl.text) ?? 0,
                            'peso': double.tryParse(pesoCtrl.text) ?? 0,
                            'notas': notasCtrl.text,
                          }),
                        );
                      }
                      if (mounted) Navigator.pop(context);
                      _cargar();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF533AB7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      mascota == null ? 'Guardar mascota' : 'Actualizar',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campo(
    TextEditingController ctrl,
    String hint,
    IconData icon, [
    TextInputType tipo = TextInputType.text,
  ]) {
    return TextField(
      controller: ctrl,
      keyboardType: tipo,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FF),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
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
                          'Mis mascotas',
                          style: GoogleFonts.nunito(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${_mascotas.length} registradas',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    // botón agregar
                    onTap: () => _mostrarFormulario(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Lista
            Expanded(
              child: _cargando
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF533AB7),
                      ),
                    )
                  : _mascotas.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('🐾', style: TextStyle(fontSize: 60)),
                          const SizedBox(height: 16),
                          Text(
                            'Sin mascotas aún',
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1A0E5E),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Toca + para agregar tu primera mascota',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _mascotas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final m = _mascotas[i];
                        return GestureDetector(
                          onTap: () => _mostrarFormulario(mascota: m),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEEEDFE),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Center(
                                    child: Text(
                                      m['especie'] == 'perro'
                                          ? '🐶'
                                          : m['especie'] == 'gato'
                                          ? '🐱'
                                          : '🐾',
                                      style: const TextStyle(fontSize: 28),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m['nombre'] ?? '',
                                        style: GoogleFonts.nunito(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1A0E5E),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${m['raza'] ?? ''} · ${m['edad'] ?? ''} años · ${m['peso'] ?? ''} kg',
                                        style: GoogleFonts.nunito(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
