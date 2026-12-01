import '../models/proveedor.dart';

abstract class ProveedorRepository {
  Future<List<Proveedor>> listar(int negocioId);
  Future<Proveedor> guardar(Proveedor proveedor);
  Future<void> eliminar(int id); // inserta si no tiene id, actualiza si tiene
}

class ProveedorRepositoryMemoria implements ProveedorRepository {
  final List<Proveedor> _datos = [];
  int _siguienteId = 1; // simula el AUTOINCREMENT de SQLite

  @override
  Future<List<Proveedor>> listar(int negocioId) async =>
      _datos.where((p) => p.negocioId == negocioId).toList();

  @override
  Future<void> eliminar(int id) async =>
      _datos.removeWhere((p) => p.id == id);
      

  @override
  Future<Proveedor> guardar(Proveedor p) async {
    if (p.id == null) {
      final nuevo = Proveedor(
        id: _siguienteId++,
        negocioId: p.negocioId,
        nombre: p.nombre,
        contacto: p.contacto,
        telefono: p.telefono,
        correo: p.correo,
        direccion: p.direccion,
        condicionesPago: p.condicionesPago,
        activo: p.activo,
      );
      _datos.add(nuevo);
      return nuevo;
    }
  
    
    final i = _datos.indexWhere((x) => x.id == p.id);
    if (i == -1) throw StateError('El proveedor ${p.id} no existe');
    _datos[i] = p;
    return p;
  }
}