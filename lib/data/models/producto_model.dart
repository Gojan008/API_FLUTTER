import '../../domain/entities/producto_entity.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;

class ProductoModel extends ProductoEntity {
  const ProductoModel({
    required super.idProducto,
    super.idCategoria,
    required super.nombreCategoria,
    required super.tipoProducto,
    required super.presentacion,
    required super.unidadMedida,
    super.pesoUnidadKg,
    required super.precioCompra,
    required super.precioVentaDetal,
    required super.precioVentaMayorista,
    required super.stockMinimo,
    required super.estado,
  });

  factory ProductoModel.fromJson(Map<String, dynamic> j) => ProductoModel(
        idProducto:            j['id_producto'] as int,
        idCategoria:           j['id_categoria'] as int?,
        nombreCategoria:       j['nombre_categoria'] as String? ?? '',
        tipoProducto:          j['tipo_producto'] as String,
        presentacion:          j['presentacion'] as String,
        unidadMedida:          j['unidad_medida'] as String,
        pesoUnidadKg:          j['peso_unidad_kg'] != null ? _d(j['peso_unidad_kg']) : null,
        precioCompra:          _d(j['precio_compra']),
        precioVentaDetal:      _d(j['precio_venta_detal']),
        precioVentaMayorista:  _d(j['precio_venta_mayorista']),
        stockMinimo:           _d(j['stock_minimo']),
        estado:                j['estado'] as bool? ?? true,
      );
}

class StockProductoModel extends StockProductoEntity {
  const StockProductoModel({
    required super.idProducto,
    required super.nombreCategoria,
    required super.tipoProducto,
    required super.presentacion,
    required super.unidadMedida,
    required super.stockVendible,
    required super.stockVencido,
    required super.stockMinimo,
    required super.stockBajo,
  });

  factory StockProductoModel.fromJson(Map<String, dynamic> j) => StockProductoModel(
        idProducto:      j['id_producto'] as int,
        nombreCategoria: j['nombre_categoria'] as String? ?? '',
        tipoProducto:    j['tipo_producto'] as String? ?? '',
        presentacion:    j['presentacion'] as String? ?? '',
        unidadMedida:    j['unidad_medida'] as String? ?? '',
        stockVendible:   _d(j['stock_vendible']),
        stockVencido:    _d(j['stock_vencido']),
        stockMinimo:     _d(j['stock_minimo']),
        stockBajo:       j['stock_bajo'] as bool? ?? false,
      );
}
