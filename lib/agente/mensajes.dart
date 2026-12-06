/// La conversación del agente, sin tipos de Firebase.
///
/// El historial es la memoria de trabajo del agente:
/// usuario → modelo (texto o llamadas) → resultados → modelo → …
sealed class MensajeAgente {
  const MensajeAgente();
}

final class MensajeUsuario extends MensajeAgente {
  const MensajeUsuario(this.texto);
  final String texto;
}

final class MensajeModelo extends MensajeAgente {
  const MensajeModelo({this.texto, this.llamadas = const [], this.original});

  /// Texto final para el usuario (null si solo pidió herramientas).
  final String? texto;
  final List<LlamadaHerramienta> llamadas;

  /// Respuesta original del proveedor. Gemini exige reenviarla tal cual en el
  /// siguiente turno; el dominio no la interpreta, solo la guarda.
  final Object? original;
}

final class MensajeResultados extends MensajeAgente {
  const MensajeResultados(this.resultados);
  final List<ResultadoHerramienta> resultados;
}

class LlamadaHerramienta {
  const LlamadaHerramienta(this.nombre, this.argumentos, {this.id});
  final String nombre;
  final Map<String, Object?> argumentos;
  final String? id;
}

class ResultadoHerramienta {
  const ResultadoHerramienta(this.nombre, this.resultado, {this.id});
  final String nombre;
  final String resultado;
  final String? id;
}
