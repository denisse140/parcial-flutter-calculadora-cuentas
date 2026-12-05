import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

import 'dividir_cuenta_tool.dart';

const String instruccionSistema = '''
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
''';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const int maxIteraciones = 5;

  final TextEditingController _entrada = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<Content> _historial = [];
  final List<_Mensaje> _mensajes = [];
  bool _procesando = false;

  // Se crea de forma perezosa: para cuando se envía el primer mensaje,
  // Firebase ya está inicializado.
  late final GenerativeModel _modelo = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
    systemInstruction: Content.text(instruccionSistema),
    tools: [Tool.functionDeclarations([dividirCuentaDeclaration])],
  );

  @override
  void initState() {
    super.initState();
    _mensajes.add(const _Mensaje(
      _TipoMensaje.asistente,
      '¡Hola! Puedo dividir una cuenta entre varias personas y añadirle '
      'propina. Por ejemplo: «Divide una cuenta de \$84 entre 4 personas y '
      'añade 10 % de propina».',
    ));
  }

  @override
  void dispose() {
    _entrada.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final texto = _entrada.text.trim();
    if (texto.isEmpty || _procesando) return; // Evita envíos repetidos.

    setState(() {
      _procesando = true;
      _mensajes.add(_Mensaje.usuario(texto));
    });
    _entrada.clear();
    _historial.add(Content.text(texto));

    try {
      for (var iteracion = 0; iteracion < maxIteraciones; iteracion++) {
        final respuesta = await _modelo.generateContent(_historial);
        if (respuesta.candidates.isEmpty) {
          throw StateError('El modelo no devolvió candidatos.');
        }
        
        _historial.add(respuesta.candidates.first.content);

        if (respuesta.functionCalls.isEmpty) {
          _agregar(_Mensaje.asistente(respuesta.text ?? ''));
          return;
        }

        final resultados = <FunctionResponse>[];
        for (final llamada in respuesta.functionCalls) {
          _agregar(_Mensaje.tarjetaHerramienta(
            llamada.name,
            jsonEncode(llamada.args),
          ));
          final resultado = await _ejecutarHerramienta(llamada);
          _agregar(_Mensaje.resultadoHerramienta(jsonEncode(resultado)));
          resultados.add(FunctionResponse(llamada.name, resultado));
        }
        _historial.add(Content.functionResponses(resultados));
      }
      _agregar(_Mensaje.asistente(
        'Se alcanzó el máximo de $maxIteraciones iteraciones del bucle '
        'sin una respuesta final.',
      ));
    } catch (e) {
      _agregar(_Mensaje.error(
        'No se pudo completar la consulta. Revisa tu conexión e inténtalo de '
        'nuevo. Detalle: $e',
      ));
    } finally {
      _procesando = false;
    }
  }

  Future<Map<String, Object?>> _ejecutarHerramienta(
      FunctionCall llamada) async {
    if (llamada.name != nombreHerramienta) {
      return {
        'error': 'La herramienta «${llamada.name}» no existe. '
            'La única disponible es dividir_cuenta.',
      };
    }
    try {
      return dividirCuenta(llamada.args);
    } catch (e) {
      return {'error': 'Error inesperado al ejecutar dividir_cuenta: $e'};
    }
  }

  void _agregar(_Mensaje mensaje) {
    setState(() => _mensajes.add(mensaje));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Calculadora de cuentas')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _mensajes.length,
              itemBuilder: (_, i) => _Burbuja(mensaje: _mensajes[i]),
            ),
          ),
          if (_procesando)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('El asistente está respondiendo…'),
                ],
              ),
            ),
          _campoEntrada(),
        ],
      ),
    );
  }

  Widget _campoEntrada() {
    return SafeArea(
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _entrada,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _enviar(),
              decoration: const InputDecoration(
                hintText: 'Escribe tu pedido…',
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          IconButton(
            onPressed: _procesando ? null : _enviar,
            icon: const Icon(Icons.send),
            tooltip: 'Enviar',
          ),
        ],
      ),
    );
  }
}

enum _TipoMensaje { usuario, asistente, herramienta, resultado, error }

class _Mensaje {
  final _TipoMensaje tipo;
  final String texto;

  const _Mensaje(this.tipo, this.texto);

  factory _Mensaje.usuario(String t) => _Mensaje(_TipoMensaje.usuario, t);
  factory _Mensaje.asistente(String t) => _Mensaje(_TipoMensaje.asistente, t);
  factory _Mensaje.error(String t) => _Mensaje(_TipoMensaje.error, t);

  factory _Mensaje.tarjetaHerramienta(String nombre, String argumentos) =>
      _Mensaje(
        _TipoMensaje.herramienta,
        'Herramienta: $nombre\nArgumentos: $argumentos',
      );

  factory _Mensaje.resultadoHerramienta(String resultado) => _Mensaje(
        _TipoMensaje.resultado,
        'Resultado de la herramienta:\n$resultado',
      );
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.mensaje});

  final _Mensaje mensaje;

  @override
  Widget build(BuildContext context) {
    final esUsuario = mensaje.tipo == _TipoMensaje.usuario;
    final esTrazabilidad = mensaje.tipo == _TipoMensaje.herramienta ||
        mensaje.tipo == _TipoMensaje.resultado;

    final fondo = switch (mensaje.tipo) {
      _TipoMensaje.usuario => Colors.teal,
      _TipoMensaje.asistente => Colors.white,
      _TipoMensaje.herramienta => const Color(0xFFE0F2F1),
      _TipoMensaje.resultado => const Color(0xFFE8F5E9),
      _TipoMensaje.error => const Color(0xFFFFEBEE),
    };

    return Align(
      alignment: esUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(12),
          border: esTrazabilidad
              ? Border.all(color: Colors.teal.withValues(alpha: 0.4))
              : null,
        ),
        child: SelectableText(
          mensaje.texto,
          style: TextStyle(
            color: esUsuario ? Colors.white : Colors.black87,
            fontSize: 14,
            fontFamily: esTrazabilidad ? 'monospace' : null,
          ),
        ),
      ),
    );
  }
}