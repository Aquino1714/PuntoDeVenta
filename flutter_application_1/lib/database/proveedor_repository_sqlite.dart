
import '../models/proveedor.dart';
import 'database_helper.dart';
import 'proveedor_repository.dart';

class ProveedorRepositorySqlite implements ProveedorRepository {
  @override
  Future<List<Proveedor>> listar(int negocioId) async {
    final db = await abrirBaseDeDatos();
    final filas = await db.query(
      'proveedores',
      where: 'prov_negocio_id = ?',
      whereArgs: [negocioId],
      orderBy: 'prov_nombre COLLATE NOCASE',
    );
    return filas.map(Proveedor.fromMap).toList();
  }

  @override
  Future<Proveedor> guardar(Proveedor p) async {
    final db = await abrirBaseDeDatos();
    if (p.id == null) {
      final id = await db.insert('proveedores', p.toMap());
      // Reutilizamos toMap/fromMap para devolver el mismo proveedor con su id
      return Proveedor.fromMap({...p.toMap(), 'prov_id': id});
    }
    await db.update(
      'proveedores',
      p.toMap(),
      where: 'prov_id = ?',
      whereArgs: [p.id],
    );
    return p;
  }

  @override
  Future<void> eliminar(int id) async {
    final db = await abrirBaseDeDatos();
    await db.transaction((txn) async {
      // Primero soltamos sus ligas con productos; si no, la llave foránea lo impide
      await txn.delete('producto_proveedor',
          where: 'prov_prod_proveedor_id = ?', whereArgs: [id]);
      await txn.delete('proveedores', where: 'prov_id = ?', whereArgs: [id]);
    });
  }
}