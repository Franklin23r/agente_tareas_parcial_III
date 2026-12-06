
import '../agente/herramienta.dart';
import '../agente/mensajes.dart';
import '../agente/modelo_agente.dart';

/// Modelo de prueba sin conexión a internet ni Gemini.
class ModeloSimulado implements ModeloAgente {
  ModeloSimulado({
    this.latencia = const Duration(milliseconds: 400),
  });

  final Duration latencia;

  static final _gasto = RegExp(
    r'^(?:registra|agrega|anota|guarda)\s+(?:un\s+)?gasto\s*:\s*(.+?)\s*,\s*(-?\d+(?:[.,]\d{1,2})?)\s*,\s*(alimentacion|alimentación|transporte|estudio|salud|servicios|otros)\s*$',
    caseSensitive: false,
  );

  @override
  Future<MensajeModelo> responder(
    List<MensajeAgente> historial,
    List<HerramientaAgente> herramientas,
  ) async {
    await Future<void>.delayed(latencia);

    final ultimo = historial.last;

    // Después de ejecutar la herramienta, comunicar su resultado.
    if (ultimo is MensajeResultados) {
      return MensajeModelo(
        texto: ultimo.resultados.map((r) => r.resultado).join('\n'),
      );
    }

    final pedido = historial
        .whereType<MensajeUsuario>()
        .last
        .texto
        .trim();

    final coincidencia = _gasto.firstMatch(pedido);

    if (coincidencia != null) {
      final descripcion = coincidencia[1]!.trim();
      final monto = double.parse(
        coincidencia[2]!.replaceAll(',', '.'),
      );

      var categoria = coincidencia[3]!.toLowerCase();
      if (categoria == 'alimentación') {
        categoria = 'alimentacion';
      }

      return MensajeModelo(
        llamadas: [
          LlamadaHerramienta(
            'agregar_gasto',
            {
              'descripcion': descripcion,
              'monto': monto,
              'categoria': categoria,
            },
          ),
        ],
      );
    }

    if (RegExp(r'^(hola|buenas|buenos días|buenas tardes)\b',
            caseSensitive: false)
        .hasMatch(pedido)) {
      return const MensajeModelo(
        texto: '¡Hola! Soy tu asistente de gastos. '
            'Puedo ayudarte a registrar tus gastos.',
      );
    }

    return const MensajeModelo(
      texto: 'Para registrar un gasto, utiliza este formato: '
          '«Registra gasto: almuerzo, 5.50, alimentacion». '
          'Las categorías disponibles son: alimentacion, transporte, '
          'estudio, salud, servicios y otros.',
    );
  }
}

