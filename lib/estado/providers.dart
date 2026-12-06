import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agente/agente.dart';
import '../agente/herramienta.dart';
import '../agente/herramientas_tareas.dart';
import '../agente/modelo_agente.dart';
import '../dominio/repositorio_tareas.dart';
import '../dominio/tarea.dart';

// -----------------------------------------------------------------------------
// Dependencias: se configuran en main() con overrides (inyección).
// -----------------------------------------------------------------------------
final repositorioProvider = Provider<RepositorioTareas>(
  (ref) => throw UnimplementedError('repositorioProvider se configura en main()'),
);

final modeloAgenteProvider = Provider<ModeloAgente>(
  (ref) => throw UnimplementedError('modeloAgenteProvider se configura en main()'),
);

/// 'simulado' o 'gemini'. Se muestra en el aviso de privacidad.
final modoAgenteProvider = Provider<String>((ref) => 'simulado');

/// Reloj inyectable: las pruebas usan una fecha fija.
final relojProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final tareasProvider = StreamProvider<List<Tarea>>(
  (ref) => ref.watch(repositorioProvider).observar(),
);

// -----------------------------------------------------------------------------
// Estado del asistente: UNA fase a la vez (clase sellada), nunca varios
// booleanos que puedan contradecirse.
// -----------------------------------------------------------------------------
sealed class FaseAgente {
  const FaseAgente();
}

final class Inactivo extends FaseAgente {
  const Inactivo();
}

final class Pensando extends FaseAgente {
  const Pensando();
}

final class EjecutandoHerramienta extends FaseAgente {
  const EjecutandoHerramienta(this.nombre);
  final String nombre;
}

final class EsperandoConfirmacion extends FaseAgente {
  const EsperandoConfirmacion(this.accion);
  final AccionModificacion accion;
}

enum TipoMensajeChat { usuario, asistente, herramienta, resultado, decision, error }

class MensajeChat {
  const MensajeChat(this.tipo, this.texto);
  final TipoMensajeChat tipo;
  final String texto;
}

class EstadoAsistente {
  const EstadoAsistente({this.mensajes = const [], this.fase = const Inactivo()});
  final List<MensajeChat> mensajes;
  final FaseAgente fase;

  EstadoAsistente copyWith({List<MensajeChat>? mensajes, FaseAgente? fase}) =>
      EstadoAsistente(mensajes: mensajes ?? this.mensajes, fase: fase ?? this.fase);
}

/// Flujo unidireccional: la pantalla solo llama a enviar(),
/// responderConfirmacion() y nuevaConversacion(); el estado cambia aquí.
class AsistenteNotifier extends Notifier<EstadoAsistente> {
  late AgenteTareas _agente;
  Completer<bool>? _confirmacionPendiente;

  @override
  EstadoAsistente build() {
    _agente = AgenteTareas(
      modelo: ref.watch(modeloAgenteProvider),
      herramientas: herramientasDeTareas(
        ref.watch(repositorioProvider),
        ahora: ref.watch(relojProvider),
      ),
      confirmar: _pedirConfirmacion,
      alEvento: _alEvento,
    );
    // Si el usuario sale con una confirmación pendiente, cuenta como «no».
    ref.onDispose(() {
      final pendiente = _confirmacionPendiente;
      if (pendiente != null && !pendiente.isCompleted) pendiente.complete(false);
    });
    return const EstadoAsistente();
  }

  bool get ocupado => state.fase is! Inactivo;

  Future<void> enviar(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || ocupado) return;
    _agregar(TipoMensajeChat.usuario, limpio);
    try {
      final respuesta = await _agente.enviar(limpio);
      if (!ref.mounted) return;
      _agregar(TipoMensajeChat.asistente, respuesta);
    } catch (e) {
      if (!ref.mounted) return;
      _agregar(TipoMensajeChat.error, 'No se pudo completar: $e');
    } finally {
      if (ref.mounted) state = state.copyWith(fase: const Inactivo());
    }
  }

  void responderConfirmacion(bool aprobada) {
    final pendiente = _confirmacionPendiente;
    if (pendiente == null || pendiente.isCompleted) return;
    _agregar(TipoMensajeChat.decision, aprobada ? 'Aprobaste la acción.' : 'Rechazaste la acción.');
    state = state.copyWith(fase: const Pensando());
    pendiente.complete(aprobada);
  }

  void nuevaConversacion() {
    if (ocupado) return;
    _agente.reiniciar();
    state = const EstadoAsistente();
  }

  Future<bool> _pedirConfirmacion(AccionModificacion accion) {
    final completer = Completer<bool>();
    _confirmacionPendiente = completer;
    state = state.copyWith(fase: EsperandoConfirmacion(accion));
    return completer.future;
  }

  void _alEvento(EventoAgente evento) {
    if (!ref.mounted) return;
    switch (evento) {
      case EventoPensando():
        state = state.copyWith(fase: const Pensando());
      case EventoHerramienta(:final nombre, :final argumentos):
        _agregar(TipoMensajeChat.herramienta, '$nombre${_resumir(argumentos)}');
        state = state.copyWith(fase: EjecutandoHerramienta(nombre));
      case EventoResultado(:final resultado):
        _agregar(TipoMensajeChat.resultado, resultado);
    }
  }

  void _agregar(TipoMensajeChat tipo, String texto) {
    state = state.copyWith(mensajes: [...state.mensajes, MensajeChat(tipo, texto)]);
  }

  static String _resumir(Map<String, Object?> args) =>
      args.isEmpty ? '()' : '(${args.entries.map((e) => '${e.key}: ${e.value}').join(', ')})';
}

final asistenteProvider =
    NotifierProvider.autoDispose<AsistenteNotifier, EstadoAsistente>(AsistenteNotifier.new);
