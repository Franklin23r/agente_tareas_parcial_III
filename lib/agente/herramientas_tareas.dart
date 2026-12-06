
import '../dominio/fechas.dart';
import '../dominio/repositorio_tareas.dart';
import '../dominio/tarea.dart';
import '../dominio/validadores.dart';
import 'herramienta.dart';

List<HerramientaAgente> herramientasDeTareas(
  RepositorioTareas repositorio, {
  DateTime Function()? ahora,
}) {
  final reloj = ahora ?? DateTime.now;

  return [
    ObtenerFechaActual(reloj),
    ListarTareas(repositorio, reloj),
    BuscarTareas(repositorio),
    ResumirCarga(repositorio, reloj),
    CrearTarea(repositorio, reloj),
    CompletarTarea(repositorio),
    ReprogramarTarea(repositorio, reloj),
    EliminarTarea(repositorio),
  ];
}

// FUNCIONES DE APOYO

String describir(Tarea t) =>
    '#${t.id} «${t.titulo}» (vence ${nombreDia(t.fechaLimite)} ${formatearFecha(t.fechaLimite)}, '
    'prioridad ${t.etiquetaPrioridad}${t.completada ? ', completada' : ''})';

int? leerId(Object? valor) => switch (valor) {
      int v => v,
      double v when v == v.roundToDouble() => v.toInt(),
      String v => int.tryParse(v.trim().replaceFirst('#', '')),
      _ => null,
    };

Future<(Tarea?, String?)> _tareaPorId(
  RepositorioTareas repo,
  Object? valor,
) async {
  final id = leerId(valor);

  if (id == null) {
    return (
      null,
      'falta el id numérico de la tarea. Obtenlo primero con buscar_tareas o listar_tareas.',
    );
  }

  final tarea = await repo.porId(id);

  return tarea == null
      ? (null, 'no existe la tarea #$id.')
      : (tarea, null);
}

// HERRAMIENTAS DE LECTURA

class ObtenerFechaActual implements HerramientaAgente {
  ObtenerFechaActual(this._ahora);

  final DateTime Function() _ahora;

  @override
  String get nombre => 'obtener_fecha_actual';

  @override
  String get descripcion =>
      'Devuelve la fecha de hoy y el día de la semana. Úsala antes de convertir expresiones como mañana o el viernes en una fecha.';

  @override
  Map<String, Parametro> get parametros => const {};

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final hoy = _ahora();

    return AccionLectura(
      () async => 'Hoy es ${nombreDia(hoy)} ${formatearFecha(hoy)}.',
    );
  }
}

class ListarTareas implements HerramientaAgente {
  ListarTareas(this._repo, this._ahora);

  final RepositorioTareas _repo;
  final DateTime Function() _ahora;

  @override
  String get nombre => 'listar_tareas';

  @override
  String get descripcion =>
      'Lista tareas por estado y rango de fechas. Úsala cuando el usuario quiera consultar sus tareas pendientes, completadas, vencidas o todas.';

