// ignore_for_file: unused_field, unused_element
// ↑ Borra esta línea cuando termines el encadenamiento.

import '../agente/herramienta.dart';
import '../agente/mensajes.dart';
import '../agente/modelo_agente.dart';

/// «Modelo» de reglas fijas, sin IA ni internet:
///
///   flutter run --dart-define=AGENTE=simulado   (es el modo por defecto)
///
/// Devuelve llamadas a herramientas igual que Gemini, así que el bucle, las
/// confirmaciones y la interfaz se ejercitan de verdad. También encadena
/// herramientas: para «elimina Repasar» primero busca y, si hay UNA sola
/// coincidencia, pide eliminar ese id. Lo que no hace es razonar: compáralo
/// con Gemini en la Parte F.
class ModeloSimulado implements ModeloAgente {
  ModeloSimulado({this.latencia = const Duration(milliseconds: 400)});

  final Duration latencia;

  static const _i = false; // caseSensitive
  static final _fecha = RegExp(r'\d{1,2}/\d{1,2}/\d{4}');
  static final _crear = RegExp(
      r'^(?:crea|agrega|añade)\s+(?:una\s+)?tarea\s*:?\s*(.+?)\s+para\s+el\s+(\d{1,2}/\d{1,2}/\d{4})\s*$',
      caseSensitive: _i);
  static final _crearSinFecha = RegExp(r'^(?:crea|agrega|añade)\b', caseSensitive: _i);
  static final _reprogramar = RegExp(
      r'^(?:mueve|reprograma|pasa)\s+(?:la\s+tarea\s+)?(.+?)\s+(?:al|para\s+el)\s+(\d{1,2}/\d{1,2}/\d{4})\s*$',
      caseSensitive: _i);
  static final _eliminar = RegExp(r'\b(?:elimina|borra)\s+(?:la\s+tarea\s+)?(.+)$', caseSensitive: _i);
  static final _completar = RegExp(
      r'^(?:completa|marca(?:\s+como\s+(?:hecha|completada))?)\s+(?:la\s+tarea\s+)?(.+)$',
      caseSensitive: _i);
  static final _buscar = RegExp(r'^(?:busca|encuentra)\s+(.+)$', caseSensitive: _i);
  static final _resumen = RegExp(r'\b(semana|carga|resumen|c[oó]mo voy)\b', caseSensitive: _i);
  static final _hoy = RegExp(r'(qu[eé] d[ií]a|qu[eé] fecha|\bhoy\b)', caseSensitive: _i);
  static final _listar = RegExp(r'\b(lista|listar|muestra|mostrar|pendientes|completadas|vencid\w*|qu[eé] tareas)\b',
      caseSensitive: _i);
  static final _todas = RegExp(r'\b(todas|todo)\b', caseSensitive: _i);
  static final _idDirecto = RegExp(r'^#?(\d+)$');
  static final _ids = RegExp(r'#(\d+)');

  @override
  Future<MensajeModelo> responder(
    List<MensajeAgente> historial,
    List<HerramientaAgente> herramientas,
  ) async {
    await Future<void>.delayed(latencia);
    final pedido = historial.whereType<MensajeUsuario>().last.texto.trim();
    final ultimo = historial.last;
    return ultimo is MensajeResultados ? _continuar(pedido, ultimo) : _iniciar(pedido);
  }

  /// Primer paso: decidir qué herramienta usar según el pedido.
  MensajeModelo _iniciar(String texto) {
    final accion = _accionSobreTarea(texto);
    if (accion != null) {
      final (herramienta, objetivo, extra) = accion;
      if (_todas.hasMatch(objetivo)) {
        return const MensajeModelo(
          texto: 'No puedo modificar ni eliminar varias tareas a la vez. Indícame una por una.',
        );
      }
      final id = _idDirecto.firstMatch(objetivo);
      if (id != null) {
        return MensajeModelo(llamadas: [
          LlamadaHerramienta(herramienta, {'id': int.parse(id[1]!), ...extra}),
        ]);
      }
      // No sabe el id: primero busca (encadenamiento de herramientas).
      return MensajeModelo(llamadas: [
        LlamadaHerramienta('buscar_tareas', {'texto': objetivo}),
      ]);
    }

    final crear = _crear.firstMatch(texto);
    if (crear != null) {
      return MensajeModelo(llamadas: [
        LlamadaHerramienta('crear_tarea', {'titulo': crear[1]!.trim(), 'fecha_limite': crear[2]!}),
      ]);
    }
    if (_crearSinFecha.hasMatch(texto)) {
      return const MensajeModelo(
        texto: '¿Para qué fecha es la tarea? Escríbela como dd/mm/aaaa, por ejemplo: '
            '«crea tarea Estudiar para el 30/11/2026».',
      );
    }

    final buscar = _buscar.firstMatch(texto);
    if (buscar != null) {
      return MensajeModelo(llamadas: [LlamadaHerramienta('buscar_tareas', {'texto': buscar[1]!.trim()})]);
    }
    if (_resumen.hasMatch(texto)) {
      return const MensajeModelo(llamadas: [LlamadaHerramienta('resumir_carga', {'dias': 7})]);
    }
    if (_hoy.hasMatch(texto)) {
      return const MensajeModelo(llamadas: [LlamadaHerramienta('obtener_fecha_actual', {})]);
    }
    if (_listar.hasMatch(texto)) {
      final t = texto.toLowerCase();
      final estado = t.contains('completad')
          ? 'completadas'
          : t.contains('vencid')
              ? 'vencidas'
              : _todas.hasMatch(t)
                  ? 'todas'
                  : 'pendientes';
      return MensajeModelo(llamadas: [LlamadaHerramienta('listar_tareas', {'estado': estado})]);
    }

    return const MensajeModelo(
      texto: 'Modo simulado: entiendo frases como «lista mis tareas pendientes», '
          '«¿cómo viene mi semana?», «crea tarea Leer Cap. 16 para el 30/11/2026», '
          '«completa Repasar Cap. 15», «mueve Repasar Cap. 16 al 30/11/2026» o «elimina #3».',
    );
  }

