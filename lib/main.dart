import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'chat_screen.dart';
// Archivo generado con el comando: flutterfire configure
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // La consola de Firebase aplica App Check a Firebase AI Logic. En compilaciones
  // de depuración se activa el proveedor de pruebas y se registra en la consola
  // (Security > App Check > Manage debug tokens) el token que aparece en los
  // registros de la app la primera vez que se ejecuta.
  if (kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: const AndroidDebugProvider(),
      providerWeb: WebDebugProvider(),
    );
  }

  runApp(const CalculadoraCuentasApp());
}

class CalculadoraCuentasApp extends StatelessWidget {
  const CalculadoraCuentasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculadora de cuentas',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const ChatScreen(),
    );
  }
}