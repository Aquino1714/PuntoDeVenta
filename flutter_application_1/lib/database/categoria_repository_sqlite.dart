
import '../models/categoria.dart';
import 'categoria_repository.dart';
import 'database_helper.dart';

class CategoriaRepositorySqlite implements CategoriaRepository {
  @override
  Future<List<Categoria>> listar(int negocioId) async {
    final db = await abrirBaseDeDatos();
    final filas = await db.query(
      'categorias',
      where: 'cat_negocio_id = ?',
      whereArgs: [negocioId],
      orderBy: 'cat_nombre COLLATE NOCASE',
    );
    return filas.map(Categoria.fromMap).toList();
  }

  @override
  Future<Categoria> guardar(Categoria c) async {
    final db = await abrirBaseDeDatos();
    if (c.id == null) {
      final id = await db.insert('categorias', c.toMap());
      return Categoria(
        id: id,
        negocioId: c.negocioId,
        nombre: c.nombre,
        descripcion: c.descripcion,
      );
    }
    await db.update(
      'categorias',
      c.toMap(),
      where: 'cat_id = ?',
      whereArgs: [c.id],
    );
    return c;
  }

  @override
  Future<void> eliminar(int id) async {
    final db = await abrirBaseDeDatos();
    await db.transaction((txn) async {
      // Los productos de esa categoría se quedan sin categoría, no se borran
      await txn.update('productos', {'prod_categoria_id': null},
          where: 'prod_categoria_id = ?', whereArgs: [id]);
      await txn.delete('categorias', where: 'cat_id = ?', whereArgs: [id]);
    });
  }
}