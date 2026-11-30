import 'database_helper.dart';
import 'producto_proveedor_repository.dart';

class ProductoProveedorRepositorySqlite
    implements ProductoProveedorRepository {
  @override
  Future<void> asignar(int productoId, int? proveedorId) async {
    final db = await abrirBaseDeDatos();
    await db.transaction((txn) async {
      // Quitamos la liga anterior y ponemos la nueva (si hay)
      await txn.delete('producto_proveedor',
          where: 'prov_prod_producto_id = ?', whereArgs: [productoId]);
      if (proveedorId != null) {
        await txn.insert('producto_proveedor', {
          'prov_prod_producto_id': productoId,
          'prov_prod_proveedor_id': proveedorId,
          'prov_prod_es_principal': 1,
        });
      }
    });
  }

  @override
  Future<Map<int, int>> proveedoresPrincipales() async {
    final db = await abrirBaseDeDatos();
    final filas =
        await db.query('producto_proveedor', where: 'prov_prod_es_principal = 1');
    return {
      for (final f in filas)
        f['prov_prod_producto_id'] as int: f['prov_prod_proveedor_id'] as int,
    };
  }

  @override
  Future<List<int>> productoIdsDe(int proveedorId) async {
    final db = await abrirBaseDeDatos();
    final filas = await db.query('producto_proveedor',
        where: 'prov_prod_proveedor_id = ?', whereArgs: [proveedorId]);
    return filas.map((f) => f['prov_prod_producto_id'] as int).toList();
  }
}