  @override
  Map<String, Parametro> get parametros => const {
        'estado': Parametro(
          TipoParametro.texto,
          'Estado: pendientes, completadas, vencidas o todas.',
          opcional: true,
          valoresPermitidos: [
            'pendientes',
            'completadas',
            'vencidas',
            'todas',
          ],
        ),
        'desde': Parametro(
          TipoParametro.texto,
          'Fecha inicial dd/mm/aaaa.',
          opcional: true,
        ),
        'hasta': Parametro(
          TipoParametro.texto,
          'Fecha final dd/mm/aaaa.',
          opcional: true,
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final estado = (argumentos['estado']?.toString() ?? 'pendientes')
        .trim()
        .toLowerCase();

    const estados = [
      'pendientes',
      'completadas',
      'vencidas',
      'todas',
    ];

    if (!estados.contains(estado)) {
      return const AccionInvalida(
        'el estado debe ser pendientes, completadas, vencidas o todas.',
      );
    }

    DateTime? desde;
    DateTime? hasta;

    if (argumentos['desde'] != null) {
      desde = leerFecha(argumentos['desde'].toString());
      if (desde == null) {
        return const AccionInvalida('la fecha desde no es válida.');
      }
    }

    if (argumentos['hasta'] != null) {
      hasta = leerFecha(argumentos['hasta'].toString());
      if (hasta == null) {
        return const AccionInvalida('la fecha hasta no es válida.');
      }
    }

    if (desde != null &&
        hasta != null &&
        soloFecha(hasta).isBefore(soloFecha(desde))) {
      return const AccionInvalida(
        'la fecha hasta no puede ser anterior a desde.',
      );
    }

    return AccionLectura(() async {
      final tareas = await _repo.todas();
      final hoy = soloFecha(_ahora());

      final filtradas = tareas.where((t) {
        final fecha = soloFecha(t.fechaLimite);

        final coincideEstado = switch (estado) {
          'pendientes' => !t.completada,
          'completadas' => t.completada,
          'vencidas' => !t.completada && fecha.isBefore(hoy),
          _ => true,
        };

        final coincideDesde =
            desde == null || !fecha.isBefore(soloFecha(desde));

        final coincideHasta =
            hasta == null || !fecha.isAfter(soloFecha(hasta));

        return coincideEstado && coincideDesde && coincideHasta;
      }).toList();

      if (filtradas.isEmpty) {
        return 'No hay tareas que cumplan el filtro.';
      }

      return 'Tareas (${filtradas.length}):\n'
          '${filtradas.map((t) => '- ${describir(t)}').join('\n')}';
    });
  }
}

class BuscarTareas implements HerramientaAgente {
  BuscarTareas(this._repo);

  final RepositorioTareas _repo;

  @override
  String get nombre => 'buscar_tareas';

  @override
  String get descripcion =>
      'Busca tareas por título o descripción y devuelve todas las coincidencias con sus identificadores. Úsala antes de completar, reprogramar o eliminar. Si hay varias coincidencias, pregunta cuál desea el usuario.';

  @override
  Map<String, Parametro> get parametros => const {
        'texto': Parametro(
          TipoParametro.texto,
          'Texto que se desea buscar en el título o descripción.',
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final texto = argumentos['texto']?.toString().trim() ?? '';

    if (texto.length < 2) {
      return const AccionInvalida(
        'el texto de búsqueda debe tener al menos 2 caracteres.',
      );
    }

    return AccionLectura(() async {
      final tareas = await _repo.todas();
      final consulta = texto.toLowerCase();

      final coincidencias = tareas.where((t) {
        return t.titulo.toLowerCase().contains(consulta) ||
            t.descripcion.toLowerCase().contains(consulta);
      }).toList();

      if (coincidencias.isEmpty) {
        return 'No hay tareas que contengan «$texto».';
      }

      return 'Coincidencias (${coincidencias.length}):\n'
          '${coincidencias.map((t) => '- ${describir(t)}').join('\n')}';
    });
  }
}

class ResumirCarga implements HerramientaAgente {
  ResumirCarga(this._repo, this._ahora);

  final RepositorioTareas _repo;
  final DateTime Function() _ahora;

  @override
  String get nombre => 'resumir_carga';

  @override
  String get descripcion =>
      'Resume la carga de trabajo de los próximos días. Úsala cuando el usuario pregunte cómo viene su semana o si está sobrecargado.';

