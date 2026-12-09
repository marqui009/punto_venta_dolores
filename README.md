# Punto de Venta Dolorense (`punto_venta_dolores`)

Aplicación móvil de **Punto de Venta** construida con **Flutter + SQLite local**, arquitectura en 3 capas (**Dominio puro**, **Datos** y **Presentación**) y desarrollo guiado por pruebas (**TDD**).

> Desarrollo Móvil Integral · UTNG  
> Prof. Anastacio Rodríguez García

## Características principales

- **Dinero exacto en centavos enteros (`int`)**: sin uso de `double` en la capa de dominio para evitar errores de redondeo binario.
- **Capa de dominio pura (`lib/dominio/`)**: independiente de Flutter y SQLite, con excepciones de negocio propias, cálculo de IVA incluido (16%), descuentos porcentuales y cambio.
- **Persistencia local offline con SQLite (`lib/datos/`)**: tablas `productos`, `ventas` y `lineas_venta`.
- **Cobro transaccional atómico (`db.transaction`)**: revalida existencias contra la base de datos, registra la venta y sus líneas, y descuenta inventario en una sola transacción todo-o-nada.
- **Pruebas unitarias y de integración en memoria (`test/`)**: 20 pruebas automatizadas usando `sqflite_common_ffi` sin necesidad de emulador.

## Estructura del proyecto

```text
punto_venta_dolores/
├── lib/
│   ├── dominio/
│   │   ├── carrito.dart
│   │   ├── dinero.dart
│   │   ├── excepciones.dart
│   │   ├── producto.dart
│   │   └── venta.dart
│   ├── datos/
│   │   ├── base_datos.dart
│   │   ├── repositorio_productos.dart
│   │   └── repositorio_ventas.dart
│   ├── presentacion/
│   │   ├── caja_viewmodel.dart
│   │   └── pantalla_caja.dart
│   └── main.dart
└── test/
    ├── dominio_test.dart
    └── datos_test.dart
```

## Cómo ejecutarlo

```powershell
# 1. Instalar dependencias
flutter pub get

# 2. Ejecutar todas las pruebas (dominio + SQLite en memoria)
flutter test

# 3. Correr la aplicación
flutter run
```
