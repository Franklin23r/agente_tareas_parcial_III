
import 'herramienta.dart';
import 'mensajes.dart';
import 'modelo_agente.dart';

/// Pide al usuario que apruebe o rechace una acción. true = aprobada.
typedef Confirmador = Future<bool> Function(AccionModificacion accion);

/// Eventos para que la interfaz muestre cada decisión del agente.
sealed class EventoAgente {
  const EventoAgente();
}

final class EventoPensando extends EventoAgente {
  const EventoPensando();
}

final class EventoHerramienta extends EventoAgente {
  const EventoHerramienta(this.nombre, this.argumentos);
  final String nombre;
  final Map<String, Object?> argumentos;
}

final class EventoResultado extends EventoAgente {
  const EventoResultado(this.nombre, this.resultado);
  final String nombre;
  final String resultado;
}

/// El bucle agéntico: pensar → elegir herramienta → observar → repetir.
class AgenteTareas {
  AgenteTareas({
    required ModeloAgente modelo,
    required List<HerramientaAgente> herramientas,
    required Confirmador confirmar,
    this.maxIteraciones = 8,
    this.alEvento,
  })  : _modelo = modelo,
        _herramientas = {for (final h in herramientas) h.nombre: h},
        _confirmar = confirmar;

  final ModeloAgente _modelo;
  final Map<String, HerramientaAgente> _herramientas;
  final Confirmador _confirmar;
  final int maxIteraciones;
  final void Function(EventoAgente evento)? alEvento;

  final List<MensajeAgente> _historial = [];

  List<MensajeAgente> get historial => List.unmodifiable(_historial);

  void reiniciar() => _historial.clear();

  /// Ejecuta el bucle agéntico con un límite de iteraciones.
  Future<String> enviar(String texto) async {
    _historial.add(MensajeUsuario(texto));

    for (var i = 0; i < maxIteraciones; i++) {
      alEvento?.call(const EventoPensando());

      final respuesta = await _modelo.responder(
        historial,
        _herramientas.values.toList(),
      );

      _historial.add(respuesta);

      if (respuesta.llamadas.isEmpty) {
        return respuesta.texto ?? '';
      }

      final resultados = <ResultadoHerramienta>[];

      for (final llamada in respuesta.llamadas) {
        alEvento?.call(
          EventoHerramienta(llamada.nombre, llamada.argumentos),
        );

        final resultado = await _ejecutar(llamada);

        alEvento?.call(EventoResultado(llamada.nombre, resultado));

        resultados.add(
          ResultadoHerramienta(
            llamada.nombre,
            resultado,
            id: llamada.id,
          ),
        );
      }

      _historial.add(MensajeResultados(resultados));
    }

    throw AgenteException(
      'El agente alcanzó el máximo de $maxIteraciones iteraciones sin finalizar.',
    );
  }

  /// Valida y ejecuta una llamada a herramienta.
  Future<String> _ejecutar(LlamadaHerramienta llamada) async {
    try {
      final herramienta = _herramientas[llamada.nombre];

      if (herramienta == null) {
        return 'Error: no existe la herramienta ${llamada.nombre}.';
      }

      final accion = await herramienta.preparar(llamada.argumentos);

      switch (accion) {
        case AccionInvalida():
          return 'Error: ${accion.motivo}';

        case AccionLectura():
          return await accion.ejecutar();

        case AccionModificacion():
          final aprobada = await _confirmar(accion);

          if (!aprobada) {
            return 'El usuario RECHAZÓ esta acción: '
                '${accion.descripcion}. No se hizo ningún cambio.';
          }

          return await accion.ejecutar();
      }
    } catch (e) {
      return 'Error al ejecutar ${llamada.nombre}: $e';
    }
  }
}