  @override
  Map<String, Parametro> get parametros => const {
        'dias': Parametro(
          TipoParametro.entero,
          'Cantidad de días que se desean resumir, entre 1 y 14.',
          opcional: true,
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final dias = argumentos['dias'] == null
        ? 7
        : leerId(argumentos['dias']);

    if (dias == null || dias < 1 || dias > 14) {
      return const AccionInvalida(
        'la cantidad de días debe estar entre 1 y 14.',
      );
    }

    return AccionLectura(() async {
      final tareas = await _repo.todas();
      final pendientes = tareas.where((t) => !t.completada).toList();
      final hoy = soloFecha(_ahora());

      final vencidas = pendientes
          .where((t) => soloFecha(t.fechaLimite).isBefore(hoy))
          .toList();

      final buffer = StringBuffer();

      final idsVencidas = vencidas.map((t) => '#${t.id}').join(', ');

      buffer.writeln(
        'Vencidas: ${vencidas.length}${idsVencidas.isEmpty ? '' : ' ($idsVencidas)'}',
      );

      for (var i = 0; i < dias; i++) {
        final dia = hoy.add(Duration(days: i));

        final delDia = pendientes.where((t) {
          return soloFecha(t.fechaLimite) == dia;
        }).toList();

        if (delDia.isEmpty) continue;

        final altas = delDia.where((t) => t.prioridad == 3).length;

        buffer.writeln(
          '${nombreDia(dia)} ${formatearFecha(dia)}: '
          '${delDia.length} tarea(s), $altas de prioridad alta',
        );
      }

      return buffer.toString().trim();
    });
  }
}

// HERRAMIENTAS DE MODIFICACIÓN

class CrearTarea implements HerramientaAgente {
  CrearTarea(this._repo, this._ahora);

  final RepositorioTareas _repo;
  final DateTime Function() _ahora;

  @override
  String get nombre => 'crear_tarea';

  @override
  String get descripcion =>
      'Crea una nueva tarea. Si falta el título o la fecha límite, pregunta al usuario en lugar de inventarlos. Requiere confirmación antes de guardar.';

  @override
  Map<String, Parametro> get parametros => const {
        'titulo': Parametro(
          TipoParametro.texto,
          'Título de la tarea.',
        ),
        'fecha_limite': Parametro(
          TipoParametro.texto,
          'Fecha límite en formato dd/mm/aaaa.',
        ),
        'prioridad': Parametro(
          TipoParametro.texto,
          'Prioridad baja, media o alta.',
          opcional: true,
          valoresPermitidos: ['baja', 'media', 'alta'],
        ),
        'descripcion': Parametro(
          TipoParametro.texto,
          'Descripción opcional de la tarea.',
          opcional: true,
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final titulo = argumentos['titulo']?.toString().trim() ?? '';
    final errorTitulo = Validadores.titulo(titulo);

    if (errorTitulo != null) {
      return AccionInvalida(errorTitulo);
    }

    final textoFecha =
        argumentos['fecha_limite']?.toString().trim() ?? '';

    final fecha = leerFecha(textoFecha);

    if (fecha == null) {
      return const AccionInvalida(
        'falta una fecha límite válida en formato dd/mm/aaaa. Pregunta al usuario.',
      );
    }

    final errorFecha = Validadores.fechaLimite(
      fecha,
      hoy: _ahora(),
    );

    if (errorFecha != null) {
      return AccionInvalida(errorFecha);
    }

    final descripcion =
        argumentos['descripcion']?.toString() ?? '';

    final errorDescripcion = Validadores.descripcion(descripcion);

    if (errorDescripcion != null) {
      return AccionInvalida(errorDescripcion);
    }

    final prioridadTexto =
        argumentos['prioridad']?.toString().trim().toLowerCase() ?? 'media';

    final prioridad = switch (prioridadTexto) {
      'baja' => 1,
      'alta' => 3,
      _ => 2,
    };

    return AccionModificacion(
      descripcion:
          'Crear la tarea «$titulo» con fecha límite ${formatearFecha(fecha)} y prioridad $prioridadTexto.',
      ejecutar: () async {
        final tarea = await _repo.crear(
          titulo: titulo,
          fechaLimite: fecha,
          descripcion: descripcion,
          prioridad: prioridad,
        );

        return 'Tarea creada: ${describir(tarea)}';
      },
    );
  }
}

class CompletarTarea implements HerramientaAgente {
  CompletarTarea(this._repo);

  final RepositorioTareas _repo;

  @override
  String get nombre => 'completar_tarea';

  @override
  String get descripcion =>
      'Marca como completada una tarea identificada por su id. Si no conoces el id, utiliza buscar_tareas primero. Requiere confirmación.';

