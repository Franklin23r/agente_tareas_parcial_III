import 'herramienta.dart';
import 'mensajes.dart';

/// El contrato con el modelo de lenguaje. Si mañana se cambia Gemini por
/// otro proveedor, solo cambia la implementación; las herramientas y el
/// bucle siguen iguales. Implementaciones: GeminiModeloAgente (nube) y
/// ModeloSimulado (reglas fijas, sin internet).
abstract interface class ModeloAgente {
  /// Recibe el historial completo y las herramientas disponibles; devuelve
  /// el siguiente turno del modelo.
  Future<MensajeModelo> responder(
    List<MensajeAgente> historial,
    List<HerramientaAgente> herramientas,
  );
}

class AgenteException implements Exception {
  const AgenteException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}
