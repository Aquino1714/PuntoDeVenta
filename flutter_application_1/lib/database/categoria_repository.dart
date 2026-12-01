import '../models/categoria.dart';

abstract class CategoriaRepository {
  Future<List<Categoria>> listar(int negocioId);
  Future<Categoria> guardar(Categoria categoria); // inserta si no tiene id, actualiza si tiene
  Future<void> eliminar(int id);
}

class CategoriaRepositoryMemoria implements CategoriaRepository {
  final List<Categoria> _datos = [];
  int _siguienteId = 1; // simula el AUTOINCREMENT de SQLite

  @override
  Future<List<Categoria>> listar(int negocioId) async =>
      _datos.where((c) => c.negocioId == negocioId).toList();

  @override
  Future<Categoria> guardar(Categoria c) async {
    if (c.id == null) {
      final nueva = Categoria(
        id: _siguienteId++,
        negocioId: c.negocioId,
        nombre: c.nombre,
        descripcion: c.descripcion,
      );
      _datos.add(nueva);
      return nueva;
    }
    final i = _datos.indexWhere((x) => x.id == c.id);
    if (i == -1) throw StateError('La categoría ${c.id} no existe');
    _datos[i] = c;
    return c;
  }

  @override
  Future<void> eliminar(int id) async =>
      _datos.removeWhere((c) => c.id == id);
}