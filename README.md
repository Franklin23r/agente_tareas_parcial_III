# Registro de gastos — Parcial III

## Descripción

Aplicación web desarrollada con Flutter y Dart que permite registrar gastos personales mediante un asistente conversacional conectado a Gemini usando Firebase AI Logic.

El usuario puede solicitar el registro de un gasto utilizando lenguaje natural. El asistente identifica la descripción, el monto y la categoría, y solicita autorización antes de guardar la información.

La aplicación utiliza una herramienta declarada llamada `agregar_gasto`. Los argumentos se validan antes de ejecutar cualquier modificación.

## Tecnologías utilizadas

- Flutter y Dart.
- Firebase Core.
- Firebase AI Logic (`firebase_ai`).
- Firebase App Check.
- Riverpod para la gestión del estado.
- Gemini: modelo predeterminado `gemini-3.5-flash-lite`.

## Funcionalidades

- Conversar con un asistente de gastos.
- Registrar gastos mediante lenguaje natural.
- Identificar descripción, monto y categoría.
- Validar los datos antes de guardar.
- Solicitar aprobación humana antes de registrar un gasto.
- Rechazar operaciones sin realizar cambios.
- Mostrar las herramientas utilizadas, sus argumentos y resultados.
- Consultar los gastos registrados durante la sesión.
- Ejecutar un modo simulado sin conexión a Gemini.

## Herramienta declarada

| Herramienta | Parámetros | Función |
|---|---|---|
| `agregar_gasto` | `descripcion`, `monto`, `categoria` | Preparar y registrar un gasto con autorización del usuario. |

### Categorías disponibles

- `alimentacion`
- `transporte`
- `estudio`
- `salud`
- `servicios`
- `otros`

### Validaciones

- La descripción es obligatoria.
- La descripción no puede superar 120 caracteres.
- El monto debe ser numérico y positivo.
- La categoría debe pertenecer a las opciones permitidas.
- Las modificaciones requieren aprobación del usuario.
- Si el usuario rechaza la operación, el gasto no se guarda.

## Funcionamiento del agente

1. El usuario envía una solicitud en lenguaje natural.
2. Gemini analiza la solicitud.
3. Si necesita registrar un gasto, solicita utilizar `agregar_gasto`.
4. La aplicación recibe los argumentos.
5. La aplicación valida la descripción, el monto y la categoría.
6. Si los datos son válidos, presenta la operación al usuario para su aprobación.
7. Si el usuario aprueba, se registra el gasto.
8. Si el usuario rechaza, no se realiza ningún cambio.
9. La aplicación devuelve el resultado a Gemini mediante `Content.functionResponses`.
10. Gemini genera una respuesta final para el usuario.

El agente utiliza un límite de iteraciones para evitar ciclos indefinidos y contempla errores de herramientas y argumentos inválidos.

## Evidencia visible de las herramientas

La interfaz permite observar:

- Mensaje enviado por el usuario.
- Nombre de la herramienta utilizada.
- Argumentos enviados por el modelo.
- Resultado de la validación.
- Solicitud de aprobación o rechazo.
- Resultado de la operación.
- Respuesta final del asistente.

## Estructura principal del proyecto

```text
lib/
├── agente/
│   ├── agente.dart
│   ├── herramienta.dart
│   ├── herramientas_gastos.dart
│   ├── mensajes.dart
│   └── modelo_agente.dart
├── datos/
│   └── repositorio_memoria_gastos.dart
├── dominio/
│   ├── gasto.dart
│   └── repositorio_gastos.dart
├── estado/
│   └── providers.dart
├── ia/
│   ├── gemini_modelo_agente.dart
│   └── modelo_simulado.dart
├── pantallas/
│   ├── asistente_screen.dart
│   └── tareas_screen.dart
├── app.dart
└── main.dart

test/
├── agente_test.dart
├── declaraciones_gemini_test.dart
├── herramientas_test.dart
├── modelo_simulado_test.dart
└── widget_test.dart
```

## Requisitos para ejecutar

- Flutter instalado.
- Dart compatible con el proyecto.
- Navegador Google Chrome.
- Proyecto Firebase configurado.
- Archivo `firebase_options.dart`.
- Firebase AI Logic y App Check configurados.

## Instalación

Desde la carpeta del proyecto, ejecutar:

```bash
flutter pub get
```

### Ejecutar en modo simulado

```bash
flutter run -d chrome
```

Este modo permite probar el funcionamiento sin conectarse a Gemini.

### Ejecutar con Gemini

```bash
flutter run -d chrome --dart-define=AGENTE=gemini
```

El modelo predeterminado es `gemini-3.5-flash-lite`.

## Pruebas realizadas

Se ejecutaron las siguientes verificaciones:

```bash
flutter analyze
flutter test
```

Resultados obtenidos:

- Análisis estático: sin problemas.
- Pruebas automatizadas: 23 pruebas aprobadas.
- Modo simulado: comprobado.
- Conexión con Gemini: comprobada.
- Registro de un gasto: comprobado.
- Aprobación de una modificación: comprobada.
- Rechazo de una modificación: comprobado.
- Validación de monto negativo: comprobada.
- Conversación sin utilizar herramientas: comprobada.

## Almacenamiento de datos

La aplicación utiliza un repositorio en memoria para almacenar los gastos durante la ejecución. Los datos no se conservan al cerrar o reiniciar la aplicación.

## Seguridad y protección de datos

Las modificaciones requieren aprobación humana antes de ejecutarse.

La conexión con Gemini se realiza mediante Firebase AI Logic. No se incorpora una clave secreta de Gemini directamente en el código fuente.

Firebase App Check se utiliza como mecanismo adicional de protección de la aplicación.

## Uso de inteligencia artificial durante el desarrollo

Se utilizó ChatGPT como herramienta de apoyo para comprender los requisitos, revisar código, resolver errores, organizar la documentación y preparar pruebas.

El código fue revisado, adaptado e implementado en el proyecto. Se realizaron ejecuciones y pruebas para comprobar su funcionamiento.

## Repositorio

[Registro de gastos — Parcial III](https://github.com/Franklin23r/agente_tareas_parcial_III)

---

**Proyecto académico — Parcial III**  
Desarrollado con Flutter, Firebase AI Logic y Gemini.