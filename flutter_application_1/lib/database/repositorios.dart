import 'categoria_repository.dart';
import 'movimiento_repository.dart';
import 'producto_repository.dart';
import 'proveedor_repository.dart';


final CategoriaRepository categoriaRepo = CategoriaRepositoryMemoria();
final ProveedorRepository proveedorRepo = ProveedorRepositoryMemoria();
final ProductoRepository productoRepo = ProductoRepositoryMemoria();
final MovimientoRepository movimientoRepo = MovimientoRepositoryMemoria();