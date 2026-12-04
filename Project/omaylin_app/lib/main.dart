import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://sunidtkmlegfkbqtykzi.supabase.co',
    publishableKey: 'sb_publishable_xuFS0WGEtw5DM3vyVobVGg_mfBNmk51',

  );
  runApp(const OmaylinApp());
}

final supabase = Supabase.instance.client;
const tabla = 'catalogo_producto';

class OmaylinApp extends StatelessWidget {
  const OmaylinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OMAYLIN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.pink.shade50,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.pink.shade400,
          foregroundColor: Colors.white,
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 2,
          margin: EdgeInsets.zero,
        ),
      ),
      home: const ProductosPage(),
    );
  }
}

class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  List<Map<String, dynamic>> productos = [];
  bool cargando = true;
  String busqueda = '';

  @override
  void initState() {
    super.initState();
    listar();
  }

  // AVISOS de colores: ok (verde), edit (azul), del (rojo), error (gris)
  void mensaje(String texto, {String tipo = 'ok'}) {
    if (!mounted) return;
    final colores = {
      'ok': Colors.green.shade600,
      'edit': Colors.blue.shade600,
      'del': Colors.red.shade600,
      'error': Colors.grey.shade800,
    };
    final iconos = {
      'ok': Icons.check_circle,
      'edit': Icons.edit,
      'del': Icons.delete,
      'error': Icons.error,
    };
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colores[tipo],
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Row(children: [
        Icon(iconos[tipo], color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Text(texto,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ]),
    ));
  }

  // LISTAR (Read)
  Future<void> listar() async {
    setState(() => cargando = true);
    try {
      final datos = await supabase.from(tabla).select().order('id');
      productos = List<Map<String, dynamic>>.from(datos);
    } catch (e) {
      mensaje('Error al listar: $e', tipo: 'error');
    }
    if (!mounted) return;
    setState(() => cargando = false);
  }

  // INSERTAR (Create) y EDITAR (Update) usan el mismo formulario
  Future<void> formulario({Map<String, dynamic>? producto}) async {
    final nombre = TextEditingController(text: producto?['nombre'] ?? '');
    final precio =
        TextEditingController(text: producto?['precio']?.toString() ?? '');
    final existencia =
        TextEditingController(text: producto?['existencia']?.toString() ?? '');

    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(producto == null ? 'Nuevo producto' : 'Editar producto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: precio,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Precio'),
            ),
            TextField(
              controller: existencia,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Existencia'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (guardar != true) return;

    final datos = {
      'nombre': nombre.text.trim(),
      'precio': double.tryParse(precio.text) ?? 0,
      'existencia': int.tryParse(existencia.text) ?? 0,
    };

    try {
      if (producto == null) {
        await supabase.from(tabla).insert(datos);
        mensaje('Producto agregado correctamente', tipo: 'ok');
      } else {
        await supabase.from(tabla).update(datos).eq('id', producto['id']);
        mensaje('Producto actualizado correctamente', tipo: 'edit');
      }
      await listar();
    } catch (e) {
      mensaje('No se pudo guardar: $e', tipo: 'error');
    }
  }

  // ELIMINAR (Delete)
  Future<void> eliminar(Map<String, dynamic> producto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Eliminar "${producto['nombre']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await supabase.from(tabla).delete().eq('id', producto['id']);
      mensaje('Producto eliminado correctamente', tipo: 'del');
      await listar();
    } catch (e) {
      mensaje('No se pudo eliminar: $e', tipo: 'error');
    }
  }

  // Emoji según el nombre del producto
  String emojiDe(String nombre) {
    final t = nombre.toLowerCase();
    if (t.contains('labial') || t.contains('brillo')) return '💄';
    if (t.contains('esmalte')) return '💅';
    if (t.contains('perfume')) return '🌸';
    if (t.contains('crema')) return '🧴';
    if (t.contains('rubor')) return '🌷';
    return '✨';
  }

  // Lista filtrada por el buscador
  List<Map<String, dynamic>> get filtrados => productos
      .where((p) => p['nombre']
          .toString()
          .toLowerCase()
          .contains(busqueda.toLowerCase()))
      .toList();

  // Encabezado de la tabla
  Widget encabezado() {
    final estilo = TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: Colors.pink.shade900);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.pink.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        SizedBox(width: 28, child: Text('ID', style: estilo)),
        Expanded(child: Text('Producto', style: estilo)),
        SizedBox(width: 70, child: Text('Precio', style: estilo)),
        SizedBox(
          width: 44,
          child: Text('Pzas', style: estilo, textAlign: TextAlign.center),
        ),
        SizedBox(
          width: 84,
          child: Text('Acciones', style: estilo, textAlign: TextAlign.center),
        ),
      ]),
    );
  }

  // Fila de cada producto (tabla pequeña)
  Widget fila(Map<String, dynamic> p) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.pink.shade100),
      ),
      child: Row(children: [
        SizedBox(
          width: 28,
          child: Text('${p['id']}',
              style: TextStyle(
                  color: Colors.pink.shade400,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
        ),
        Expanded(
          child: Text('${emojiDe(p['nombre'])} ${p['nombre']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFF4A2B35))),
        ),
        SizedBox(
          width: 70,
          child: Text('\$${(p['precio'] as num).toStringAsFixed(2)}',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.pink.shade700)),
        ),
        SizedBox(
          width: 44,
          child: Text('${p['existencia']}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF4A2B35))),
        ),
        SizedBox(
          width: 84,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => formulario(producto: p),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(Icons.edit, size: 21, color: Colors.blue.shade400),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => eliminar(p),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(Icons.delete, size: 21, color: Colors.red.shade300),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OMAYLIN · Inventario'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: listar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Inventario de productos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.pink.shade700,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: Text(
              'Precio por pieza y piezas en existencia',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => busqueda = v),
              decoration: InputDecoration(
                hintText: 'Buscar producto...',
                prefixIcon: Icon(Icons.search, color: Colors.pink.shade300),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.pink.shade100),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.pink.shade300),
                ),
              ),
            ),
          ),
          encabezado(),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : filtrados.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 80, color: Colors.pink.shade200),
                            const SizedBox(height: 12),
                            Text(productos.isEmpty
                                ? 'No hay productos registrados'
                                : 'Sin resultados'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: filtrados.length,
                        itemBuilder: (context, i) => fila(filtrados[i]),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.pink.shade300,
        foregroundColor: Colors.white,
        onPressed: () => formulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo producto'),
      ),
    );
  }
}