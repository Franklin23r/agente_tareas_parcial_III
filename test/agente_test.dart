import 'package:agente_tareas/agente/agente.dart';
import 'package:agente_tareas/agente/herramienta.dart';
import 'package:agente_tareas/agente/herramientas_tareas.dart';
import 'package:agente_tareas/agente/mensajes.dart';
import 'package:agente_tareas/agente/modelo_agente.dart';
import 'package:agente_tareas/datos/repositorio_memoria.dart';
import 'package:flutter_test/flutter_test.dart';

/// Modelo de prueba: responde en el orden del guion y guarda lo que recibió.
class ModeloGuionado implements ModeloAgente {
  ModeloGuionado(this._guion);
  final List<MensajeModelo> _guion;
  final recibido = <List<MensajeAgente>>[];
  var _turno = 0;

  @override
  Future<MensajeModelo> responder(List<MensajeAgente> h, List<HerramientaAgente> _) async {
    recibido.add(h);
    return _turno < _guion.length ? _guion[_turno++] : _guion.last;
  }

  String ultimoResultado() => (recibido.last.last as MensajeResultados).resultados.last.resultado;
}

void main() {
  final hoy = DateTime(2026, 11, 21);
  late RepositorioMemoria repo;
  late List<String> confirmaciones;

  setUp(() {
    repo = RepositorioMemoria(tareasDeEjemplo(hoy));
    confirmaciones = [];
  });

  AgenteTareas agente(ModeloAgente modelo, {required bool aprobar, int max = 8}) => AgenteTareas(
        modelo: modelo,
        herramientas: herramientasDeTareas(repo, ahora: () => hoy),
        confirmar: (accion) async {
          confirmaciones.add(accion.descripcion);
          return aprobar;
        },
        maxIteraciones: max,
      );

  const fin = MensajeModelo(texto: 'Listo.');

  test('cadena buscar → eliminar con aprobación', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(llamadas: [LlamadaHerramienta('buscar_tareas', {'texto': 'laboratorio'})]),
      const MensajeModelo(llamadas: [LlamadaHerramienta('eliminar_tarea', {'id': 3})]),
      fin,
    ]);
    expect(await agente(modelo, aprobar: true).enviar('elimina el laboratorio'), 'Listo.');
    expect(confirmaciones.single, contains('ELIMINAR'));
    expect(await repo.porId(3), isNull);
  });

  test('acción RECHAZADA: no cambia nada y el modelo lo sabe', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(llamadas: [LlamadaHerramienta('eliminar_tarea', {'id': 3})]),
      fin,
    ]);
    await agente(modelo, aprobar: false).enviar('elimina #3');
    expect(await repo.porId(3), isNotNull);
    expect(modelo.ultimoResultado(), contains('RECHAZÓ'));
  });

  test('las herramientas de lectura no piden confirmación', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(llamadas: [
        LlamadaHerramienta('obtener_fecha_actual', {}),
        LlamadaHerramienta('resumir_carga', {'dias': 7}),
      ]),
      fin,
    ]);
    await agente(modelo, aprobar: false).enviar('¿cómo viene mi semana?');
    expect(confirmaciones, isEmpty);
  });

  test('argumentos inválidos: no llega a pedir confirmación', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(llamadas: [
        LlamadaHerramienta('crear_tarea', {'titulo': 'ab', 'fecha_limite': '01/01/2020'}),
      ]),
      fin,
    ]);
    await agente(modelo, aprobar: true).enviar('crea ab');
    expect(confirmaciones, isEmpty);
    expect(modelo.ultimoResultado(), startsWith('Error:'));
  });

  test('herramienta inexistente: observación de error, no excepción', () async {
    final modelo = ModeloGuionado([
      const MensajeModelo(llamadas: [LlamadaHerramienta('borrar_todo', {})]),
      fin,
    ]);
    expect(await agente(modelo, aprobar: true).enviar('borra todo'), 'Listo.');
    expect(modelo.ultimoResultado(), contains('no existe la herramienta'));
    expect(await repo.todas(), hasLength(5));
  });

  test('límite de iteraciones: un modelo en bucle se detiene', () async {
    final enBucle = ModeloGuionado([
      const MensajeModelo(llamadas: [LlamadaHerramienta('listar_tareas', {})]),
    ]);
    await expectLater(
      agente(enBucle, aprobar: true, max: 3).enviar('lista'),
      throwsA(isA<AgenteException>()),
    );
    expect(enBucle.recibido, hasLength(3));
  });
}
