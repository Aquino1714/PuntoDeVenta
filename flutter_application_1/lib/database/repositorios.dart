import 'package:flutter/foundation.dart' show kIsWeb;

import 'categoria_repository.dart';
import 'categoria_repository_sqlite.dart';
import 'movimiento_repository.dart';
import 'movimiento_repository_sqlite.dart';
import 'producto_repository.dart';
import 'producto_repository_sqlite.dart';
import 'proveedor_repository.dart';
import 'proveedor_repository_sqlite.dart';
import 'sesion_usuario.dart';
import 'producto_proveedor_repository.dart';
import 'producto_proveedor_repository_sqlite.dart';

/// Negocio de la sesión actual. El 1 solo sirve para probar sin login.
int get negocioActual => SesionUsuario.negocioId ?? 1;



final CategoriaRepository categoriaRepo =
    kIsWeb ? CategoriaRepositoryMemoria() : CategoriaRepositorySqlite();
final ProveedorRepository proveedorRepo =
    kIsWeb ? ProveedorRepositoryMemoria() : ProveedorRepositorySqlite();
final ProductoRepository productoRepo =
    kIsWeb ? ProductoRepositoryMemoria() : ProductoRepositorySqlite();
final MovimientoRepository movimientoRepo =
    kIsWeb ? MovimientoRepositoryMemoria() : MovimientoRepositorySqlite();

final ProductoProveedorRepository productoProveedorRepo = kIsWeb
    ? ProductoProveedorRepositoryMemoria()
    : ProductoProveedorRepositorySqlite();