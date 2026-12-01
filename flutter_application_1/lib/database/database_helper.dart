import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;


Future<Database> abrirBaseDeDatos() async {
  WidgetsFlutterBinding.ensureInitialized();

  String ruta;

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    ruta = p.join(Directory.current.path, 'punto_venta.db');
  } else {
    ruta = p.join(await getDatabasesPath(), 'punto_venta.db');
  }

  return openDatabase(
    ruta,
  version: 10,

    onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },

    onCreate: (db, version) async {
      // 1. Roles
      await db.execute('''
        CREATE TABLE roles (
          rol_id INTEGER PRIMARY KEY AUTOINCREMENT,
          rol_nombre TEXT NOT NULL UNIQUE,
          rol_descripcion TEXT
        )
      ''');

      await db.insert('roles', {
        'rol_id': 1,
        'rol_nombre': 'admin',
        'rol_descripcion': 'Administrador del sistema',
      });

      await db.insert('roles', {
        'rol_id': 2,
        'rol_nombre': 'empleado',
        'rol_descripcion': 'Empleado del negocio',
      });

      // 2. Usuarios
      // Se crea antes de negocios porque negocios referencia usuarios.
      await db.execute('''
        CREATE TABLE usuarios (
          usuario_id INTEGER PRIMARY KEY AUTOINCREMENT,
          usuario_correo TEXT NOT NULL,
          usuario_password TEXT NOT NULL,
          rol_id INTEGER NOT NULL,
          usuario_activo INTEGER NOT NULL DEFAULT 1,
          usuario_nombre TEXT,
          usuario_apellido TEXT,
          usuario_apellido_paterno TEXT,
          usuario_nombre_usuario TEXT,
          usuario_apellido_materno TEXT,
          negocio_id INTEGER,
          usuario_telefono TEXT,
          FOREIGN KEY (rol_id) REFERENCES roles(rol_id),
          FOREIGN KEY (negocio_id) REFERENCES negocios(negocio_id)
        )
      ''');

      await db.execute('''
        CREATE UNIQUE INDEX idx_usuarios_correo_normalizado
        ON usuarios(LOWER(TRIM(usuario_correo)))
      ''');

      // 3. Negocios
      await db.execute('''
        CREATE TABLE negocios (
          negocio_id INTEGER PRIMARY KEY AUTOINCREMENT,
          negocio_nombre_comercial TEXT NOT NULL,
          negocio_rfc TEXT,
          negocio_giro TEXT,
          negocio_telefono TEXT,
          negocio_correo TEXT,
          negocio_direccion TEXT,
          negocio_es_principal INTEGER NOT NULL DEFAULT 0,
          negocio_activo INTEGER NOT NULL DEFAULT 1,
          negocio_propietario_id INTEGER,
          negocio_logo TEXT,
          FOREIGN KEY (negocio_propietario_id)
            REFERENCES usuarios(usuario_id)
        )
      ''');

      // 4. Empleados
      await db.execute('''
        CREATE TABLE empleados (
          empleado_id INTEGER PRIMARY KEY AUTOINCREMENT,
          empleado_negocio_id INTEGER NOT NULL,
          empleado_usuario_id INTEGER,
          empleado_nombre TEXT NOT NULL,
          empleado_apellido_paterno TEXT,
          empleado_apellido_materno TEXT,
          empleado_telefono TEXT,
          empleado_direccion TEXT,
          empleado_puesto TEXT NOT NULL,
          empleado_turno TEXT,
          empleado_contacto_emergencia TEXT,
          empleado_sueldo_base REAL NOT NULL,
          empleado_periodicidad_pago TEXT NOT NULL
            CHECK (empleado_periodicidad_pago IN (
              'semanal', 'quincenal', 'mensual'
            )),
          empleado_activo INTEGER NOT NULL DEFAULT 1,
          FOREIGN KEY (empleado_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (empleado_usuario_id)
            REFERENCES usuarios(usuario_id)
        )
      ''');

      // 5. Categorías
      await db.execute('''
        CREATE TABLE categorias (
          cat_id INTEGER PRIMARY KEY AUTOINCREMENT,
          cat_negocio_id INTEGER NOT NULL,
          cat_nombre TEXT NOT NULL,
          cat_descripcion TEXT,
          FOREIGN KEY (cat_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');

      // 6. Proveedores
      await db.execute('''
        CREATE TABLE proveedores (
          prov_id INTEGER PRIMARY KEY AUTOINCREMENT,
          prov_negocio_id INTEGER NOT NULL,
          prov_nombre TEXT NOT NULL,
          prov_contacto TEXT,
          prov_telefono TEXT,
          prov_correo TEXT,
          prov_direccion TEXT,
          prov_condiciones_pago TEXT,
          prov_activo INTEGER NOT NULL DEFAULT 1,
          FOREIGN KEY (prov_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');

      // 7. Productos
      await db.execute('''
        CREATE TABLE productos (
          prod_id INTEGER PRIMARY KEY AUTOINCREMENT,
          prod_negocio_id INTEGER NOT NULL,
          prod_categoria_id INTEGER,
          prod_nombre TEXT NOT NULL,
          prod_descripcion TEXT,
          prod_imagen TEXT,
          prod_codigo_barras TEXT,
          prod_precio_venta REAL NOT NULL DEFAULT 0,
          prod_precio_costo REAL NOT NULL DEFAULT 0,
          prod_unidades INTEGER NOT NULL DEFAULT 0,
          prod_activo INTEGER NOT NULL DEFAULT 1,
          FOREIGN KEY (prod_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (prod_categoria_id)
            REFERENCES categorias(cat_id)
        )
      ''');

      // 8. Variantes
      await db.execute('''
        CREATE TABLE variantes (
          var_id INTEGER PRIMARY KEY AUTOINCREMENT,
          var_producto_id INTEGER NOT NULL,
          var_color TEXT,
          var_talla TEXT,
          var_marca TEXT,
          var_sabor TEXT,
          var_material TEXT,
          var_precio_venta REAL,
          var_precio_costo REAL,
          var_unidades INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (var_producto_id)
            REFERENCES productos(prod_id)
        )
      ''');

      // 9. Relación producto-proveedor
      await db.execute('''
        CREATE TABLE producto_proveedor (
          prov_prod_id INTEGER PRIMARY KEY AUTOINCREMENT,
          prov_prod_producto_id INTEGER NOT NULL,
          prov_prod_proveedor_id INTEGER NOT NULL,
          prov_prod_costo_pactado REAL,
          prov_prod_tiempo_entrega TEXT,
          prov_prod_es_principal INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (prov_prod_producto_id)
            REFERENCES productos(prod_id),
          FOREIGN KEY (prov_prod_proveedor_id)
            REFERENCES proveedores(prov_id)
        )
      ''');

      // 10. Clientes
      await db.execute('''
        CREATE TABLE clientes (
          cliente_id INTEGER PRIMARY KEY AUTOINCREMENT,
          cliente_negocio_id INTEGER NOT NULL,
          cliente_nombre TEXT NOT NULL,
          cliente_apellido_paterno TEXT,
          cliente_apellido_materno TEXT,
          cliente_telefono TEXT,
          cliente_correo TEXT,
          cliente_direccion TEXT,
          cliente_tipo_pago_habitual TEXT,
          cliente_activo INTEGER NOT NULL DEFAULT 1,
          FOREIGN KEY (cliente_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');

      // 11. Ventas
      await db.execute('''
        CREATE TABLE ventas (
          venta_id INTEGER PRIMARY KEY AUTOINCREMENT,
          venta_negocio_id INTEGER NOT NULL,
          venta_cliente_id INTEGER,
          venta_fecha TEXT NOT NULL,
          venta_total REAL NOT NULL DEFAULT 0,
          venta_metodo_pago TEXT NOT NULL,
          venta_monto_pagado REAL NOT NULL DEFAULT 0,
          FOREIGN KEY (venta_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (venta_cliente_id)
            REFERENCES clientes(cliente_id)
        )
      ''');

      // 12. Detalle de venta
      await db.execute('''
        CREATE TABLE venta_detalle (
          venta_det_id INTEGER PRIMARY KEY AUTOINCREMENT,
          venta_det_venta_id INTEGER NOT NULL,
          venta_det_producto_id INTEGER NOT NULL,
          venta_det_variante_id INTEGER,
          venta_det_cantidad INTEGER NOT NULL,
          venta_det_precio_unitario REAL NOT NULL,
          venta_det_subtotal REAL NOT NULL,
          FOREIGN KEY (venta_det_venta_id)
            REFERENCES ventas(venta_id),
          FOREIGN KEY (venta_det_producto_id)
            REFERENCES productos(prod_id),
          FOREIGN KEY (venta_det_variante_id)
            REFERENCES variantes(var_id)
        )
      ''');

      // 13. Créditos
      await db.execute('''
        CREATE TABLE creditos (
          cred_id INTEGER PRIMARY KEY AUTOINCREMENT,
          cred_venta_id INTEGER NOT NULL,
          cred_cliente_id INTEGER NOT NULL,
          cred_monto_total REAL NOT NULL,
          cred_plazo TEXT NOT NULL
            CHECK (cred_plazo IN ('15_dias', '1_mes')),
          cred_fecha_inicio TEXT NOT NULL,
          cred_fecha_vencimiento TEXT NOT NULL,
          cred_estado TEXT NOT NULL DEFAULT 'vigente'
            CHECK (cred_estado IN ('vigente', 'vencido', 'pagado')),
          FOREIGN KEY (cred_venta_id)
            REFERENCES ventas(venta_id),
          FOREIGN KEY (cred_cliente_id)
            REFERENCES clientes(cliente_id)
        )
      ''');

      // 14. Pagos a crédito
      await db.execute('''
        CREATE TABLE pagos_credito (
          pago_cred_id INTEGER PRIMARY KEY AUTOINCREMENT,
          pago_cred_credito_id INTEGER NOT NULL,
          pago_cred_monto REAL NOT NULL,
          pago_cred_metodo_pago TEXT NOT NULL,
          pago_cred_referencia TEXT,
          pago_cred_fecha TEXT NOT NULL,
          FOREIGN KEY (pago_cred_credito_id)
            REFERENCES creditos(cred_id)
        )
      ''');

      // 15. Pedidos
      await db.execute('''
        CREATE TABLE pedidos (
          pedido_id INTEGER PRIMARY KEY AUTOINCREMENT,
          pedido_negocio_id INTEGER NOT NULL,
          pedido_cliente_id INTEGER NOT NULL,
          pedido_folio TEXT UNIQUE,
          pedido_fecha TEXT NOT NULL,
          pedido_fecha_entrega TEXT,
          pedido_anticipo REAL DEFAULT 0,
          pedido_total_estimado REAL,
          pedido_estado TEXT NOT NULL DEFAULT 'pendiente'
            CHECK (pedido_estado IN (
              'pendiente', 'en_proceso', 'listo',
              'entregado', 'cancelado'
            )),
          pedido_notas TEXT,
          FOREIGN KEY (pedido_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (pedido_cliente_id)
            REFERENCES clientes(cliente_id)
        )
      ''');

      // 16. Detalle de pedido
      await db.execute('''
        CREATE TABLE pedido_detalle (
          pedido_det_id INTEGER PRIMARY KEY AUTOINCREMENT,
          pedido_det_pedido_id INTEGER NOT NULL,
          pedido_det_producto_id INTEGER NOT NULL,
          pedido_det_variante_id INTEGER,
          pedido_det_cantidad INTEGER NOT NULL,
          FOREIGN KEY (pedido_det_pedido_id)
            REFERENCES pedidos(pedido_id),
          FOREIGN KEY (pedido_det_producto_id)
            REFERENCES productos(prod_id),
          FOREIGN KEY (pedido_det_variante_id)
            REFERENCES variantes(var_id)
        )
      ''');

      // 17. Cuentas
      await db.execute('''
        CREATE TABLE cuentas (
          cuenta_id INTEGER PRIMARY KEY AUTOINCREMENT,
          cuenta_negocio_id INTEGER NOT NULL,
          cuenta_nombre TEXT NOT NULL,
          cuenta_tipo TEXT NOT NULL
            CHECK (cuenta_tipo IN ('efectivo', 'cuenta_bancaria')),
          cuenta_saldo_actual REAL NOT NULL DEFAULT 0,
          FOREIGN KEY (cuenta_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');

      // 18. Movimientos financieros
      await db.execute('''
        CREATE TABLE movimientos_financieros (
          mov_fin_id INTEGER PRIMARY KEY AUTOINCREMENT,
          mov_fin_negocio_id INTEGER NOT NULL,
          mov_fin_cuenta_id INTEGER,
          mov_fin_categoria_gasto_id INTEGER,
          mov_fin_tipo TEXT NOT NULL
            CHECK (mov_fin_tipo IN ('ingreso', 'egreso')),
          mov_fin_subtipo TEXT,
          mov_fin_concepto TEXT,
          mov_fin_monto REAL NOT NULL,
          mov_fin_metodo_pago TEXT,
          mov_fin_fecha TEXT NOT NULL,
          FOREIGN KEY (mov_fin_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (mov_fin_cuenta_id)
            REFERENCES cuentas(cuenta_id)
        )
      ''');

      // 19. Categorías de gasto
      await db.execute('''
        CREATE TABLE categorias_gasto (
          cat_gasto_id INTEGER PRIMARY KEY AUTOINCREMENT,
          cat_gasto_negocio_id INTEGER NOT NULL,
          cat_gasto_nombre TEXT NOT NULL,
          FOREIGN KEY (cat_gasto_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');

      // 20. Pagos de nómina
      await db.execute('''
        CREATE TABLE pagos_nomina (
          nomina_id INTEGER PRIMARY KEY AUTOINCREMENT,
          nomina_empleado_id INTEGER NOT NULL,
          nomina_monto_pagado REAL NOT NULL,
          nomina_fecha_pago TEXT NOT NULL,
          nomina_concepto TEXT,
          nomina_metodo_pago TEXT NOT NULL DEFAULT 'efectivo',
          nomina_cuenta TEXT,
          nomina_referencia TEXT,
          FOREIGN KEY (nomina_empleado_id)
            REFERENCES empleados(empleado_id)
        )
      ''');

      // 21. Movimientos de inventario
      await db.execute('''
        CREATE TABLE inventario_movimientos (
          inv_mov_id INTEGER PRIMARY KEY AUTOINCREMENT,
          inv_mov_negocio_id INTEGER NOT NULL,
          inv_mov_producto_id INTEGER NOT NULL,
          inv_mov_tipo TEXT NOT NULL
            CHECK (inv_mov_tipo IN ('entrada', 'salida', 'ajuste')),
          inv_mov_cantidad INTEGER NOT NULL,
          inv_mov_motivo TEXT,
          inv_mov_fecha TEXT NOT NULL,
          FOREIGN KEY (inv_mov_negocio_id)
            REFERENCES negocios(negocio_id),
          FOREIGN KEY (inv_mov_producto_id)
            REFERENCES productos(prod_id)
        )
      ''');

      // 22. Permisos por usuario y negocio
      await db.execute('''
        CREATE TABLE permisos_usuario (
          permiso_id INTEGER PRIMARY KEY AUTOINCREMENT,
          permiso_usuario_id INTEGER NOT NULL,
          permiso_negocio_id INTEGER NOT NULL,
          permiso_registrar_ventas INTEGER NOT NULL DEFAULT 0,
          permiso_registrar_pagos INTEGER NOT NULL DEFAULT 0,
          permiso_consultar_clientes INTEGER NOT NULL DEFAULT 0,
          permiso_registrar_pedidos INTEGER NOT NULL DEFAULT 0,
          permiso_atender_clientes INTEGER NOT NULL DEFAULT 0,
          permiso_autorizar_creditos INTEGER NOT NULL DEFAULT 0,
          permiso_consultar_reportes INTEGER NOT NULL DEFAULT 0,
          UNIQUE (permiso_usuario_id, permiso_negocio_id),
          FOREIGN KEY (permiso_usuario_id)
            REFERENCES usuarios(usuario_id),
          FOREIGN KEY (permiso_negocio_id)
            REFERENCES negocios(negocio_id)
        )
      ''');
            // La columna de descuento también se agrega en instalaciones nuevas.
      await db.execute('''
        ALTER TABLE ventas
        ADD COLUMN venta_descuento REAL NOT NULL DEFAULT 0
      ''');
    },

    onUpgrade: (db, oldVersion, newVersion) async {
            // MIGRACIÓN A VERSIÓN 10: descuento en ventas.
      if (oldVersion < 10) {
        final columnas = await db.rawQuery('PRAGMA table_info(ventas)');

        final existeDescuento = columnas.any(
          (columna) => columna['name'] == 'venta_descuento',
        );

        if (!existeDescuento) {
          await db.execute('''
            ALTER TABLE ventas
            ADD COLUMN venta_descuento REAL NOT NULL DEFAULT 0
          ''');
        }
      }
      // MIGRACIÓN A VERSIÓN 4
      if (oldVersion < 4) {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS roles (
            rol_id INTEGER PRIMARY KEY AUTOINCREMENT,
            rol_nombre TEXT NOT NULL UNIQUE,
            rol_descripcion TEXT
          )
        ''');

        await db.insert('roles', {
          'rol_id': 1,
          'rol_nombre': 'admin',
          'rol_descripcion': 'Administrador del sistema',
        }, conflictAlgorithm: ConflictAlgorithm.ignore);

        await db.insert('roles', {
          'rol_id': 2,
          'rol_nombre': 'empleado',
          'rol_descripcion': 'Empleado del negocio',
        }, conflictAlgorithm: ConflictAlgorithm.ignore);

        Future<bool> existeColumna(String tabla, String columna) async {
          final columnas = await db.rawQuery('PRAGMA table_info($tabla)');
          return columnas.any((c) => c['name'] == columna);
        }

        if (!await existeColumna('usuarios', 'usuario_nombre')) {
          await db.execute('''
            ALTER TABLE usuarios ADD COLUMN usuario_nombre TEXT
          ''');
        }

        if (!await existeColumna('usuarios', 'usuario_apellido')) {
          await db.execute('''
            ALTER TABLE usuarios ADD COLUMN usuario_apellido TEXT
          ''');

          if (await existeColumna('usuarios', 'usuario_apellido_paterno')) {
            await db.execute('''
              UPDATE usuarios
              SET usuario_apellido = usuario_apellido_paterno
            ''');
          }
        }

        if (!await existeColumna('usuarios', 'usuario_nombre_usuario')) {
          await db.execute('''
            ALTER TABLE usuarios ADD COLUMN usuario_nombre_usuario TEXT
          ''');
        }

        if (!await existeColumna('usuarios', 'usuario_apellido_materno')) {
          await db.execute('''
            ALTER TABLE usuarios ADD COLUMN usuario_apellido_materno TEXT
          ''');
        }

        if (!await existeColumna('usuarios', 'rol_id')) {
          await db.execute('''
            ALTER TABLE usuarios
            ADD COLUMN rol_id INTEGER REFERENCES roles(rol_id)
          ''');

          if (await existeColumna('usuarios', 'usuario_rol')) {
            await db.execute('''
              UPDATE usuarios
              SET rol_id = CASE
                WHEN LOWER(usuario_rol) IN ('admin', 'administrador')
                  THEN 1
                ELSE 2
              END
            ''');
          }
        }

        if (!await existeColumna('usuarios', 'negocio_id')) {
          await db.execute('''
            ALTER TABLE usuarios
            ADD COLUMN negocio_id INTEGER
            REFERENCES negocios(negocio_id)
          ''');
        }

        if (!await existeColumna('negocios', 'negocio_propietario_id')) {
          await db.execute('''
            ALTER TABLE negocios
            ADD COLUMN negocio_propietario_id INTEGER
            REFERENCES usuarios(usuario_id)
          ''');
        }

        if (!await existeColumna('negocios', 'negocio_logo')) {
          await db.execute('''
            ALTER TABLE negocios ADD COLUMN negocio_logo TEXT
          ''');
        }

        await db.execute('''
          CREATE TABLE IF NOT EXISTS permisos_usuario (
            permiso_id INTEGER PRIMARY KEY AUTOINCREMENT,
            permiso_usuario_id INTEGER NOT NULL,
            permiso_negocio_id INTEGER NOT NULL,
            permiso_registrar_ventas INTEGER NOT NULL DEFAULT 0,
            permiso_registrar_pagos INTEGER NOT NULL DEFAULT 0,
            permiso_consultar_clientes INTEGER NOT NULL DEFAULT 0,
            permiso_registrar_pedidos INTEGER NOT NULL DEFAULT 0,
            UNIQUE (permiso_usuario_id, permiso_negocio_id),
            FOREIGN KEY (permiso_usuario_id)
              REFERENCES usuarios(usuario_id),
            FOREIGN KEY (permiso_negocio_id)
              REFERENCES negocios(negocio_id)
          )
        ''');
      }

      // MIGRACIÓN A VERSIÓN 5
      if (oldVersion < 5) {
        await db.execute('''
          CREATE UNIQUE INDEX IF NOT EXISTS
          idx_usuarios_correo_normalizado
          ON usuarios(LOWER(TRIM(usuario_correo)))
        ''');
      }

      // MIGRACIÓN A VERSIÓN 7
      if (oldVersion < 7) {
        final columnas = await db.rawQuery('PRAGMA table_info(usuarios)');

        final existeTelefono = columnas.any(
          (c) => c['name'] == 'usuario_telefono',
        );

        if (!existeTelefono) {
          await db.execute('''
            ALTER TABLE usuarios
            ADD COLUMN usuario_telefono TEXT
          ''');
        }
      }

      // MIGRACIÓN A VERSIÓN 8: DATOS Y PERMISOS DE EMPLEADOS
      if (oldVersion < 8) {
        Future<bool> existeColumna(String tabla, String columna) async {
          final columnas = await db.rawQuery('PRAGMA table_info($tabla)');
          return columnas.any((c) => c['name'] == columna);
        }

        final columnasEmpleado = {
          'empleado_telefono': 'TEXT',
          'empleado_direccion': 'TEXT',
          'empleado_turno': 'TEXT',
          'empleado_contacto_emergencia': 'TEXT',
        };

        for (final entrada in columnasEmpleado.entries) {
          if (!await existeColumna('empleados', entrada.key)) {
            await db.execute('''
              ALTER TABLE empleados
              ADD COLUMN ${entrada.key} ${entrada.value}
            ''');
          }
        }

        final columnasPermisos = {
          'permiso_atender_clientes': 'INTEGER NOT NULL DEFAULT 0',
          'permiso_autorizar_creditos': 'INTEGER NOT NULL DEFAULT 0',
          'permiso_consultar_reportes': 'INTEGER NOT NULL DEFAULT 0',
        };

        for (final entrada in columnasPermisos.entries) {
          if (!await existeColumna('permisos_usuario', entrada.key)) {
            await db.execute('''
              ALTER TABLE permisos_usuario
              ADD COLUMN ${entrada.key} ${entrada.value}
            ''');
          }
        }
      }

      // MIGRACIÓN A VERSIÓN 9: DATOS ADICIONALES DE NÓMINA
      if (oldVersion < 9) {
        final tablas = await db.rawQuery('''
          SELECT name FROM sqlite_master
          WHERE type = 'table' AND name = 'pagos_nomina'
        ''');

        if (tablas.isNotEmpty) {
          final columnas = await db.rawQuery('PRAGMA table_info(pagos_nomina)');

          final existentes = columnas.map((c) => c['name']).toSet();

          final nuevasColumnas = {
            'nomina_metodo_pago': "TEXT NOT NULL DEFAULT 'efectivo'",
            'nomina_cuenta': 'TEXT',
            'nomina_referencia': 'TEXT',
          };

          for (final entrada in nuevasColumnas.entries) {
            if (!existentes.contains(entrada.key)) {
              await db.execute('''
                ALTER TABLE pagos_nomina
                ADD COLUMN ${entrada.key} ${entrada.value}
              ''');
            }
          }
        }
      }
    },
  );

   
  
}
