import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_dolores/datos/base_datos.dart';
import 'package:punto_venta_dolores/datos/repositorio_productos.dart';
import 'package:punto_venta_dolores/datos/repositorio_ventas.dart';
import 'package:punto_venta_dolores/dominio/carrito.dart';
import 'package:punto_venta_dolores/dominio/excepciones.dart';
import 'package:punto_venta_dolores/dominio/producto.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi; // SQLite en tu computadora

  late Database db;
  late RepositorioProductos productos;
  late RepositorioVentas ventas;

  setUp(() async {
    db = await BaseDatos.abrir(ruta: inMemoryDatabasePath);
    productos = RepositorioProductos(db);
    ventas = RepositorioVentas(db);
    await productos.agregar(const Producto(
      codigo: 'NV-001',
      nombre: 'Nieve de limón',
      precioCentavos: 2500,
      existencias: 5,
    ));
  });

  tearDown(() async {
    await db.close();
  });

  test('guarda y busca producto', () async {
    final p = await productos.buscarPorCodigo('NV-001');
    expect(p!.nombre, 'Nieve de limón');
    expect(p.id, isNotNull);
  });

  test('código duplicado lanza excepción de dominio', () {
    expect(
      () => productos.agregar(const Producto(
        codigo: 'NV-001',
        nombre: 'Otra',
        precioCentavos: 100,
        existencias: 1,
      )),
      throwsA(isA<CodigoDuplicadoException>()),
    );
  });

  test('cobrar descuenta inventario y registra venta', () async {
    final p = (await productos.buscarPorCodigo('NV-001'))!;
    final carrito = Carrito()..agregar(p, cantidad: 2);
    final venta = await ventas.cobrar(carrito, 10000);
    expect(venta.cambioCentavos, 5000);
    expect((await productos.buscarPorCodigo('NV-001'))!.existencias, 3);
  });

  test('si falla el cobro NO se descuenta inventario', () async {
    final p = (await productos.buscarPorCodigo('NV-001'))!;
    final carrito = Carrito()..agregar(p, cantidad: 2);
    await expectLater(
      ventas.cobrar(carrito, 100),
      throwsA(isA<PagoInsuficienteException>()),
    );
    expect((await productos.buscarPorCodigo('NV-001'))!.existencias, 5);
  });

  test('corte del día suma ventas de hoy', () async {
    final p = (await productos.buscarPorCodigo('NV-001'))!;
    await ventas.cobrar(Carrito()..agregar(p), 2500);
    await ventas.cobrar(Carrito()..agregar(p, cantidad: 2), 5000);
    final r = await ventas.corteDelDia(DateTime.now());
    expect(r.numeroVentas, 2);
    expect(r.totalCentavos, 7500);
  });

  test('bajo inventario alerta', () async {
    expect((await productos.bajoInventario()).length, 1);
  });

  test('bajo inventario filtra con límite por omisión de 5', () async {
    await productos.agregar(const Producto(
      codigo: 'NV-002',
      nombre: 'Nieve de aguacate',
      precioCentavos: 2800,
      existencias: 2,
    ));
    await productos.agregar(const Producto(
      codigo: 'DU-001',
      nombre: 'Dulce de leche',
      precioCentavos: 1800,
      existencias: 50,
    ));
    final bajos = await productos.bajoInventario();
    expect(bajos.length, 2); // NV-002 (2) y NV-001 (5)
    expect(bajos.first.codigo, 'NV-002');
  });

  test('revalida existencias en la transacción cuando se agota el inventario',
      () async {
    final p = (await productos.buscarPorCodigo('NV-001'))!;
    await ventas.cobrar(Carrito()..agregar(p, cantidad: 5), 12500);
    expect((await productos.buscarPorCodigo('NV-001'))!.existencias, 0);

    // Con la copia en memoria (que aún tenía 5), el carrito deja agregar 1,
    // pero cobrar() revalida contra SQLite dentro de la transacción.
    final carritoDesactualizado = Carrito()..agregar(p, cantidad: 1);
    await expectLater(
      ventas.cobrar(carritoDesactualizado, 2500),
      throwsA(isA<ExistenciasInsuficientesException>()),
    );
  });
}
