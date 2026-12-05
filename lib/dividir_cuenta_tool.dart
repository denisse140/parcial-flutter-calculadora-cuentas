import 'package:firebase_ai/firebase_ai.dart';

const String nombreHerramienta = 'dividir_cuenta';

// Declaración que se envía a Gemini: nombre, cuándo usarla y parámetros tipados.
final FunctionDeclaration dividirCuentaDeclaration = FunctionDeclaration(
  nombreHerramienta,
  'Divide una cuenta en dólares estadounidenses entre varias personas y añade '
  'un porcentaje de propina. Úsala cuando el usuario pida dividir, repartir o '
  'calcular cuánto paga cada persona de una cuenta, con o sin propina. '
  'No la uses para saludos, preguntas generales ni pedidos que no impliquen '
  'dividir una cuenta.',
  parameters: {
    'total': Schema.number(
      description: 'Total de la cuenta en dólares estadounidenses (USD). '
          'Debe ser un número mayor que cero.',
    ),
    'personas': Schema.integer(
      description: 'Cantidad de personas entre las que se divide la cuenta. '
          'Debe ser un entero mayor que cero.',
    ),
    'porcentaje_propina': Schema.number(
      description: 'Porcentaje de propina a añadir, entre 0 y 100 inclusive. '
          'Usa 0 si el usuario no menciona propina.',
      minimum: 0,
      maximum: 100,
    ),
  },
);

/// Valida los argumentos y realiza la división.
/// Devuelve un mapa con los resultados monetarios (cálculo exacto, redondeado
/// solo al formatear la visualización) o un mapa con la clave 'error' que
/// contiene un mensaje comprensible para que el modelo lo explique al usuario.
/// No guarda ni modifica ningún dato: es solo un cálculo.
Map<String, Object?> dividirCuenta(Map<String, Object?> argumentos) {
  final totalBruto = argumentos['total'];
  final personasBruto = argumentos['personas'];
  final propinaBruto = argumentos['porcentaje_propina'];

  if (totalBruto == null || personasBruto == null || propinaBruto == null) {
    return const {
      'error': 'Faltan datos obligatorios: se requieren total, personas y '
          'porcentaje_propina.',
    };
  }

  final total = leerNumero(totalBruto);
  if (total == null) {
    return {
      'error': 'El argumento total debe ser un número. '
          'Valor recibido: $totalBruto.',
    };
  }
  if (total <= 0) {
    return {
      'error': 'El total debe ser mayor que cero. '
          'Valor recibido: $totalBruto.',
    };
  }

  final personas = leerEntero(personasBruto);
  if (personas == null) {
    return {
      'error': 'El argumento personas debe ser un entero. '
          'Valor recibido: $personasBruto.',
    };
  }
  if (personas <= 0) {
    return {
      'error': 'Debe haber al menos una persona. '
          'Valor recibido: $personasBruto.',
    };
  }

  final porcentaje = leerNumero(propinaBruto);
  if (porcentaje == null) {
    return {
      'error': 'El argumento porcentaje_propina debe ser un número. '
          'Valor recibido: $propinaBruto.',
    };
  }
  if (porcentaje < 0 || porcentaje > 100) {
    return {
      'error': 'El porcentaje de propina debe estar entre 0 y 100. '
          'Valor recibido: $propinaBruto.',
    };
  }

  final propina = total * porcentaje / 100;
  final totalConPropina = total + propina;
  final porPersona = totalConPropina / personas;

  return {
    'moneda': 'USD',
    'propina': aDosDecimales(propina.toDouble()),
    'total_con_propina': aDosDecimales(totalConPropina.toDouble()),
    'monto_por_persona': aDosDecimales(porPersona.toDouble()),
  };
}

num? leerNumero(Object? bruto) {
  if (bruto is num) return bruto.isFinite ? bruto : null;
  if (bruto is String) {
    final valor = num.tryParse(bruto);
    if (valor != null && valor.isFinite) return valor;
  }
  return null;
}

int? leerEntero(Object? bruto) {
  final valor = leerNumero(bruto);
  if (valor == null) return null;
  return valor == valor.roundToDouble() ? valor.toInt() : null;
}

// El redondeo ocurre solo aquí, al formatear el resultado monetario.
String aDosDecimales(double valor) => valor.toStringAsFixed(2);