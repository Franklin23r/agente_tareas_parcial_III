
import 'dart:async';

import '../dominio/gasto.dart';
import '../dominio/repositorio_gastos.dart';

/// Implementación en memoria del repositorio de gastos.
class RepositorioMemoriaGastos implements RepositorioGastos {
  final Map<int, Gasto> _gastos = {};
  int _siguienteId = 1;

  final StreamController<List<Gasto>> _cambios =
      StreamController<List<Gasto>>.broadcast();

  List<Gasto> get _ordenados {
    return _gastos.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  void _notificar() {
    _cambios.add(_ordenados);
  }

  @override
  Stream<List<Gasto>> observar() async* {
    yield _ordenados;
    yield* _cambios.stream;
  }

  @override
  Future<List<Gasto>> todos() async {
    return _ordenados;
  }

  @override
  Future<Gasto> agregar({
    required String descripcion,
    required double monto,
    required String categoria,
  }) async {
    final gasto = Gasto(
      id: _siguienteId++,
      descripcion: descripcion,
      monto: monto,
      categoria: categoria,
    );

    _gastos[gasto.id] = gasto;
    _notificar();

    return gasto;
  }
}
