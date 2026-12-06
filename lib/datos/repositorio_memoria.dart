import 'dart:async';

import '../dominio/repositorio_tareas.dart';
import '../dominio/tarea.dart';

/// Implementación en memoria: suficiente para el laboratorio y para las
/// pruebas. Cambiarla por SQLite o Firestore no toca al agente.
class RepositorioMemoria implements RepositorioTareas {
  RepositorioMemoria([List<Tarea> iniciales = const []]) {
    for (final t in iniciales) {
      _tareas[t.id] = t;
      if (t.id >= _siguienteId) _siguienteId = t.id + 1;
    }
  }

  final _tareas = <int, Tarea>{};
  var _siguienteId = 1;
  final _cambios = StreamController<List<Tarea>>.broadcast();

  List<Tarea> get _ordenadas => _tareas.values.toList()
    ..sort((a, b) {
      final porFecha = a.fechaLimite.compareTo(b.fechaLimite);
      return porFecha != 0 ? porFecha : a.id.compareTo(b.id);
    });

  void _notificar() => _cambios.add(_ordenadas);

  @override
  Stream<List<Tarea>> observar() async* {
    yield _ordenadas;
    yield* _cambios.stream;
  }

  @override
  Future<List<Tarea>> todas() async => _ordenadas;

  @override
  Future<Tarea?> porId(int id) async => _tareas[id];

  @override
  Future<Tarea> crear({
    required String titulo,
    required DateTime fechaLimite,
    String descripcion = '',
    int prioridad = 2,
  }) async {
    final tarea = Tarea(
      id: _siguienteId++,
      titulo: titulo,
      descripcion: descripcion,
      fechaLimite: fechaLimite,
      prioridad: prioridad,
    );
    _tareas[tarea.id] = tarea;
    _notificar();
    return tarea;
  }

  @override
  Future<void> actualizar(Tarea tarea) async {
    if (!_tareas.containsKey(tarea.id)) {
      throw StateError('No existe la tarea #${tarea.id}.');
    }
    _tareas[tarea.id] = tarea;
    _notificar();
  }

  @override
  Future<void> eliminar(int id) async {
    if (_tareas.remove(id) == null) throw StateError('No existe la tarea #$id.');
    _notificar();
  }
}

/// Datos de ejemplo. Incluye a propósito dos tareas parecidas
/// («Repasar Cap. 15» y «Repasar Cap. 16») para probar la ambigüedad, una
/// vencida y una completada.
List<Tarea> tareasDeEjemplo(DateTime hoy) => [
      Tarea(id: 1, titulo: 'Repasar Cap. 15', fechaLimite: hoy.add(const Duration(days: 1))),
      Tarea(id: 2, titulo: 'Repasar Cap. 16', fechaLimite: hoy.add(const Duration(days: 3))),
      Tarea(
        id: 3,
        titulo: 'Entregar laboratorio 12',
        descripcion: 'Subir el ZIP y la bitácora al aula virtual',
        fechaLimite: hoy.add(const Duration(days: 2)),
        prioridad: 3,
      ),
      Tarea(
        id: 4,
        titulo: 'Leer documentación de firebase_ai',
        fechaLimite: hoy.subtract(const Duration(days: 1)),
        prioridad: 1,
      ),
      Tarea(
        id: 5,
        titulo: 'Configurar Firebase AI Logic',
        fechaLimite: hoy,
        completada: true,
      ),
    ];
