
import 'herramienta.dart';
import '../dominio/repositorio_gastos.dart';

/// Devuelve las herramientas disponibles para el registro de gastos.
List<HerramientaAgente> herramientasDeGastos(
  RepositorioGastos repositorio,
) {
  return [
    AgregarGasto(repositorio),
  ];
}

/// Registra un gasto después de validar sus datos y recibir aprobación.
class AgregarGasto implements HerramientaAgente {
  AgregarGasto(this.repositorio);

  final RepositorioGastos repositorio;

  static const categorias = [
    'alimentacion',
    'transporte',
    'estudio',
    'salud',
    'servicios',
    'otros',
  ];

  @override
  String get nombre => 'agregar_gasto';

  @override
  String get descripcion =>
      'Registra un gasto cuando el usuario solicite guardar o agregar '
      'un gasto. Utilízala únicamente cuando tengas descripción, monto '
      'y categoría. Requiere aprobación del usuario antes de guardar.';

  @override
  Map<String, Parametro> get parametros => {
        'descripcion': const Parametro(
          TipoParametro.texto,
          'Descripción breve del gasto.',
        ),
        'monto': const Parametro(
          TipoParametro.decimal,
          'Monto positivo del gasto. Puede incluir decimales.',
        ),
        'categoria': const Parametro(
          TipoParametro.texto,
          'Categoría del gasto.',
          valoresPermitidos: categorias,
        ),
      };

  @override
  Future<AccionPreparada> preparar(
    Map<String, Object?> argumentos,
  ) async {
    final descripcionRaw = argumentos['descripcion'];
    final montoRaw = argumentos['monto'];
    final categoriaRaw = argumentos['categoria'];

    if (descripcionRaw is! String || descripcionRaw.trim().isEmpty) {
      return const AccionInvalida(
        'La descripción del gasto es obligatoria.',
      );
    }

    final descripcion = descripcionRaw.trim();

    if (descripcion.length > 120) {
      return const AccionInvalida(
        'La descripción no puede superar 120 caracteres.',
      );
    }

    if (montoRaw is! num ||
        !montoRaw.isFinite ||
        montoRaw <= 0) {
      return const AccionInvalida(
        'El monto debe ser un número positivo.',
      );
    }

    if (categoriaRaw is! String) {
      return const AccionInvalida(
        'Debes indicar una categoría válida.',
      );
    }

    final categoria = categoriaRaw.trim().toLowerCase();

    if (!categorias.contains(categoria)) {
      return AccionInvalida(
        'Categoría no válida. Usa: ${categorias.join(', ')}.',
      );
    }

    final monto = montoRaw.toDouble();

    return AccionModificacion(
      descripcion:
          'Registrar gasto: $descripcion — \$${monto.toStringAsFixed(2)} '
          '($categoria)',
      ejecutar: () async {
        final gasto = await repositorio.agregar(
          descripcion: descripcion,
          monto: monto,
          categoria: categoria,
        );

        return 'Gasto #${gasto.id} registrado correctamente: '
            '${gasto.descripcion}, \$${gasto.monto.toStringAsFixed(2)}, '
            'categoría ${gasto.categoria}.';
      },
    );
  }
}
