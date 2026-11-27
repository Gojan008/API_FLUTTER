# Mapeo real de IDs de productos en Neon

El script SQL inserta los 8 productos con un JOIN sobre categorías sin ORDER BY explícito.
PostgreSQL en Neon resolvió el JOIN en este orden (verificado con SELECT en producción):

| id_producto | nombre_categoria | tipo_producto | presentacion | unidad_medida | precio_venta_detal | precio_venta_mayorista |
|-------------|-----------------|---------------|--------------|---------------|--------------------|------------------------|
| 1 | Calibre 1 | Congelada | Bolsa 1 kg | bolsa | 15.000 | 13.000 |
| 2 | Calibre 1 | Fresca | Granel | kg | 12.000 | 10.500 |
| 3 | Calibre 2 | Congelada | Bolsa 1 kg | bolsa | 14.000 | 12.000 |
| 4 | Calibre 2 | Fresca | Granel | kg | 11.000 | 9.500 |
| 5 | Calibre 3 | Congelada | Bolsa 1 kg | bolsa | 13.000 | 11.500 |
| 6 | Calibre 3 | Fresca | Granel | kg | 10.000 | 8.500 |
| 7 | Jumbo | Congelada | Bolsa 1 kg | bolsa | 17.000 | 15.000 |
| 8 | Jumbo | Fresca | Granel | kg | 14.000 | 12.000 |

## Nota importante

El código **nunca asume IDs fijos** — carga productos por `id_producto` real desde la BD.
Este documento existe solo para orientar las pruebas manuales.

## Lotes de prueba activos (sesión de verificación Fases 1–5)

| id_lote | numero_lote | id_producto | tipo | disp | vencimiento | es_transformable |
|---------|-------------|-------------|------|------|-------------|------------------|
| 1–8 | LOTE-F4-* / LOTE-CONG-* | 1 (C1-Cong) | Congelada | varía | 2026-12-05 | false |
| 9 | MNL-8937 | 1 (C1-Cong) | Congelada | 45 | 2026-12-09 | true (histórico) |
| 10 | CONG-MNL-3520 | 5 (C3-Cong) | Congelada | 4 | 2027-02-23 | false |
| 11 | FRESC-7556 | 2 (C1-Fresca) | Fresca | 20 | 2026-11-30 | true |
| 12 | CONG-P7-* | 3 (C2-Cong) | Congelada | 8 | 2027-02-23 | false |

## Datos de prueba a limpiar antes del despliegue final (Fase 8)

- Compras 1–7 (pruebas de verificación)
- Lotes 1–12
- Ventas 1–5 (3 anuladas, 2 activas)
- Producciones 1–7
- Clientes DOC\*, TESTV\* (creados en Fase 3)
- Proveedores "Prov Fase4 \*", "ProvTest\_\*" (creados en Fase 3–4)

Dejar solo los datos base del script SQL original.
