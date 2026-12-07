// ignore_for_file: use_build_context_synchronously
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../domain/entities/produccion_entity.dart';
import '../../domain/entities/producto_entity.dart';
import '../providers/produccion_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/venta_provider.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════════
// Modelos ligeros para catálogos cargados en pantalla
// ══════════════════════════════════════════════════════════════
class _LoteFresco {
  final int idLote;
  final String numeroLote;
  final double cantidadDisponible;
  final String fechaVencimiento; // yyyy-mm-dd
  final String nombreCategoria;
  final String presentacion;

  const _LoteFresco({
    required this.idLote,
    required this.numeroLote,
    required this.cantidadDisponible,
    required this.fechaVencimiento,
    required this.nombreCategoria,
    required this.presentacion,
  });

  factory _LoteFresco.fromJson(Map<String, dynamic> j) => _LoteFresco(
    idLote: j['id_lote'] as int,
    numeroLote: j['numero_lote'] as String,
    cantidadDisponible: double.tryParse('${j['cantidad_disponible']}') ?? 0,
    fechaVencimiento: (j['fecha_vencimiento'] as String).substring(0, 10),
    nombreCategoria: j['nombre_categoria'] as String? ?? '',
    presentacion: j['presentacion'] as String? ?? '',
  );

  String get etiqueta =>
      '$numeroLote · $nombreCategoria · ${cantidadDisponible.toStringAsFixed(1)} kg'
      ' · vence $fechaVencimiento · $presentacion';
}

class _Ubicacion {
  final int idUbicacion;
  final String nombre;
  const _Ubicacion({required this.idUbicacion, required this.nombre});
  factory _Ubicacion.fromJson(Map<String, dynamic> j) => _Ubicacion(
    idUbicacion: j['id_ubicacion'] as int,
    nombre: j['nombre_ubicacion'] as String,
  );
}

