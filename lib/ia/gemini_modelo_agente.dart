
import 'package:firebase_ai/firebase_ai.dart';

import '../agente/herramienta.dart';
import '../agente/mensajes.dart';
import '../agente/modelo_agente.dart';

/// Conexión con Gemini mediante Firebase AI Logic.
class GeminiModeloAgente implements ModeloAgente {
  GeminiModeloAgente({required this.nombreModelo, FirebaseAI? ai})
      : _ai = ai ?? FirebaseAI.googleAI();

  final String nombreModelo;
  final FirebaseAI _ai;

  @override
  Future<MensajeModelo> responder(
    List<MensajeAgente> historial,
    List<HerramientaAgente> herramientas,
  ) async {
    final modelo = _ai.generativeModel(
      model: nombreModelo,
      systemInstruction: Content.system(instruccionesDelSistema),
      tools: herramientas.isEmpty
          ? null
          : [
              Tool.functionDeclarations(
                herramientas.map(declaracionGemini).toList(),
              ),
            ],
    );

    final respuesta = await modelo.generateContent(historial.map(_aContent));
    final candidato = respuesta.candidates.firstOrNull;

    if (candidato == null) {
      throw const AgenteException(
        'El modelo no respondió. La solicitud pudo ser bloqueada por seguridad.',
      );
    }

    return MensajeModelo(
      texto: respuesta.text,
      llamadas: [
        for (final c in respuesta.functionCalls)
          LlamadaHerramienta(c.name, c.args, id: c.id),
      ],
      original: candidato.content,
    );
  }

  Content _aContent(MensajeAgente mensaje) => switch (mensaje) {
        MensajeUsuario(:final texto) => Content.text(texto),
        MensajeModelo(original: final Content c) => c,
        MensajeModelo(:final texto, :final llamadas) => Content.model([
            if (texto != null) TextPart(texto),
            for (final l in llamadas)
              FunctionCall(l.nombre, l.argumentos, id: l.id),
          ]),
        MensajeResultados(:final resultados) => Content.functionResponses([
            for (final r in resultados)
              FunctionResponse(
                r.nombre,
                {'resultado': r.resultado},
                id: r.id,
              ),
          ]),
      };
}

/// Convierte las herramientas del agente al formato de Gemini.
FunctionDeclaration declaracionGemini(HerramientaAgente h) =>
    FunctionDeclaration(
      h.nombre,
      h.descripcion,
      parameters: {
        if (h.parametros.isEmpty)
          'motivo': Schema.string(
            description: 'Opcional: para qué se necesita.',
          ),
        for (final MapEntry(key: nombre, value: p) in h.parametros.entries)
          nombre: switch (p) {
            Parametro(valoresPermitidos: final List<String> valores) =>
              Schema.enumString(
                enumValues: valores,
                description: p.descripcion,
              ),
            Parametro(tipo: TipoParametro.entero) =>
              Schema.integer(description: p.descripcion),
            Parametro(tipo: TipoParametro.decimal) =>
              Schema.number(description: p.descripcion),
            Parametro() => Schema.string(description: p.descripcion),
          },
      },
      optionalParameters: [
        if (h.parametros.isEmpty) 'motivo',
        for (final MapEntry(key: nombre, value: p) in h.parametros.entries)
          if (p.opcional) nombre,
      ],
    );

/// Instrucciones del asistente de registro de gastos.
const instruccionesDelSistema = '''
Eres el asistente de una aplicación de registro de gastos.
Responde siempre en español, de forma breve, clara y amable.

Funcionamiento:
- Tu función es ayudar al usuario a registrar y consultar sus gastos.
- Usa la herramienta agregar_gasto únicamente cuando el usuario solicite registrar un gasto.
- Para registrar un gasto necesitas descripción, monto y categoría.
- Si falta algún dato, pregunta al usuario antes de llamar a la herramienta.
- El monto debe ser un número positivo.
- Las categorías permitidas son: alimentacion, transporte, estudio, salud, servicios y otros.
- No inventes datos que el usuario no haya proporcionado.
- Después de solicitar el registro, espera el resultado de la herramienta.
- Explica el resultado de forma sencilla.

Límites:
- Registrar un gasto modifica los datos y requiere confirmación del usuario.
- Nunca afirmes que un gasto fue registrado si el usuario rechazó la confirmación o la herramienta devolvió un error.
- Si el usuario rechaza la confirmación, informa que no se realizó ningún cambio.
- Si el usuario pregunta algo general o saluda, responde normalmente sin llamar a ninguna herramienta.
- No inventes herramientas ni afirmes que realizaste acciones que no se ejecutaron.
''';
