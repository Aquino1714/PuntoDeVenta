import '../models/movimiento_inventario.dart';

abstract class MovimientoRepository {
  Future<MovimientoInventario> registrar(MovimientoInventario movimiento);
  Future<List<MovimientoInventario>> historial(int productoId); // el más reciente primero
}

class MovimientoRepositoryMemoria implements MovimientoRepository {
  final List<MovimientoInventario> _datos = [];
  int _siguienteId = 1;

  @override
  Future<MovimientoInventario> registrar(MovimientoInventario m) async {
    final nuevo = m.conId(_siguienteId++);
    _datos.add(nuevo);
    return nuevo;
  }

  @override
  Future<List<MovimientoInventario>> historial(int productoId) async =>
      _datos.where((m) => m.productoId == productoId).toList().reversed.toList();
}