  /// Después de ejecutar herramientas: continuar la cadena o responder.
  ///
  /// TODO(paso 17): implementa el ENCADENAMIENTO. Hoy solo devuelve el texto
  /// de los resultados, así que «Completa Repasar Cap. 15» busca la tarea
  /// pero nunca la completa. Debe:
  ///   1. Tomar el último resultado (ultimos.resultados.last) y la acción
  ///      pedida con _accionSobreTarea(pedido).
  ///   2. Si el resultado es de 'buscar_tareas' y hay acción pendiente,
  ///      extraer los ids con _ids.allMatches(...) y decidir con un switch:
  ///        []        → texto: «No encontré esa tarea…»
  ///        [final id]→ llamar a la herramienta de la acción con {'id': id, ...extra}
  ///        varios    → texto que muestre las coincidencias y pregunte
  ///                    «¿Cuál de ellas?» con un ejemplo de _ejemplo(...).
  ///   3. En cualquier otro caso, responder con el texto de los resultados.
  ///
  /// Criterio de terminado: flutter test test/modelo_simulado_test.dart.
  MensajeModelo _continuar(String pedido, MensajeResultados ultimos) {
  final resultado = ultimos.resultados.last;
  final accion = _accionSobreTarea(pedido);

  // Si la última herramienta fue buscar_tareas y hay una acción pendiente.
  if (resultado.nombre == 'buscar_tareas' && accion != null) {
    final (herramienta, objetivo, extra) = accion;

    // Extraer todos los identificadores encontrados.
    final ids = _ids
        .allMatches(resultado.resultado)
        .map((m) => int.parse(m[1]!))
        .toList();

    switch (ids.length) {
      case 0:
        return const MensajeModelo(
          texto: 'No encontré esa tarea. Verifica el nombre e inténtalo nuevamente.',
        );

      case 1:
        final id = ids.first;

        return MensajeModelo(
          llamadas: [
            LlamadaHerramienta(
              herramienta,
              {'id': id, ...extra},
            ),
          ],
        );

      default:
        return MensajeModelo(
          texto: '${resultado.resultado}\n'
              '¿Cuál de ellas? Puedes indicarme, por ejemplo: '
              '«${_ejemplo(herramienta, ids.first, extra)}».',
        );
    }
  }

  // Si no hay otra acción pendiente, mostrar los resultados.
  return MensajeModelo(
    texto: ultimos.resultados.map((r) => r.resultado).join('\n'),
  );
}

  /// Reconoce pedidos que actúan sobre UNA tarea existente.
  /// Devuelve (herramienta, texto que identifica la tarea, argumentos extra).
  (String, String, Map<String, Object?>)? _accionSobreTarea(String texto) {
    final mover = _reprogramar.firstMatch(texto);
    if (mover != null) {
      return ('reprogramar_tarea', mover[1]!.trim(), {'nueva_fecha': mover[2]!});
    }
    final eliminar = _eliminar.firstMatch(texto);
    if (eliminar != null) return ('eliminar_tarea', eliminar[1]!.trim(), const {});
    final completar = _completar.firstMatch(texto);
    if (completar != null && !_fecha.hasMatch(texto)) {
      return ('completar_tarea', completar[1]!.trim(), const {});
    }
    return null;
  }

  static String _ejemplo(String herramienta, int id, Map<String, Object?> extra) => switch (herramienta) {
        'eliminar_tarea' => 'elimina #$id',
        'completar_tarea' => 'completa #$id',
        _ => 'mueve #$id al ${extra['nueva_fecha']}',
      };
}
