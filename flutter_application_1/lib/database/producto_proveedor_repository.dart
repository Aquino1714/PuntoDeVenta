abstract class ProductoProveedorRepository {
  /// Deja a [proveedorId] como proveedor principal del producto (null = sin proveedor).
  Future<void> asignar(int productoId, int? proveedorId);

  /// Mapa {productoId: proveedorId} con los proveedores principales.
  Future<Map<int, int>> proveedoresPrincipales();

  /// Ids de los productos ligados a un proveedor.
  Future<List<int>> productoIdsDe(int proveedorId);
}

class ProductoProveedorRepositoryMemoria
    implements ProductoProveedorRepository {
  final Map<int, int> _ligas = {}; // productoId -> proveedorId

  @override
  Future<void> asignar(int productoId, int? proveedorId) async {
    if (proveedorId == null) {
      _ligas.remove(productoId);
    } else {
      _ligas[productoId] = proveedorId;
    }
  }

  @override
  Future<Map<int, int>> proveedoresPrincipales() async => Map.of(_ligas);

  @override
  Future<List<int>> productoIdsDe(int proveedorId) async => _ligas.entries
      .where((e) => e.value == proveedorId)
      .map((e) => e.key)
      .toList();
}