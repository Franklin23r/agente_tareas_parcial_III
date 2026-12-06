
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'agente/modelo_agente.dart';
import 'app.dart';
import 'datos/repositorio_memoria_gastos.dart';
import 'estado/providers.dart';
import 'firebase_options.dart';
import 'ia/gemini_modelo_agente.dart';
import 'ia/modelo_simulado.dart';

/// Modo del agente: simulado o Gemini.
const modo = String.fromEnvironment(
  'AGENTE',
  defaultValue: 'simulado',
);

/// Modelo de Gemini Flash-Lite.
const nombreModelo = String.fromEnvironment(
  'GEMINI_MODEL',
  defaultValue: 'gemini-3.5-flash-lite',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final ModeloAgente modelo;

  if (modo == 'gemini') {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaEnterpriseProvider(
        '6LdpdD4uAAAAAH2F8dRWsgtKKMLrvrNlzazbOLz0',
      ),
    );

    modelo = GeminiModeloAgente(
      nombreModelo: nombreModelo,
    );
  } else {
    modelo = ModeloSimulado();
  }

  // Repositorio en memoria para los gastos.
  final repositorio = RepositorioMemoriaGastos();

  runApp(
    ProviderScope(
      overrides: [
        repositorioGastosProvider.overrideWithValue(repositorio),
        modeloAgenteProvider.overrideWithValue(modelo),
        modoAgenteProvider.overrideWithValue(modo),
      ],
      child: const AgenteTareasApp(),
    ),
  );
}
