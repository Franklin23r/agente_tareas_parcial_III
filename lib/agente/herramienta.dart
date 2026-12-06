/// Qué es una herramienta para el agente.
///
/// El modelo de IA NO ejecuta nada: solo pide «llama a crear_tarea con estos
/// argumentos». Es nuestro código el que valida, decide y ejecuta. Por eso
/// cada herramienta no tiene un método `ejecutar`, sino `preparar`: valida
/// los argumentos y devuelve QUÉ TIPO de acción sería. El tipo obliga al
/// agente a pedir confirmación antes de cualquier cambio.
abstract interface class HerramientaAgente {
  /// Nombre que ve el modelo: minúsculas, números y guion bajo.
  String get nombre;

  /// Para qué sirve y cuándo usarla. El modelo la lee para decidir.
  String get descripcion;

  Map<String, Parametro> get parametros;

  /// Valida y resuelve los datos afectados SIN modificar nada todavía.
  Future<AccionPreparada> preparar(Map<String, Object?> argumentos);
}

enum TipoParametro { texto, entero, decimal }

class Parametro {
  const Parametro(
    this.tipo,
    this.descripcion, {
    this.opcional = false,
    this.valoresPermitidos,
  });

  final TipoParametro tipo;
  final String descripcion;
  final bool opcional;

  /// Si no es null, el modelo solo puede elegir uno de estos valores (enum).
  final List<String>? valoresPermitidos;
}

/// `sealed`: el agente está obligado a tratar los tres casos; si mañana se
/// agrega otro, el switch del agente deja de compilar hasta decidir qué hacer.
sealed class AccionPreparada {
  const AccionPreparada();
}

/// Argumentos inválidos o datos inexistentes. Vuelve al modelo como
/// observación para que corrija o le pregunte al usuario.
final class AccionInvalida extends AccionPreparada {
  const AccionInvalida(this.motivo);
  final String motivo;
}

/// Solo lee datos: se ejecuta sin confirmación.
final class AccionLectura extends AccionPreparada {
  const AccionLectura(this.ejecutar);
  final Future<String> Function() ejecutar;
}

/// Cambia datos: SOLO se ejecuta si el usuario la aprueba.
final class AccionModificacion extends AccionPreparada {
  const AccionModificacion({
    required this.descripcion,
    required this.ejecutar,
    this.irreversible = false,
  });

  /// Lo que verá el usuario en la tarjeta de confirmación.
  final String descripcion;
  final Future<String> Function() ejecutar;

  /// true si no se puede deshacer (eliminar): la interfaz lo destaca.
  final bool irreversible;
}
