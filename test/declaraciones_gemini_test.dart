import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:agente_tareas/datos/repositorio_memoria.dart';
import 'package:agente_tareas/ia/gemini_modelo_agente.dart';
import 'package:flutter_test/flutter_test.dart';

/// La traducción a Gemini es una función pura: se prueba sin Firebase.
void main() {
  final herramientas = {
    for (final h in herramientasDeTareas(RepositorioMemoria())) h.nombre: h,
  };

  Map<String, Object?> parametros(String nombre) =>
      declaracionGemini(herramientas[nombre]!).toJson()['parameters'] as Map<String, Object?>;

  test('crear_tarea: obligatorios y enum de prioridad', () {
    final p = parametros('crear_tarea');
    final propiedades = p['properties'] as Map<String, Object?>;
    expect((propiedades['prioridad'] as Map)['enum'], ['baja', 'media', 'alta']);
    expect(p['required'], containsAll(['titulo', 'fecha_limite']));
    expect(p['required'], isNot(contains('prioridad')));
  });

  test('eliminar_tarea pide un id entero obligatorio', () {
    final p = parametros('eliminar_tarea');
    final id = (p['properties'] as Map<String, Object?>)['id'] as Map;
    expect(id['type'].toString().toUpperCase(), 'INTEGER');
    expect(p['required'], contains('id'));
  });

  test('una herramienta sin parámetros no se declara con un objeto vacío', () {
    final p = parametros('obtener_fecha_actual');
    expect((p['properties'] as Map).keys, ['motivo']);
    expect(p['required'] ?? const [], isEmpty);
  });

  test('las instrucciones exigen preguntar ante la ambigüedad', () {
    expect(instruccionesDelSistema, contains('pregunta cuál'));
    expect(instruccionesDelSistema, contains('obtener_fecha_actual'));
  });
}
