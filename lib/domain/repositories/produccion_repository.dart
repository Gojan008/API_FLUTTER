import '../entities/produccion_entity.dart';

abstract class ProduccionRepository {
  Future<List<ProduccionEntity>> listar({String busqueda, String? estado});
  Future<ProduccionEntity> detalle(int id);
  Future<ProduccionEntity> iniciar(Map<String, dynamic> datos);
  Future<ProduccionEntity> editar(int id, Map<String, dynamic> datos);
  Future<ProduccionEntity> registrarDetalles(
    int id,
    Map<String, dynamic> datos,
  );
  Future<ProduccionEntity> finalizar(int id, Map<String, dynamic> datos);
  Future<ProduccionEntity> anular(int id);
}
