import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/produccion_provider.dart';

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
      context.read<ProduccionProvider>().cargar();
    });
  }

  Color _colorEstado(String e) {
    return switch (e) {
      'En proceso' => Colors.orange,
      'Finalizada' => Colors.green,
      _ => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProduccionProvider>();

    if (prov.loading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: () => context.read<ProduccionProvider>().cargar(),
      child: prov.producciones.isEmpty
          ? const Center(child: Text('Sin registros de producción'))
          : ListView.builder(
              itemCount: prov.producciones.length,
              itemBuilder: (_, i) {
                final p = prov.producciones[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _colorEstado(p.estado).withAlpha(40),
                      child: Icon(Icons.blender, color: _colorEstado(p.estado)),
                    ),
                    title: Text('Lote origen: ${p.numeroLote}'),
                    subtitle: Text(
                      '${p.cantidadAProcesar} kg · ${p.fechaProduccion.toLocal().toString().substring(0, 16)}',
                    ),
                    trailing: Chip(
                      label: Text(
                        p.estado,
                        style: TextStyle(
                          color: _colorEstado(p.estado),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      backgroundColor: _colorEstado(p.estado).withAlpha(30),
                      side: BorderSide.none,
                    ),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text('Producción #${p.idProduccion}'),
                          content: Text(
                            'Lote origen: ${p.numeroLote}\n'
                            'Cantidad: ${p.cantidadAProcesar} kg\n'
                            'Merma: ${p.merma ?? "—"}\n'
                            'Estado: ${p.estado}\n'
                            'Lotes obtenidos: ${p.detalle.length}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cerrar'),
                            ),
                            if (p.estado == 'En proceso')
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                  final ok = await context
                                      .read<ProduccionProvider>()
                                      .anular(p.idProduccion);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Producción anulada'
                                            : context
                                                      .read<
                                                        ProduccionProvider
                                                      >()
                                                      .error ??
                                                  'Error',
                                      ),
                                      backgroundColor: ok
                                          ? null
                                          : Theme.of(context).colorScheme.error,
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Anular',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
