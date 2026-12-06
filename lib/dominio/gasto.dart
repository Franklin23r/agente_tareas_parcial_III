/// Representa un gasto registrado por el usuario.
class Gasto {
  const Gasto({
    required this.id,
    required this.descripcion,
    required this.monto,
    required this.categoria,
  });

  final int id;
  final String descripcion;
  final double monto;
  final String categoria;
}
