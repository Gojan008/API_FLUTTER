class ProductoEntity {
  final int idProducto;
  final int? idCategoria;
  final String nombreCategoria;
  final String tipoProducto;   // Fresca | Congelada
  final String presentacion;
  final String unidadMedida;   // kg | bolsa
  final double? pesoUnidadKg;
  final double precioCompra;
  final double precioVentaDetal;
  final double precioVentaMayorista;
  final double stockMinimo;
  final bool estado;

  const ProductoEntity({
    required this.idProducto,
    this.idCategoria,
    required this.nombreCategoria,
    required this.tipoProducto,
    required this.presentacion,
    required this.unidadMedida,
    this.pesoUnidadKg,
    required this.precioCompra,
    required this.precioVentaDetal,
    required this.precioVentaMayorista,
    required this.stockMinimo,
    required this.estado,
  });

  String get descripcion => '$nombreCategoria — $tipoProducto ($presentacion)';
}

class StockProductoEntity {
  final int idProducto;
  final String nombreCategoria;
  final String tipoProducto;
  final String presentacion;
  final String unidadMedida;
  final double stockVendible;
  final double stockVencido;
  final double stockMinimo;
  final bool stockBajo;

  const StockProductoEntity({
    required this.idProducto,
    required this.nombreCategoria,
    required this.tipoProducto,
    required this.presentacion,
    required this.unidadMedida,
    required this.stockVendible,
    required this.stockVencido,
    required this.stockMinimo,
    required this.stockBajo,
  });
}