  @override
  Map<String, Parametro> get parametros => const {
        'id': Parametro(
          TipoParametro.entero,
          'Identificador numérico de la tarea.',
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final (tarea, motivo) = await _tareaPorId(
      _repo,
      argumentos['id'],
    );

    if (tarea == null) {
      return AccionInvalida(motivo!);
    }

    if (tarea.completada) {
      return const AccionInvalida(
        'la tarea ya está completada.',
      );
    }

    return AccionModificacion(
      descripcion: 'Marcar como completada la tarea ${describir(tarea)}.',
      ejecutar: () async {
        final actualizada = tarea.copyWith(completada: true);
        await _repo.actualizar(actualizada);

        return 'Tarea completada: ${describir(actualizada)}';
      },
    );
  }
}

class ReprogramarTarea implements HerramientaAgente {
  ReprogramarTarea(this._repo, this._ahora);

  final RepositorioTareas _repo;
  final DateTime Function() _ahora;

  @override
  String get nombre => 'reprogramar_tarea';

  @override
  String get descripcion =>
      'Cambia la fecha límite de una tarea pendiente. Utiliza buscar_tareas si necesitas conocer su id. Requiere confirmación.';

  @override
  Map<String, Parametro> get parametros => const {
        'id': Parametro(
          TipoParametro.entero,
          'Identificador numérico de la tarea.',
        ),
        'nueva_fecha': Parametro(
          TipoParametro.texto,
          'Nueva fecha límite en formato dd/mm/aaaa.',
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final (tarea, motivo) = await _tareaPorId(
      _repo,
      argumentos['id'],
    );

    if (tarea == null) {
      return AccionInvalida(motivo!);
    }

    if (tarea.completada) {
      return const AccionInvalida(
        'no se puede reprogramar una tarea que ya está completada.',
      );
    }

    final textoFecha =
        argumentos['nueva_fecha']?.toString().trim() ?? '';

    final nuevaFecha = leerFecha(textoFecha);

    if (nuevaFecha == null) {
      return const AccionInvalida(
        'la nueva fecha no es válida. Utiliza el formato dd/mm/aaaa.',
      );
    }

    final errorFecha = Validadores.fechaLimite(
      nuevaFecha,
      hoy: _ahora(),
    );

    if (errorFecha != null) {
      return AccionInvalida(errorFecha);
    }

    if (soloFecha(nuevaFecha) == soloFecha(tarea.fechaLimite)) {
      return const AccionInvalida(
        'la nueva fecha es igual a la fecha límite actual.',
      );
    }

    return AccionModificacion(
      descripcion:
          'Reprogramar «${tarea.titulo}» del ${formatearFecha(tarea.fechaLimite)} al ${formatearFecha(nuevaFecha)}.',
      ejecutar: () async {
        final actualizada = tarea.copyWith(
          fechaLimite: nuevaFecha,
        );

        await _repo.actualizar(actualizada);

        return 'Tarea reprogramada: ${describir(actualizada)}';
      },
    );
  }
}

class EliminarTarea implements HerramientaAgente {
  EliminarTarea(this._repo);

  final RepositorioTareas _repo;

  @override
  String get nombre => 'eliminar_tarea';

  @override
  String get descripcion =>
      'Elimina UNA sola tarea identificada por su id. Es una acción irreversible. Utiliza buscar_tareas si necesitas localizarla y solicita confirmación destacada antes de eliminar.';

  @override
  Map<String, Parametro> get parametros => const {
        'id': Parametro(
          TipoParametro.entero,
          'Identificador numérico de la tarea.',
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final (tarea, motivo) = await _tareaPorId(
      _repo,
      argumentos['id'],
    );

    if (tarea == null) {
      return AccionInvalida(motivo!);
    }

    return AccionModificacion(
      descripcion:
          'ELIMINAR la tarea «${tarea.titulo}» (#${tarea.id}). Esta acción no se puede deshacer.',
      irreversible: true,
      ejecutar: () async {
        await _repo.eliminar(tarea.id);

        return 'Tarea #${tarea.id} «${tarea.titulo}» eliminada.';
      },
    );
  }
}
