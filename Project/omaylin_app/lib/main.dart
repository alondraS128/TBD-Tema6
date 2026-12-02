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
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.pink,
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
    if (t.contains('labial')) return '💄';
    if (t.contains('esmalte')) return '💅';
    if (t.contains('perfume')) return '🌸';
    if (t.contains('crema')) return '🧴';
    if (t.contains('rubor')) return '🌷';
    return '✨';
  }

  // Tarjeta de cada producto
  Widget tarjeta(Map<String, dynamic> p) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 90,
            color: Colors.pink.shade100,
            child: Stack(children: [
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('#${p['id']}',
                      style: const TextStyle(
                          color: Colors.pink,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
              ),
              Center(
                child: Text(emojiDe(p['nombre']),
                    style: const TextStyle(fontSize: 44)),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p['nombre'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('\$${(p['precio'] as num).toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Colors.pink,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  Text('${p['existencia']} piezas',
                      style: TextStyle(color: Colors.grey.shade700)),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Editar',
                        icon: const Icon(Icons.edit, size: 20),
                        onPressed: () => formulario(producto: p),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Eliminar',
                        icon: const Icon(Icons.delete_outline, size: 22),
                        onPressed: () => eliminar(p),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OMAYLIN ·Inventario' ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: listar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : productos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 80, color: Colors.pink.shade200),
                      const SizedBox(height: 12),
                      const Text('No hay productos registrados',
                          style: TextStyle(fontSize: 16)),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: productos.length,
                  itemBuilder: (context, i) => tarjeta(productos[i]),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => formulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo producto'),
      ),
    );
  }
}