ThemeData _produccionTheme(BuildContext context) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final primary = ForesasModuleColors.produccionPrimary(isDark);
  final onPrimary = isDark ? ForesasColors.fondoOscuro : ForesasColors.blanco;
  final scheme = theme.colorScheme.copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: ForesasModuleColors.produccionSoft(isDark),
    onPrimaryContainer: isDark
        ? ForesasColors.textoPrincipalOscuro
        : ForesasColors.verdeOscuro,
    secondary: ForesasModuleColors.produccionSecondary(isDark),
    secondaryContainer: ForesasModuleColors.produccionSupportBackground(isDark),
    error: ForesasModuleColors.detenido(isDark),
    errorContainer: isDark
        ? const Color(0xFF4A2D34)
        : ForesasColors.rosaFresaContainer,
  );
  return theme.copyWith(
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: theme.filledButtonTheme.style?.copyWith(
        minimumSize: const WidgetStatePropertyAll<Size?>(Size(0, 48)),
        backgroundColor: WidgetStatePropertyAll(primary),
        foregroundColor: WidgetStatePropertyAll(onPrimary),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: theme.outlinedButtonTheme.style?.copyWith(
        foregroundColor: WidgetStatePropertyAll(primary),
        side: WidgetStatePropertyAll<BorderSide?>(BorderSide(color: primary)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: theme.textButtonTheme.style?.copyWith(
        foregroundColor: WidgetStatePropertyAll(primary),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// Pantalla principal
// ══════════════════════════════════════════════════════════════
class ProduccionScreen extends StatefulWidget {
  const ProduccionScreen({super.key});

  @override
  State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProduccionProvider>().cargar();
      context.read<ProductoProvider>().cargarProductos();
    });
  }

  Future<void> _abrirRegistro() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => Theme(
        data: _produccionTheme(context),
        child: FractionallySizedBox(
          widthFactor: 1,
          heightFactor: 0.92,
          child: const _NuevaTab(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canRegistrar = auth.puede('Producción', 'Registrar');
    final productionTheme = _produccionTheme(context);

    return Theme(
      data: productionTheme,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
            debugPrint(
              'ProduccionScreen recibió restricciones sin límites: '
              '$constraints',
            );
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'No se pudo mostrar Producción',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'El panel no recibió un ancho y alto definidos.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () =>
                              context.read<ProduccionProvider>().cargar(),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final compacto =
              constraints.maxWidth < 480 ||
              MediaQuery.sizeOf(context).width < 400;
          return SizedBox.expand(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Órdenes de producción',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (canRegistrar)
                        FilledButton.icon(
                          onPressed: _abrirRegistro,
                          icon: const Icon(Icons.add, size: 19),
                          label: Text(
                            compacto ? 'Registrar' : 'Registrar producción',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onPrimary,
                          ),
                        ),
                    ],
                  ),
                ),
                const Expanded(child: _HistorialTab()),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PESTAÑA 1 — Historial
// ══════════════════════════════════════════════════════════════
class _HistorialTab extends StatefulWidget {
  const _HistorialTab();

  @override
  State<_HistorialTab> createState() => _HistorialTabState();
}

class _HistorialTabState extends State<_HistorialTab> {
  final _searchCtrl = TextEditingController();
  String? _estadoFiltro;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() => context.read<ProduccionProvider>().cargar(
    busqueda: _searchCtrl.text,
    estado: _estadoFiltro,
  );

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProduccionProvider>();
    final buscador = FoSearchBar(
      controller: _searchCtrl,
      hint: 'Buscar lote o usuario…',
      onChanged: (_) => _reload(),
      onClear: () {
        _searchCtrl.clear();
        _reload();
      },
    );
    final filtroEstado = DropdownButtonFormField<String?>(
      initialValue: _estadoFiltro,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Estado'),
      items: const [
        DropdownMenuItem(value: null, child: Text('Todos')),
        DropdownMenuItem(value: 'En proceso', child: Text('En proceso')),
        DropdownMenuItem(value: 'Finalizada', child: Text('Finalizada')),
        DropdownMenuItem(value: 'Anulada', child: Text('Anulada')),
      ],
      onChanged: (v) {
        setState(() => _estadoFiltro = v);
        _reload();
      },
    );

    return Column(
      children: [
        // ── Buscador + filtro ──────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: MediaQuery.sizeOf(context).width < 700
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [buscador, const SizedBox(height: 8), filtroEstado],
                )
              : Row(
                  children: [
                    Expanded(child: buscador),
                    const SizedBox(width: 8),
                    SizedBox(width: 148, child: filtroEstado),
                  ],
                ),
        ),

        // ── Lista ─────────────────────────────────────────
        Expanded(
          child: prov.loading || !prov.hasLoaded
              ? Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount:
                        prov.producciones.length +
                        (prov.error != null || prov.producciones.isEmpty
                            ? 1
                            : 0),
                    itemBuilder: (context, index) {
                      final mostrarEstado =
                          prov.error != null || prov.producciones.isEmpty;
                      if (mostrarEstado && index == 0) {
                        if (prov.error != null) {
                          return Card(
                            color: Theme.of(context).colorScheme.errorContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'No se pudieron cargar las órdenes',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    prov.error!,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: _reload,
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('Reintentar'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return SizedBox(
                          height: 300,
                          child: FoEmptyState(
                            icon: Icons.blender_outlined,
                            title: 'Sin producciones',
                            subtitle:
                                'No hay registros con los filtros actuales.',
                            actionLabel: 'Actualizar',
                            onAction: _reload,
                          ),
                        );
                      }
                      final produccionIndex = index - (mostrarEstado ? 1 : 0);
                      return _ProduccionTile(
                        item: prov.producciones[produccionIndex],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

// ── Tile de la lista ────────────────────────────────────────
class _ProduccionTile extends StatelessWidget {
  final ProduccionEntity item;
  const _ProduccionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final p = item;
    final salida = [
      p.categoriaSalida,
      p.presentacionSalida,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _abrirDetalle(context, p.idProduccion),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.blender_outlined,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'OP-${p.idProduccion.toString().padLeft(5, '0')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  FoEstadoChip(estado: p.estado),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Acciones de producción',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _abrirDetalle(context, p.idProduccion),
                    icon: const Icon(Icons.more_vert, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _dato(context, 'Usuario', p.usuario),
                  _dato(context, 'Lote origen', p.numeroLote),
                  _dato(
                    context,
                    'Salida',
                    salida.isEmpty ? 'Pendiente de definir' : salida,
                  ),
                  _dato(
                    context,
                    'Fecha',
                    p.fechaProduccion.toLocal().toString().substring(0, 16),
                  ),
                  _dato(
                    context,
                    'A procesar',
                    '${p.cantidadAProcesar.toStringAsFixed(1)} kg',
                  ),
                  _dato(
                    context,
                    'Merma estimada',
                    '${(p.mermaEstimada ?? 0).toStringAsFixed(1)} kg',
                  ),
                  _dato(
                    context,
                    'Bolsas aprox.',
                    (p.cantidadEstimadaCongelada ?? 0).toStringAsFixed(1),
                  ),
                  _dato(
                    context,
                    'Merma real',
                    p.merma == null ? '—' : '${p.merma!.toStringAsFixed(1)} kg',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _abrirDetalle(BuildContext context, int idProduccion) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => Theme(
        data: _produccionTheme(context),
        child: FractionallySizedBox(
          widthFactor: 1,
          child: _DetalleSheet(idProduccion: idProduccion),
        ),
      ),
    );
  }

  Widget _dato(BuildContext context, String label, String valor) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label: ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        TextSpan(
          text: valor,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    ),
    style: const TextStyle(fontSize: 12),
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
  );
}

// ══════════════════════════════════════════════════════════════
// Sheet de DETALLE (Read + Update + Delete/Anular + Finalizar)
// Carga datos frescos del servidor al abrir.
// ══════════════════════════════════════════════════════════════
class _DetalleSheet extends StatefulWidget {
  final int idProduccion;
  const _DetalleSheet({required this.idProduccion});

  @override
  State<_DetalleSheet> createState() => _DetalleSheetState();
}

class _DetalleSheetState extends State<_DetalleSheet> {
  ProduccionEntity? _prod;
  bool _cargando = true;
  String? _errorCarga;

  // Estados de sub-vistas
  bool _modoEditar = false;
  bool _modoFinalizar = false;

  // Controladores de edición
  final _obsCtrl = TextEditingController();
  final _mermaEstCtrl = TextEditingController();
  final _cantEstCtrl = TextEditingController();
  // Controller de merma real (finalización) — fuera del builder para no perder lo escrito
  final _mermaRealCtrl = TextEditingController();

  // Datos para finalizar
  List<_ItemSalida> _itemsSalida = [];
  List<ProductoEntity> _congelados = [];
  List<_Ubicacion> _ubicaciones = [];
  String? _errorUbicaciones;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cargarDetalle();
    });
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    _mermaEstCtrl.dispose();
    _cantEstCtrl.dispose();
    _mermaRealCtrl.dispose();
    for (final item in _itemsSalida) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final p = await context.read<ProduccionProvider>().repository.detalle(
        widget.idProduccion,
      );
      if (mounted) {
        setState(() {
          _prod = p;
          _cargando = false;
          _obsCtrl.text = p.observaciones ?? '';
          _mermaEstCtrl.text = p.mermaEstimada?.toStringAsFixed(2) ?? '';
          _cantEstCtrl.text =
              p.cantidadEstimadaCongelada?.toStringAsFixed(2) ?? '';
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Produccion detalle -> $e\n$stackTrace');
      if (mounted) {
        setState(() {
          _cargando = false;
          _errorCarga = '$e';
        });
      }
    }
  }

  Future<void> _cargarDatosFinalizar() async {
    // Productos congelados
    final productos = context
        .read<ProductoProvider>()
        .productos
        .where((p) => p.tipoProducto == 'Congelada' && p.estado)
        .toList();
    _congelados = _prod?.idProductoSalida == null
        ? productos
        : productos
              .where((p) => p.idProducto == _prod!.idProductoSalida)
              .toList();

    // Pre-rellenar merma real con la estimada (solo si está vacío)
    if (_mermaRealCtrl.text.isEmpty && _prod != null) {
      _mermaRealCtrl.text = _prod!.mermaEstimada?.toStringAsFixed(1) ?? '0';
    }

    // Ubicaciones desde la API
    _errorUbicaciones = null;
    try {
      final raw =
          await ApiClient.get('/api/ubicaciones?estado=true') as List<dynamic>;
      _ubicaciones = raw
          .map((e) => _Ubicacion.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      debugPrint('Produccion ubicaciones -> $e\n$stackTrace');
      _ubicaciones = [];
      _errorUbicaciones = '$e';
    }

    // Si aún no hay detalles, proponer la presentación definida en la orden.
    if (_itemsSalida.isEmpty) {
      _itemsSalida = [
        _ItemSalida(
          idProducto: _prod?.detalle.isEmpty == true
              ? _prod?.idProductoSalida
              : null,
        ),
      ];
      final seleccionado = _congelados
          .where(
            (producto) =>
                producto.idProducto ==
                (_prod?.detalle.isEmpty == true
                    ? _prod?.idProductoSalida
                    : null),
          )
          .firstOrNull;
      _itemsSalida.first.unidadMedida = seleccionado?.unidadMedida;
    }
  }

  // ── Guardar edición ─────────────────────────────────────
  Future<void> _guardarEdicion() async {
    final datos = <String, dynamic>{
      if (_obsCtrl.text.trim().isNotEmpty)
        'observaciones': _obsCtrl.text.trim()
      else
        'observaciones': null,
      if (_mermaEstCtrl.text.trim().isNotEmpty)
        'merma_estimada': double.tryParse(_mermaEstCtrl.text.trim()),
      if (_cantEstCtrl.text.trim().isNotEmpty)
        'cantidad_estimada_congelada': double.tryParse(
          _cantEstCtrl.text.trim(),
        ),
    };
    final ok = await context.read<ProduccionProvider>().editar(
      widget.idProduccion,
      datos,
    );
    if (!mounted) return;
    if (ok) {
      _snack('Producción actualizada.');
      setState(() => _modoEditar = false);
      _cargarDetalle();
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al actualizar',
      );
    }
  }

  // ── Registrar detalles y crear lotes disponibles para venta ──
  Future<void> _registrarDetalles() async {
    if (_ubicaciones.isEmpty) {
      _snackError(
        _errorUbicaciones ??
            'No hay ubicaciones activas disponibles para crear el lote.',
      );
      return;
    }

    for (final item in _itemsSalida) {
      if (item.idProducto == null ||
          item.cantCtrl.text.trim().isEmpty ||
          item.loteCtrl.text.trim().isEmpty ||
          item.vencCtrl.text.trim().isEmpty ||
          item.idUbicacion == null) {
        _snackError('Complete todos los campos de cada ítem de salida.');
        return;
      }
    }

    final detalles = _itemsSalida
        .map(
          (i) => {
            'id_producto': i.idProducto,
            'cantidad_obtenida': double.tryParse(i.cantCtrl.text.trim()) ?? 0,
            'unidad_medida': i.unidadMedida,
            'numero_lote': i.loteCtrl.text.trim(),
            'fecha_vencimiento': i.vencCtrl.text.trim(),
            'tipo_empaque': 'Bolsa',
            'id_ubicacion': i.idUbicacion,
          },
        )
        .toList();

    final ok = await context.read<ProduccionProvider>().registrarDetalles(
      widget.idProduccion,
      {'detalles': detalles},
    );
    if (!mounted) return;
    if (ok) {
      _snack('Detalle registrado y stock actualizado.');
      for (final item in _itemsSalida) {
        item.dispose();
      }
      setState(() {
        _modoFinalizar = false;
        _itemsSalida = [];
      });
      await _cargarDetalle();
      await context.read<VentaProvider>().recargarStockYLotes(
        context.read<ProductoProvider>(),
      );
      await context.read<DashboardProvider>().refrescarSilencioso();
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ??
            'Error al registrar detalle',
      );
    }
  }

  // ── Finalizar orden una vez registrados los productos obtenidos ──
  Future<void> _finalizar(double merma) async {
    if (_prod?.detalle.isEmpty != false) {
      _snackError('Registre al menos un detalle antes de finalizar.');
      return;
    }
    if (merma < 0 || merma > _prod!.cantidadAProcesar) {
      _snackError('La merma debe estar entre 0 y los kilos procesados.');
      return;
    }
    if (_itemsSalida.any(
      (item) =>
          item.cantCtrl.text.trim().isNotEmpty ||
          item.loteCtrl.text.trim().isNotEmpty ||
          item.vencCtrl.text.trim().isNotEmpty,
    )) {
      _snackError(
        'Registre o descarte los detalles pendientes antes de finalizar.',
      );
      return;
    }

    final ok = await context.read<ProduccionProvider>().finalizar(
      widget.idProduccion,
      {'merma': merma, 'obtenidos': <Map<String, dynamic>>[]},
    );
    if (!mounted) return;
    if (ok) {
      _snack('Producción finalizada.');
      setState(() {
        _modoFinalizar = false;
        _mermaRealCtrl.clear();
      });
      await _cargarDetalle();
      await context.read<VentaProvider>().recargarStockYLotes(
        context.read<ProductoProvider>(),
      );
      await context.read<DashboardProvider>().refrescarSilencioso();
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al finalizar',
      );
    }
  }

  // ── Anular ──────────────────────────────────────────────
  Future<void> _confirmarAnular() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Anular producción'),
        content: const Text(
          '¿Seguro que deseas anular esta producción? No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Anular'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final ok = await context.read<ProduccionProvider>().anular(
      widget.idProduccion,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context); // cierra sheet
      _snack('Producción anulada.');
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al anular',
      );
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(msg)));

  void _snackError(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );

  // ── UI ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.97,
      builder: (_, scroll) {
        if (_cargando) {
          return const Center(child: FoLoadingState(label: 'Cargando…'));
        }
        if (_errorCarga != null) {
          return FoEmptyState(
            icon: Icons.error_outline,
            title: 'Error al cargar',
            subtitle: _errorCarga,
            actionLabel: 'Reintentar',
            onAction: _cargarDetalle,
          );
        }
        final p = _prod!;
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            const FoSheetHandle(),
            const SizedBox(height: 8),
            _buildCabecera(p),
            const Divider(height: 24),
            if (_modoEditar && p.estado == 'En proceso')
              _buildFormEditar()
            else if (_modoFinalizar && p.estado == 'En proceso')
              _buildFormFinalizar(p)
            else ...[
              _buildVista(p),
              const SizedBox(height: 20),
              _buildBotones(p),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCabecera(ProduccionEntity p) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Producción #${p.idProduccion}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'Lote: ${p.numeroLote}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                p.fechaProduccion.toLocal().toString().substring(0, 16),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        FoEstadoChip(estado: p.estado),
      ],
    );
  }

  Widget _buildVista(ProduccionEntity p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fila(
          'Cantidad a procesar',
          '${p.cantidadAProcesar.toStringAsFixed(1)} kg',
        ),
        if (p.mermaEstimada != null)
          _fila('Merma estimada', '${p.mermaEstimada!.toStringAsFixed(1)} kg'),
        if (p.cantidadEstimadaCongelada != null)
          _fila(
            'Est. congelada',
            '${p.cantidadEstimadaCongelada!.toStringAsFixed(1)} bol.',
          ),
        if (p.merma != null)
          _fila('Merma real', '${p.merma!.toStringAsFixed(1)} kg'),
        if (p.stockLoteOrigen > 0)
          _fila(
            'Stock lote origen',
            '${p.stockLoteOrigen.toStringAsFixed(1)} kg',
          ),
        if (p.fechaFinalizacion != null)
          _fila(
            'Finalización',
            p.fechaFinalizacion!.toLocal().toString().substring(0, 16),
          ),
        if (p.observaciones?.isNotEmpty == true)
          _fila('Observaciones', p.observaciones!),
        _fila('Registrado por', p.usuario),

        // Lotes / ítems obtenidos
        if (p.detalle.isNotEmpty) ...[
          const Divider(height: 20),
          const FoSectionHeader(title: 'Lotes obtenidos'),
          ...p.detalle.map(
            (d) => Card(
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.ac_unit,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                title: Text(
                  '${d.nombreCategoria} ${d.tipoProducto} · ${d.presentacion}',
                ),
                subtitle: d.numeroLote != null ? Text(d.numeroLote!) : null,
                trailing: Text(
                  '${d.cantidadObtenida.toStringAsFixed(1)} ${d.unidadMedida}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormEditar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FoSectionHeader(
          title: 'Editar producción',
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 10),
        FoTextField(
          controller: _obsCtrl,
          label: 'Observaciones',
          prefixIcon: Icons.notes_outlined,
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FoTextField(
                controller: _mermaEstCtrl,
                label: 'Merma estimada',
                suffixText: 'kg',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FoTextField(
                controller: _cantEstCtrl,
                label: 'Est. congelada',
                suffixText: 'bol.',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FoButtonRow(
          confirmLabel: 'Guardar cambios',
          confirmIcon: Icons.save_outlined,
          loading: context.watch<ProduccionProvider>().loading,
          onCancel: () => setState(() => _modoEditar = false),
          onConfirm: _guardarEdicion,
        ),
      ],
    );
  }

  Widget _buildFormFinalizar(ProduccionEntity p) {
    final loading = context.watch<ProduccionProvider>().loading;
    final auth = context.read<AuthProvider>();
    final canRegistrar = auth.puede('Producción', 'Registrar');
    final canFinalizar = auth.puede('Producción', 'Finalizar');
    // Inicializar solo cuando se entra en este modo (no en cada rebuild)
    // La inicialización real se hace en _cargarDatosFinalizar().

    return StatefulBuilder(
      builder: (ctx, setLocal) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FoSectionHeader(
              title: canRegistrar
                  ? 'Registrar detalle de producción #${p.idProduccion}'
                  : 'Finalizar producción #${p.idProduccion}',
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 4),
            Text(
              p.detalle.isEmpty
                  ? 'Registre la cantidad obtenida para actualizar el inventario.'
                  : '${p.detalle.length} detalle(s) registrado(s). '
                        'Puede agregar más o finalizar la orden.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),

            // Merma real — controller vive en el State, no se recrea en cada rebuild
            FoTextField(
              controller: _mermaRealCtrl,
              label: 'Merma real (kg)',
              prefixIcon: Icons.trending_down,
              suffixText: 'kg',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
            ),
            const SizedBox(height: 14),

            // Ítems de salida (pueden ser varios productos congelados)
            if (canRegistrar)
              Row(
                children: [
                  const Expanded(
                    child: FoSectionHeader(title: 'Productos obtenidos'),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Agregar ítem'),
                    onPressed: () =>
                        setLocal(() => _itemsSalida.add(_ItemSalida())),
                  ),
                ],
              ),

            if (canRegistrar && _ubicaciones.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _errorUbicaciones ??
                            'No hay ubicaciones activas disponibles.',
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _cargarDatosFinalizar();
                        if (mounted) setLocal(() {});
                      },
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),

            if (canRegistrar && _ubicaciones.isNotEmpty)
              ..._itemsSalida.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return _ItemSalidaForm(
                  key: ValueKey(item),
                  item: item,
                  congelados: _congelados,
                  ubicaciones: _ubicaciones,
                  onRemove: _itemsSalida.length > 1
                      ? () => setLocal(() {
                          _itemsSalida.removeAt(idx).dispose();
                        })
                      : null,
                );
              }),

            const SizedBox(height: 16),
            if (canRegistrar)
              FoButtonRow(
                cancelLabel: 'Cancelar',
                confirmLabel: 'Registrar',
                confirmIcon: Icons.add_circle_outline,
                loading: loading,
                onCancel: () => setState(() => _modoFinalizar = false),
                onConfirm: _registrarDetalles,
              )
            else
              FoOutlinedButton(
                label: 'Volver',
                onPressed: () => setState(() => _modoFinalizar = false),
              ),
            if (canFinalizar && p.detalle.isNotEmpty) ...[
              const SizedBox(height: 8),
              FoFilledButton(
                label: 'Finalizar producción',
                icon: Icons.check_circle_outline,
                backgroundColor: Theme.of(context).colorScheme.primary,
                loading: loading,
                onPressed: () => _finalizar(
                  double.tryParse(_mermaRealCtrl.text.trim()) ?? 0,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildBotones(ProduccionEntity p) {
    final auth = context.read<AuthProvider>();
    final canEditar = auth.puede('Producción', 'Editar');
    final canRegistrar = auth.puede('Producción', 'Registrar');
    final canFinalizar = auth.puede('Producción', 'Finalizar');
    final canAnular = auth.puede('Producción', 'Anular');
    final enProceso = p.estado == 'En proceso';

    return Column(
      children: [
        if (enProceso) ...[
          if (canRegistrar || (canFinalizar && p.detalle.isNotEmpty))
            FoFilledButton(
              label: canRegistrar
                  ? 'Registrar detalle de producción'
                  : 'Finalizar producción',
              icon: canRegistrar
                  ? Icons.add_circle_outline
                  : Icons.check_circle_outline,
              backgroundColor: Theme.of(context).colorScheme.primary,
              onPressed: () async {
                await _cargarDatosFinalizar();
                if (mounted) setState(() => _modoFinalizar = true);
              },
            ),
          if (canRegistrar || (canFinalizar && p.detalle.isNotEmpty))
            const SizedBox(height: 8),
          if (canEditar)
            FoOutlinedButton(
              label: 'Editar datos',
              icon: Icons.edit_outlined,
              onPressed: () => setState(() => _modoEditar = true),
            ),
          if (canEditar) const SizedBox(height: 8),
          if (canAnular)
            FoOutlinedButton(
              label: 'Anular producción',
              icon: Icons.cancel_outlined,
              color: Theme.of(context).colorScheme.error,
              onPressed: _confirmarAnular,
            ),
          const SizedBox(height: 8),
        ],
        FoFilledButton(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _fila(String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        Flexible(
          child: Text(
            valor,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// Modelo de un ítem de salida en el formulario de finalización
// ══════════════════════════════════════════════════════════════
class _ItemSalida {
  int? idProducto;
  int? idUbicacion;
  String? unidadMedida;
  final cantCtrl = TextEditingController();
  final loteCtrl = TextEditingController();
  final vencCtrl = TextEditingController();

  _ItemSalida({this.idProducto});

  void dispose() {
    cantCtrl.dispose();
    loteCtrl.dispose();
    vencCtrl.dispose();
  }
}

// ══════════════════════════════════════════════════════════════
// Widget para un ítem de salida (producto congelado obtenido)
// ══════════════════════════════════════════════════════════════
class _ItemSalidaForm extends StatefulWidget {
  final _ItemSalida item;
  final List<ProductoEntity> congelados;
  final List<_Ubicacion> ubicaciones;
  final VoidCallback? onRemove;

  const _ItemSalidaForm({
    super.key,
    required this.item,
    required this.congelados,
    required this.ubicaciones,
    this.onRemove,
  });

  @override
  State<_ItemSalidaForm> createState() => _ItemSalidaFormState();
}

class _ItemSalidaFormState extends State<_ItemSalidaForm> {
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final cs = Theme.of(context).colorScheme;
    final productoSeleccionado = widget.congelados
        .where((p) => p.idProducto == item.idProducto)
        .firstOrNull;
    final unidades = productoSeleccionado == null
        ? widget.congelados
              .map((producto) => producto.unidadMedida)
              .toSet()
              .toList()
        : [productoSeleccionado.unidadMedida];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Cabecera del ítem + botón eliminar
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ítem ${widget.congelados.isEmpty ? '' : '(congelado)'}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: cs.error,
                    size: 20,
                  ),
                  onPressed: widget.onRemove,
                  tooltip: 'Eliminar ítem',
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Producto congelado — ancho completo en Column → no hay assert
          SizedBox(
            width: double.infinity,
            child: DropdownButtonFormField<int>(
              initialValue: item.idProducto,
              decoration: const InputDecoration(
                labelText: 'Producto congelado',
                prefixIcon: Icon(Icons.ac_unit),
              ),
              items: widget.congelados
                  .map(
                    (p) => DropdownMenuItem<int>(
                      value: p.idProducto,
                      child: Text(
                        '${p.nombreCategoria} ${p.presentacion}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                setState(() {
                  item.idProducto = v;
                  item.unidadMedida = widget.congelados
                      .where((p) => p.idProducto == v)
                      .firstOrNull
                      ?.unidadMedida;
                });
              },
            ),
          ),
          const SizedBox(height: 10),

          // Cantidad obtenida con controles rápidos y número de lote
          Row(
            children: [
              Expanded(
                child: FoTextField(
                  controller: item.cantCtrl,
                  label: 'Cant. obtenida',
                  suffixText: item.unidadMedida ?? 'unidad',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d+\.?\d{0,2}'),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Disminuir cantidad',
                onPressed: () {
                  final actual =
                      double.tryParse(
                        item.cantCtrl.text.replaceAll(',', '.'),
                      ) ??
                      0;
                  item.cantCtrl.text = (actual - 1)
                      .clamp(0, double.infinity)
                      .toStringAsFixed(2);
                },
                icon: const Icon(Icons.remove_circle_outline),
              ),
              IconButton(
                tooltip: 'Aumentar cantidad',
                onPressed: () {
                  final actual =
                      double.tryParse(
                        item.cantCtrl.text.replaceAll(',', '.'),
                      ) ??
                      0;
                  item.cantCtrl.text = (actual + 1).toStringAsFixed(2);
                },
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey('${item.idProducto}-${item.unidadMedida}'),
            initialValue: item.unidadMedida,
            decoration: const InputDecoration(
              labelText: 'Unidad de medida',
              prefixIcon: Icon(Icons.straighten),
            ),
            items: unidades
                .map(
                  (unidad) =>
                      DropdownMenuItem(value: unidad, child: Text(unidad)),
                )
                .toList(),
            onChanged: (unidad) => setState(() => item.unidadMedida = unidad),
          ),
          const SizedBox(height: 10),

          // Número de lote, vencimiento y ubicación
          Row(
            children: [
              Expanded(
                child: FoTextField(
                  controller: item.loteCtrl,
                  label: 'N.º lote',
                  prefixIcon: Icons.qr_code,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Fecha vencimiento y ubicación en fila
          Row(
            children: [
              Expanded(
                child: FoTextField(
                  controller: item.vencCtrl,
                  label: 'Vencimiento',
                  prefixIcon: Icons.calendar_today,
                  readOnly: true,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 90)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) {
                      item.vencCtrl.text = d.toIso8601String().substring(0, 10);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              // SizedBox fijo para el dropdown de ubicación dentro de Row
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<int>(
                  initialValue: item.idUbicacion,
                  decoration: const InputDecoration(labelText: 'Ubicación'),
                  items: widget.ubicaciones
                      .map(
                        (u) => DropdownMenuItem<int>(
                          value: u.idUbicacion,
                          child: Text(
                            u.nombre,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => item.idUbicacion = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PESTAÑA 2 — Nueva producción (formulario de inicio)
// ══════════════════════════════════════════════════════════════
class _NuevaTab extends StatefulWidget {
  const _NuevaTab();

  @override
  State<_NuevaTab> createState() => _NuevaTabState();
}

class _NuevaTabState extends State<_NuevaTab> {
  final _formKey = GlobalKey<FormState>();
  final _cantCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _mermaEstCtrl = TextEditingController();

  _LoteFresco? _loteSeleccionado;
  List<_LoteFresco> _lotesFrescos = [];
  bool _cargandoLotes = true;
  String? _errorLotes;
  int? _idProductoSalida;

  ProductoEntity? _productoSalida(ProductoProvider provider) => provider
      .productos
      .where(
        (producto) =>
            producto.idProducto == _idProductoSalida &&
            producto.tipoProducto == 'Congelada' &&
            producto.estado,
      )
      .firstOrNull;

  double get _kgSolicitados =>
      double.tryParse(_cantCtrl.text.replaceAll(',', '.')) ?? 0;
  double get _mermaEstimada =>
      double.tryParse(_mermaEstCtrl.text.replaceAll(',', '.')) ?? 0;
  double get _kgNetos =>
      (_kgSolicitados - _mermaEstimada).clamp(0, double.infinity).toDouble();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cargarLotes();
      if (context.read<ProductoProvider>().productos.isEmpty) {
        context.read<ProductoProvider>().cargarProductos(estado: true);
      }
    });
  }

  @override
  void dispose() {
    _cantCtrl.dispose();
    _obsCtrl.dispose();
    _mermaEstCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarLotes() async {
    setState(() {
      _cargandoLotes = true;
      _errorLotes = null;
    });
    try {
      final raw = await ApiClient.get('/api/lotes-frescos') as List<dynamic>;
      if (mounted) {
        setState(() {
          _lotesFrescos = raw
              .map((e) => _LoteFresco.fromJson(e as Map<String, dynamic>))
              .toList();
          _cargandoLotes = false;
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Produccion lotes frescos -> $e\n$stackTrace');
      if (mounted) {
        setState(() {
          _cargandoLotes = false;
          _errorLotes = '$e';
        });
      }
    }
  }

  Future<void> _iniciar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_loteSeleccionado == null) {
      _snack('Seleccione un lote origen', error: true);
      return;
    }
    if (_idProductoSalida == null) {
      _snack('Seleccione la presentación congelada de salida', error: true);
      return;
    }
    final productoSalida = _productoSalida(context.read<ProductoProvider>());
    final pesoUnidad = productoSalida?.pesoUnidadKg;
    if (pesoUnidad == null || pesoUnidad <= 0) {
      _snack(
        'La presentación no tiene un peso válido por unidad.',
        error: true,
      );
      return;
    }

    final datos = <String, dynamic>{
      'id_lote_origen': _loteSeleccionado!.idLote,
      'cantidad_a_procesar': _kgSolicitados,
      'id_producto_salida': _idProductoSalida,
      'merma_estimada': _mermaEstimada,
      'cantidad_estimada_congelada': double.parse(
        (_kgNetos / pesoUnidad).toStringAsFixed(2),
      ),
      if (_obsCtrl.text.trim().isNotEmpty)
        'observaciones': _obsCtrl.text.trim(),
    };

    final ok = await context.read<ProduccionProvider>().iniciar(datos);
    if (!mounted) return;
    if (ok) {
      _cantCtrl.clear();
      _obsCtrl.clear();
      _mermaEstCtrl.clear();
      setState(() {
        _loteSeleccionado = null;
        _idProductoSalida = null;
      });
      _snack('Producción iniciada correctamente.');
      context.read<ProduccionProvider>().cargar();
      await _cargarLotes(); // refrescar lotes disponibles
    } else {
      _snack(
        context.read<ProduccionProvider>().error ?? 'Error al iniciar',
        error: true,
      );
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final procProv = context.watch<ProduccionProvider>();
    final productoProvider = context.watch<ProductoProvider>();
    final productosCongelados = productoProvider.productos
        .where((p) => p.tipoProducto == 'Congelada' && p.estado)
        .toList();
    final productoElegido = _productoSalida(productoProvider);
    final bolsasEstimadas = productoElegido?.pesoUnidadKg == null
        ? 0.0
        : _kgNetos / productoElegido!.pesoUnidadKg!;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FoSectionHeader(
              title: 'Registrar producción',
              trailing: null,
            ),
            const SizedBox(height: 8),

            // ── Selector de lote fresco ───────────────────
            if (_cargandoLotes)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (_errorLotes != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(_errorLotes!)),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Reintentar',
                      onPressed: _cargarLotes,
                    ),
                  ],
                ),
              )
            else if (_lotesFrescos.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Sin lotes frescos transformables disponibles.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Recargar',
                      onPressed: _cargarLotes,
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: DropdownButtonFormField<_LoteFresco>(
                  initialValue: _loteSeleccionado,
                  decoration: const InputDecoration(
                    labelText: 'Lote origen (Fresca, transformable)',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  items: _lotesFrescos
                      .map(
                        (l) => DropdownMenuItem<_LoteFresco>(
                          value: l,
                          child: Text(
                            l.etiqueta,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setState(() => _loteSeleccionado = v);
                    // Pre-rellenar cantidad si está vacía
                    if (v != null && _cantCtrl.text.trim().isEmpty) {
                      _cantCtrl.text = v.cantidadDisponible.toStringAsFixed(1);
                    }
                  },
                  validator: (_) =>
                      _loteSeleccionado == null ? 'Seleccione un lote' : null,
                ),
              ),
            const SizedBox(height: 14),

            // ── Cantidad a procesar ───────────────────────
            FoTextField(
              controller: _cantCtrl,
              label: 'Kilos a procesar (kg)',
              prefixIcon: Icons.scale_outlined,
              suffixText: 'kg',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final d = double.tryParse(v ?? '');
                if (d == null || d <= 0) return 'Ingrese cantidad mayor a 0';
                if (_loteSeleccionado != null &&
                    d > _loteSeleccionado!.cantidadDisponible) {
                  return 'Supera el stock del lote '
                      '(${_loteSeleccionado!.cantidadDisponible.toStringAsFixed(1)} kg)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // ── Presentación congelada de salida ───────────
            if (productoProvider.loading && productosCongelados.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (productosCongelados.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        productoProvider.error ??
                            'No hay presentaciones congeladas activas.',
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          productoProvider.cargarProductos(estado: true),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _idProductoSalida,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Presentación congelada de salida',
                  prefixIcon: Icon(Icons.ac_unit),
                ),
                items: productosCongelados
                    .map(
                      (producto) => DropdownMenuItem(
                        value: producto.idProducto,
                        child: Text(
                          '${producto.nombreCategoria} · ${producto.presentacion} · '
                          '${producto.pesoUnidadKg?.toStringAsFixed(0) ?? '—'} kg · '
                          '${producto.unidadMedida}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (id) => setState(() => _idProductoSalida = id),
                validator: (id) =>
                    id == null ? 'Seleccione una presentación' : null,
              ),
            const SizedBox(height: 12),

            // ── Merma estimada y cálculo en vivo ───────────
            FoTextField(
              controller: _mermaEstCtrl,
              label: 'Merma estimada (kg)',
              suffixText: 'kg',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              onChanged: (_) => setState(() {}),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                final merma = double.tryParse(value);
                if (merma == null || merma < 0) {
                  return 'Ingrese una merma válida';
                }
                if (merma > _kgSolicitados) {
                  return 'La merma no puede superar los kilos a procesar';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Aproximado estimado de salida',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text('Kilos netos: ${_kgNetos.toStringAsFixed(2)} kg'),
                    Text(
                      'Unidades aproximadas: ${bolsasEstimadas.toStringAsFixed(2)} '
                      '${productoElegido?.unidadMedida ?? 'unidades'}',
                    ),
                    if (productoElegido != null)
                      Text(
                        'Presentación: ${productoElegido.nombreCategoria} · '
                        '${productoElegido.presentacion}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Observaciones ─────────────────────────────
            FoTextField(
              controller: _obsCtrl,
              label: 'Observaciones (opcional)',
              prefixIcon: Icons.notes_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 20),

            FoFilledButton(
              label: 'Registrar producción',
              icon: Icons.add_circle_outline,
              loading: procProv.loading,
              onPressed: _lotesFrescos.isEmpty || productosCongelados.isEmpty
                  ? null
                  : _iniciar,
            ),
          ],
        ),
      ),
    );
  }
}
