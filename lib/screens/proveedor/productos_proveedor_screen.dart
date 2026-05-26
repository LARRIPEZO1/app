import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../config/api.dart';
import '../../services/auth_service.dart';

class ProductosProveedorScreen extends StatefulWidget {
  final String proveedorId;
  const ProductosProveedorScreen({super.key, required this.proveedorId});

  @override
  State<ProductosProveedorScreen> createState() =>
      _ProductosProveedorScreenState();
}

class _ProductosProveedorScreenState extends State<ProductosProveedorScreen> {
  List<dynamic> _productos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final token = await AuthService.obtenerToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.productos}/proveedor/${widget.proveedorId}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _productos = jsonDecode(res.body)['productos'];
          _cargando = false;
        });
      }
    } catch (_) {
      setState(() => _cargando = false);
    }
  }

  void _mostrarFormulario({Map<String, dynamic>? producto}) {
    final nombreCtrl = TextEditingController(text: producto?['nombre'] ?? '');
    final descCtrl = TextEditingController(
      text: producto?['descripcion'] ?? '',
    );
    final precioCtrl = TextEditingController(
      text: producto?['precio']?.toString() ?? '',
    );
    final stockCtrl = TextEditingController(
      text: producto?['stock']?.toString() ?? '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
                producto == null ? 'Nuevo producto' : 'Editar producto',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A0E5E),
                ),
              ),
              const SizedBox(height: 16),
              _campo(
                nombreCtrl,
                'Nombre del producto',
                Icons.inventory_2_rounded,
              ),
              const SizedBox(height: 12),
              _campo(descCtrl, 'Descripción', Icons.description_rounded),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _campo(
                      precioCtrl,
                      'Precio (S/.)',
                      Icons.attach_money_rounded,
                      TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _campo(
                      stockCtrl,
                      'Stock',
                      Icons.numbers_rounded,
                      TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () async {
                  final token = await AuthService.obtenerToken();
                  if (producto == null) {
                    await http.post(
                      Uri.parse(ApiConfig.productos),
                      headers: {
                        'Content-Type': 'application/json',
                        'Authorization': 'Bearer $token',
                      },
                      body: jsonEncode({
                        'proveedor_id': widget.proveedorId,
                        'nombre': nombreCtrl.text,
                        'descripcion': descCtrl.text,
                        'precio': double.tryParse(precioCtrl.text) ?? 0,
                        'stock': int.tryParse(stockCtrl.text) ?? 0,
                      }),
                    );
                  } else {
                    await http.put(
                      Uri.parse('${ApiConfig.productos}/${producto['id']}'),
                      headers: {
                        'Content-Type': 'application/json',
                        'Authorization': 'Bearer $token',
                      },
                      body: jsonEncode({
                        'nombre': nombreCtrl.text,
                        'descripcion': descCtrl.text,
                        'precio': double.tryParse(precioCtrl.text) ?? 0,
                        'stock': int.tryParse(stockCtrl.text) ?? 0,
                        'activo': true,
                      }),
                    );
                  }
                  if (mounted) Navigator.pop(context);
                  _cargar();
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      producto == null ? 'Guardar producto' : 'Actualizar',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _header(),
        Expanded(
          child: _cargando
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF533AB7)),
                )
              : _productos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🛍️', style: TextStyle(fontSize: 60)),
                      const SizedBox(height: 16),
                      Text(
                        'Sin productos',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A0E5E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Agrega productos para que los clientes los vean',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () => _mostrarFormulario(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2D1B8E), Color(0xFF533AB7)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Agregar producto',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _cargar,
                  color: const Color(0xFF533AB7),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _productos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                    itemBuilder: (_, i) => _productoCard(_productos[i]),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mis productos',
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_productos.length} publicados',
                style: GoogleFonts.nunito(fontSize: 13, color: Colors.white60),
              ),
            ],
          ),
          GestureDetector(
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
    );
  }

  Widget _productoCard(Map<String, dynamic> p) {
    return GestureDetector(
      onTap: () => _mostrarFormulario(producto: p),
      child: Container(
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
            Container(
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDFE),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
              ),
              child: const Center(
                child: Text('🛍️', style: TextStyle(fontSize: 36)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['nombre'] ?? '',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A0E5E),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stock: ${p['stock'] ?? 0}',
                    style: GoogleFonts.nunito(fontSize: 10, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'S/. ${p['precio']}',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF533AB7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
