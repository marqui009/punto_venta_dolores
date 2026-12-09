import 'excepciones.dart';
import 'producto.dart';

class LineaCarrito {
  final Producto producto;
  int cantidad;
  LineaCarrito(this.producto, this.cantidad);
  int get importeCentavos => producto.precioCentavos * cantidad;
}

class Carrito {
  /// IVA en porcentaje entero (16 = 16%).
  final int tasaIva;
  final Map<String, LineaCarrito> _lineas = {};
  int _descuentoPorcentaje = 0;

  Carrito({this.tasaIva = 16});

  List<LineaCarrito> get lineas => _lineas.values.toList();
  bool get estaVacio => _lineas.isEmpty;
  int get descuentoPorcentaje => _descuentoPorcentaje;

  void agregar(Producto p, {int cantidad = 1}) {
    final actual = _lineas[p.codigo]?.cantidad ?? 0;
    if (actual + cantidad > p.existencias) {
      throw ExistenciasInsuficientesException(p.nombre, p.existencias);
    }
    if (_lineas.containsKey(p.codigo)) {
      _lineas[p.codigo]!.cantidad += cantidad;
    } else {
      _lineas[p.codigo] = LineaCarrito(p, cantidad);
    }
  }

  void quitar(String codigo) => _lineas.remove(codigo);

  void vaciar() {
    _lineas.clear();
    _descuentoPorcentaje = 0;
  }

  /// Aplica un porcentaje de descuento entero (0 a 100).
  void aplicarDescuento(int porcentaje) {
    if (porcentaje < 0 || porcentaje > 100) {
      throw RangeError.range(porcentaje, 0, 100, 'porcentaje');
    }
    _descuentoPorcentaje = porcentaje;
  }

  /// Los precios YA incluyen IVA: se desglosa el impuesto del total.
  int get totalCentavos {
    final bruto = _lineas.values.fold(0, (s, l) => s + l.importeCentavos);
    if (_descuentoPorcentaje == 0) return bruto;
    final descuento = (bruto * _descuentoPorcentaje + 50) ~/ 100;
    return bruto - descuento;
  }

  int get subtotalCentavos => totalCentavos - ivaCentavos;

  /// iva = total * tasa / (100 + tasa), redondeado con enteros.
  int get ivaCentavos =>
      (totalCentavos * tasaIva + (100 + tasaIva) ~/ 2) ~/ (100 + tasaIva);

  int cambio(int pagoCentavos) {
    if (estaVacio) throw CarritoVacioException();
    if (pagoCentavos < totalCentavos) {
      throw PagoInsuficienteException(totalCentavos - pagoCentavos);
    }
    return pagoCentavos - totalCentavos;
  }
}
