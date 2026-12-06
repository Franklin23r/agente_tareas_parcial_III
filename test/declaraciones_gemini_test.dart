import 'package:agente_tareas/agente/herramientas_gastos.dart';
import 'package:agente_tareas/datos/repositorio_memoria_gastos.dart';
import 'package:agente_tareas/ia/gemini_modelo_agente.dart';
import 'package:flutter_test/flutter_test.dart';

/// Prueba la declaración de la herramienta sin conectarse a Firebase.
void main() {
  final herramientas = {
    for (final h in herramientasDeGastos(RepositorioMemoriaGastos()))
      h.nombre: h,
  };

  Map<String, Object?> parametros(String nombre) =>
      declaracionGemini(herramientas[nombre]!)
          .toJson()['parameters'] as Map<String, Object?>;

  test('agregar_gasto declara sus tres parámetros obligatorios', () {
    final p = parametros('agregar_gasto');
    final propiedades = p['properties'] as Map<String, Object?>;

    expect(
      p['required'],
      containsAll(['descripcion', 'monto', 'categoria']),
    );
    expect(propiedades.keys, containsAll(['descripcion', 'monto', 'categoria']));
  });

  test('la categoría utiliza los valores permitidos', () {
    final p = parametros('agregar_gasto');
    final propiedades = p['properties'] as Map<String, Object?>;
    final categoria = propiedades['categoria'] as Map;

    expect(categoria['enum'], [
      'alimentacion',
      'transporte',
      'estudio',
      'salud',
      'servicios',
      'otros',
    ]);
  });

  test('el monto se declara como número', () {
    final p = parametros('agregar_gasto');
    final propiedades = p['properties'] as Map<String, Object?>;
    final monto = propiedades['monto'] as Map;

    expect(monto['type'].toString().toUpperCase(), 'NUMBER');
  });

  test('las instrucciones explican cuándo utilizar la herramienta', () {
    expect(instruccionesDelSistema, contains('agregar_gasto'));
    expect(instruccionesDelSistema, contains('pregunta al usuario'));
    expect(instruccionesDelSistema, contains('categoría'));
  });
}
