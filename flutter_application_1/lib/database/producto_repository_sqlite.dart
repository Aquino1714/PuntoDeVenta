
import '../models/producto_bd.dart';
import 'database_helper.dart';
import 'producto_repository.dart';

class ProductoRepositorySqlite implements ProductoRepository {
  @override
  Future<List<ProductoBd>> listar(int negocioId) async {
    final db = await abrirBaseDeDatos();
    final filas = await db.query(
      'productos',
      where: 'prod_negocio_id = ?',
      whereArgs: [negocioId],
      orderBy: 'prod_nombre COLLATE NOCASE',
    );
    return filas.map(ProductoBd.fromMap).toList();
  }

  @override
  Future<ProductoBd> guardar(ProductoBd p) async {
    final db = await abrirBaseDeDatos();
    if (p.id == null) {
      final id = await db.insert('productos', p.toMap());
      return p.conId(id);
    }
    await db.update(
      'productos',
      p.toMap(),
      where: 'prod_id = ?',
      whereArgs: [p.id],
    );
    return p;
  }

  @override
  Future<void> eliminar(int id) async {
    final db = await abrirBaseDeDatos();
    await db.transaction((txn) async {
      await txn.delete('inventario_movimientos',
          where: 'inv_mov_producto_id = ?', whereArgs: [id]);
      await txn.delete('variantes',
          where: 'var_producto_id = ?', whereArgs: [id]);
      await txn.delete('producto_proveedor',
          where: 'prov_prod_producto_id = ?', whereArgs: [id]);
      await txn.delete('productos', where: 'prod_id = ?', whereArgs: [id]);
    });
  }
}