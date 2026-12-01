import '../models/producto_bd.dart';

abstract class ProductoRepository {
  Future<List<ProductoBd>> listar(int negocioId);
  Future<ProductoBd> guardar(ProductoBd producto); // inserta si no tiene id, actualiza si tiene
  Future<void> eliminar(int id);
}

class ProductoRepositoryMemoria implements ProductoRepository {
  final List<ProductoBd> _datos = [];
  int _siguienteId = 1; // simula el AUTOINCREMENT de SQLite

  @override
  Future<List<ProductoBd>> listar(int negocioId) async =>
      _datos.where((p) => p.negocioId == negocioId).toList();

  @override
  Future<ProductoBd> guardar(ProductoBd p) async {
    if (p.id == null) {
      final nuevo = p.conId(_siguienteId++);
      _datos.add(nuevo);
      return nuevo;
    }
    final i = _datos.indexWhere((x) => x.id == p.id);
    if (i == -1) throw StateError('El producto ${p.id} no existe');
    _datos[i] = p;
    return p;
  }

  @override
  Future<void> eliminar(int id) async =>
      _datos.removeWhere((p) => p.id == id);
}