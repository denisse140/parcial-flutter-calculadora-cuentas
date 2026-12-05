# Calculadora de cuentas — Parcial Flutter (Firebase AI Logic)

Micro app Flutter de una sola pantalla de chat con un asistente de Gemini a
través de **Firebase AI Logic** (paquete `firebase_ai`). El asistente decide
cuándo usar la herramienta `dividir_cuenta`, el código de la app la ejecuta y
valida, y el modelo redacta la respuesta final con ese resultado.

- Modelo: `gemini-3.5-flash-lite` (declarado en `lib/chat_screen.dart`;
  cámbielo ahí si su proyecto de Firebase AI Logic usa otro modelo
  disponible).

- La herramienta solo calcula: la app no guarda ni modifica datos, por eso no
  requiere confirmación humana (Aprobar/Rechazar).

- No hay clave de Gemini en este proyecto: las llamadas pasan por Firebase AI
  Logic, que conserva la credencial. `lib/firebase_options.dart` (generado con
  FlutterFire) contiene la configuración pública de la app Firebase, no una
  clave de Gemini.

## Estructura

```
lib/
  main.dart                 # Inicializa Firebase y App Check (modo debug)
  chat_screen.dart          # Pantalla de chat, modelo y bucle agéntico
  dividir_cuenta_tool.dart  # FunctionDeclaration, validación y cálculo
```

## Instrucciones del sistema (las que usa la app)

```
Eres el asistente de una calculadora de cuentas dentro de una app Flutter.
Responde en español neutro, breve y claro.

Tienes una única herramienta: dividir_cuenta(total, personas, porcentaje_propina).
La ejecuta el código de la app, no tú. Solo calcula: no guarda ni modifica datos.

Reglas:
1. Si el usuario pide dividir o repartir una cuenta y falta algún dato (total,
   personas o porcentaje de propina), pídelo amablemente; no llames a la
   herramienta con datos incompletos.

2. Cuando tengas los tres datos, llama a dividir_cuenta. No calcules los montos
   por tu cuenta ni inventes resultados.

3. Usa únicamente los valores devueltos por la herramienta (propina,
   total_con_propina y monto_por_persona, en USD) para redactar la respuesta
   final.

4. Si la herramienta devuelve un error, explica al usuario el problema con esas
   palabras; no calcules tú un resultado correctivo.

5. Para saludos, preguntas generales o cualquier pedido que no implique dividir
   una cuenta, responde sin usar la herramienta.

6. No pidas confirmación al usuario: la herramienta solo calcula y no modifica
   datos.
```

## Herramienta `dividir_cuenta`

- **Nombre:** `dividir_cuenta` (forma verbo_objeto).

- **Descripción de la declaración:** «Divide una cuenta en dólares
  estadounidenses entre varias personas y añade un porcentaje de propina. Úsala
  cuando el usuario pida dividir, repartir o calcular cuánto paga cada persona
  de una cuenta, con o sin propina. No la uses para saludos, preguntas
  generales ni pedidos que no impliquen dividir una cuenta.»

- **Parámetros:**
  - `total` (número): total de la cuenta en USD; debe ser mayor que cero.
  - `personas` (entero): debe ser mayor que cero.
  - `porcentaje_propina` (número): entre 0 y 100, inclusive.

- **Ejecución:** `dividirCuenta()` en `lib/dividir_cuenta_tool.dart` valida
  cada argumento antes de calcular y devuelve el resultado (o un error
  comprensible). El resultado vuelve al modelo con `Content.functionResponses`;
  el bucle de `lib/chat_screen.dart` tiene un máximo de 5 iteraciones.

## Configuración y ejecución

1. Instale Flutter y Android Studio (o use Chrome). Este proyecto se ejecuta
   en Android o web; `firebase_ai` no incluye Windows de escritorio.

2. Cree el proyecto y copie estos archivos dentro de él:
   `flutter create --project-name parcial_flutter_gabriela --platforms=android,web .`

3. En la consola de Firebase (console.firebase.google.com): cree un proyecto,
   entre a **AI Services > AI Logic > Get started** y elija **Gemini Developer
   API** (capa gratuita). El flujo habilita las APIs necesarias y aplica App
   Check.

4. Genere la configuración de la app:
   `dart pub global activate flutterfire_cli` y luego `flutterfire configure`
   (crea `lib/firebase_options.dart`).

5. `flutter pub get` y `flutter analyze`.

6. `flutter run` (emulador o dispositivo Android, o Chrome).

7. Primera ejecución: copie el token de depuración de App Check desde los
   registros de la app y regístrelo en **Consola > Security > App Check >
   Manage debug tokens**; luego haga hot restart.

## Uso de IA durante el desarrollo

Durante el desarrollo usé un asistente de IA como apoyo. A continuación indico
qué se generó o sugirió con IA y qué revisé, corregí o descarté:

- **Generado o sugerido con IA:** borrador inicial de `lib/chat_screen.dart`
  (pantalla de chat y bucle agéntico), de `lib/dividir_cuenta_tool.dart`
  (declaración, validación y cálculo) y de este README, con la documentación
  oficial de Firebase AI Logic como referencia.

- **Revisado o corregido por mí con apoyo de IA:** seguí las indicaciones del
  asistente para configurar y probar la app en mi equipo. Durante este proceso
  corregí lo siguiente: (1) el modelo inicial `gemini-2.5-flash` dejó de estar
  disponible para proyectos nuevos, así que lo cambié a `gemini-3.5-flash-lite`
  tras verificarlo en la documentación oficial de Firebase AI Logic;
  (2) registré el token de depuración de App Check en la consola de Firebase
  (Security > App Check > Manage debug tokens) para corregir el error 403
  «App attestation failed»; (3) reconstruí la estructura del proyecto con
  `flutter create` (carpetas `android/` y `web/`) conservando el código
  existente; (4) configuré FlutterFire indicando explícitamente el proyecto
  `parcial-calculadora-cuentas` y el paquete
  `com.example.parcial_flutter_gabriela`; y (5) probé los 7 casos de uso en un
  teléfono Samsung real (cálculo correcto, saludo sin herramienta, errores de
  validación y pregunta por datos faltantes), verificando que la app no se
  cierra ante errores.
  
- **Descartado o reemplazado con apoyo de IA:** reemplacé el modelo inicial
  `gemini-2.5-flash` por el error de disponibilidad que devolvió el servicio.
  Eliminé la prueba de contador de la plantilla (`test/widget_test.dart`),
  porque no correspondía a esta pantalla de chat. No utilicé Windows de
  escritorio como destino de ejecución: probé la app en Android.