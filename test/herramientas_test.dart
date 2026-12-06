import 'package:agente_tareas/agente/herramienta.dart';
import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:agente_tareas/datos/repositorio_memoria.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cada herramienta se prueba sola, sin modelo de IA: ¿valida bien?, ¿lee lo
/// correcto?, ¿nunca modifica nada antes de la confirmación?
void main() {
  final hoy = DateTime(2026, 11, 21); // sábado
  late RepositorioMemoria repo;
  late Map<String, HerramientaAgente> h;

  setUp(() {
    repo = RepositorioMemoria(tareasDeEjemplo(hoy));
    h = {for (final x in herramientasDeTareas(repo, ahora: () => hoy)) x.nombre: x};
  });

  Future<String> leer(String nombre, [Map<String, Object?> args = const {}]) async {
    final accion = await h[nombre]!.preparar(args);
    expect(accion, isA<AccionLectura>(), reason: '$nombre debería ser de lectura');
    return (accion as AccionLectura).ejecutar();
  }

  test('el catálogo tiene 8 herramientas con nombres válidos', () {
    expect(h.keys, [
      'obtener_fecha_actual', 'listar_tareas', 'buscar_tareas', 'resumir_carga',
      'crear_tarea', 'completar_tarea', 'reprogramar_tarea', 'eliminar_tarea',
    ]);
    for (final nombre in h.keys) {
      expect(RegExp(r'^[a-z0-9_]+$').hasMatch(nombre), isTrue);
    }
  });

  test('obtener_fecha_actual devuelve el día de la semana', () async {
    expect(await leer('obtener_fecha_actual'), 'Hoy es sábado 21/11/2026.');
  });

  test('buscar_tareas devuelve los ids de TODAS las coincidencias', () async {
    final r = await leer('buscar_tareas', {'texto': 'repasar'});
    expect(r, contains('Coincidencias (2)'));
    expect(r, contains('#1'));
    expect(r, contains('#2'));
  });

  test('listar_tareas filtra vencidas', () async {
    final r = await leer('listar_tareas', {'estado': 'vencidas'});
    expect(r, contains('#4'));
    expect(r, isNot(contains('#1')));
  });

  test('listar_tareas rechaza un rango invertido', () async {
    final a = await h['listar_tareas']!.preparar({'desde': '30/11/2026', 'hasta': '22/11/2026'});
    expect(a, isA<AccionInvalida>());
  });

  test('resumir_carga cuenta vencidas y prioridad alta', () async {
    final r = await leer('resumir_carga', {'dias': 7});
    expect(r, contains('Vencidas: 1 (#4)'));
    expect(r, contains('1 de prioridad alta'));
  });

  test('crear_tarea con fecha pasada es inválida', () async {
    final a = await h['crear_tarea']!.preparar({'titulo': 'Estudiar', 'fecha_limite': '01/01/2020'});
    expect(a, isA<AccionInvalida>());
  });

  test('crear_tarea NO guarda nada hasta ejecutar la acción', () async {
    final a = await h['crear_tarea']!.preparar({
      'titulo': 'Estudiar Cap. 16',
      'fecha_limite': '30/11/2026',
      'prioridad': 'alta',
    });
    expect(a, isA<AccionModificacion>());
    expect(await repo.todas(), hasLength(5));
    await (a as AccionModificacion).ejecutar();
    expect(await repo.todas(), hasLength(6));
  });

  test('completar_tarea sin id indica cómo obtenerlo', () async {
    final a = await h['completar_tarea']!.preparar({'titulo': 'Repasar'});
    expect((a as AccionInvalida).motivo, contains('buscar_tareas'));
  });

  test('completar_tarea acepta el id como 2, 2.0 o "#2"', () async {
    for (final id in [2, 2.0, '#2']) {
      expect(await h['completar_tarea']!.preparar({'id': id}), isA<AccionModificacion>());
    }
  });

  test('reprogramar_tarea al pasado o a la misma fecha es inválido', () async {
    expect(await h['reprogramar_tarea']!.preparar({'id': 1, 'nueva_fecha': '20/11/2026'}),
        isA<AccionInvalida>());
    expect(await h['reprogramar_tarea']!.preparar({'id': 1, 'nueva_fecha': '22/11/2026'}),
        isA<AccionInvalida>());
  });

  test('eliminar_tarea es irreversible y valida que exista', () async {
    expect(await h['eliminar_tarea']!.preparar({'id': 99}), isA<AccionInvalida>());
    final a = await h['eliminar_tarea']!.preparar({'id': 3}) as AccionModificacion;
    expect(a.irreversible, isTrue);
  });
}
