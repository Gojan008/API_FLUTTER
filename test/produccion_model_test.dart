import 'package:flutter_test/flutter_test.dart';

import 'package:api_rest/data/models/produccion_model.dart';

void main() {
  test(
    'ProduccionModel acepta enteros y cantidades numéricas serializadas',
    () {
      final produccion = ProduccionModel.fromJson({
        'id_produccion': '42',
        'id_lote_origen': '8',
        'fecha_produccion': '2026-12-06T14:00:00.000Z',
        'cantidad_a_procesar': '12.5',
        'estado': 'En proceso',
        'numero_lote': 'LOTE-FRES-008',
        'usuario': 'Operario',
      });

      expect(produccion.idProduccion, 42);
      expect(produccion.idLoteOrigen, 8);
      expect(produccion.cantidadAProcesar, 12.5);
      expect(produccion.detalle, isEmpty);
    },
  );

  test('ProduccionModel reporta campos numéricos mal formados', () {
    expect(
      () => ProduccionModel.fromJson({
        'id_produccion': 42,
        'id_lote_origen': 8,
        'fecha_produccion': '2026-12-06T14:00:00.000Z',
        'cantidad_a_procesar': 'no es un número',
        'estado': 'En proceso',
      }),
      throwsA(isA<FormatException>()),
    );
  });
}
