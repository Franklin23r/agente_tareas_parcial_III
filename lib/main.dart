
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'agente/modelo_agente.dart';
import 'app.dart';
import 'datos/repositorio_memoria.dart';
import 'dominio/fechas.dart';
import 'estado/providers.dart';
import 'firebase_options.dart';
import 'ia/gemini_modelo_agente.dart';
import 'ia/modelo_simulado.dart';

/// Modo del agente:
/// flutter run                                   -> simulado
/// flutter run --dart-define=AGENTE=gemini       -> Gemini

const modo = String.fromEnvironment(
  'AGENTE',
  defaultValue: 'simulado',
);

/// Modelo de Gemini Flash-Lite
const nombreModelo = String.fromEnvironment(
  'GEMINI_MODEL',
  defaultValue: 'gemini-3.5-flash-lite',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final ModeloAgente modelo;

  if (modo == 'gemini') {
    // Inicializar Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Activar Firebase App Check para Chrome
    await FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaEnterpriseProvider('6LdpdD4uAAAAAH2F8dRWsgtKKMLrvrNlzazbOLz0'),
    );

    // Inicializar el agente Gemini
    modelo = GeminiModeloAgente(
      nombreModelo: nombreModelo,
    );
  } else {
    modelo = ModeloSimulado();
  }

  // Repositorio de tareas
  final repositorio = RepositorioMemoria(
    tareasDeEjemplo(soloFecha(DateTime.now())),
  );

  // Iniciar aplicación
  runApp(
    ProviderScope(
      overrides: [
        repositorioProvider.overrideWithValue(repositorio),
        modeloAgenteProvider.overrideWithValue(modelo),
        modoAgenteProvider.overrideWithValue(modo),
      ],
      child: const AgenteTareasApp(),
    ),
  );
}
