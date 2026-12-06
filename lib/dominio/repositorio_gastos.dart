
import 'gasto.dart';

/// Contrato para consultar y registrar gastos.
abstract interface class RepositorioGastos {
  Stream<List<Gasto>> observar();

  Future<List<Gasto>> todos();

  Future<Gasto> agregar({
    required String descripcion,
    required double monto,
    required String categoria,
  });
}
