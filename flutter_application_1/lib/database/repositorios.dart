import 'categoria_repository.dart';
import 'proveedor_repository.dart';

// Único lugar donde se decide qué implementación se usa.
// Más adelante cambiamos solo estas líneas por la versión SQLite.
final CategoriaRepository categoriaRepo = CategoriaRepositoryMemoria();
final ProveedorRepository proveedorRepo = ProveedorRepositoryMemoria();