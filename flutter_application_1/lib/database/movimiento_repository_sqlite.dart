import '../models/movimiento_inventario.dart';
import 'database_helper.dart';
import 'movimiento_repository.dart';

class MovimientoRepositorySqlite implements MovimientoRepository {
  @override
  Future<MovimientoInventario> registrar(MovimientoInventario m) async {
    final db = await abrirBaseDeDatos();
    final id = await db.insert('inventario_movimientos', m.toMap());
    return m.conId(id);
  }

  @override
  Future<List<MovimientoInventario>> historial(int productoId) async {
    final db = await abrirBaseDeDatos();
    final filas = await db.query(
      'inventario_movimientos',
      where: 'inv_mov_producto_id = ?',
      whereArgs: [productoId],
      orderBy: 'inv_mov_fecha DESC, inv_mov_id DESC',
    );
    return filas.map(MovimientoInventario.fromMap).toList();
  }
}