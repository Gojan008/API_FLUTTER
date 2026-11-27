# Reporte de Calidad y Pruebas — Comercializadora Fresas del Oriente

**Fecha de ejecución:** 2026-11-25  
**Equipo ADSO Ficha 3312822 — SENA Regional Antioquia**  
**Entorno verificado:**
- Backend: Node.js + Express 5 (`http://localhost:3000`) conectado a PostgreSQL 18.7 (Neon, zona horaria `America/Bogota`).
- Cliente: Flutter / Dart 3.14 (`flutter analyze` + `flutter test` con repositorios falsos).

---

## 1. Smoke Test Extremo a Extremo (Backend + PostgreSQL Neon)

Ejecución secuencial real sobre HTTP contra la base de datos Neon (`27/27` verificaciones aprobadas):

| # | Flujo / Endpoint | Caso probado | Código HTTP | Resultado observado |
|---|---|---|---|---|
| 0 | `GET /health` | Conectividad con Neon | `200` | `{"status":"ok","db":"conectada"}` |
| 1a | `POST /api/auth/login` | Credenciales incorrectas | `401` | `"Credenciales incorrectas."` |
| 1b | `GET /api/auth/me` | Petición sin token JWT | `401` | `"Token requerido."` |
| 1c | `POST /api/auth/login` | Login Administrador | `200` | JWT válido + 60 pares permiso/privilegio |
| 1d | `GET /api/auth/me` | Consulta de perfil autenticado | `200` | `id_usuario=1` |
| 2a | `GET /api/productos` | Catálogo real desde BD | `200` | 8 productos (`Fresca=#2`, `Congelada=#1`) |
| 2b | `POST /api/proveedores` | Registro de proveedor | `201` | `id_proveedor=10` (`Prov Fase7 923332`) |
| 2c | `PUT /api/proveedores/:id` | Edición de proveedor | `200` | `telefono="3009998877"` |
| 2d | `POST /api/clientes` | Registro de cliente | `201` | `numero_documento="F7923332"` |
| 2e | `POST /api/clientes` | Rechazo por documento duplicado | `409` | `"Ya existe un cliente con ese numero_documento."` |
| 2f | `PUT /api/clientes/:doc` | Edición de cliente | `200` | `nombre_cliente="Cliente Fase7 Edit 923332"` |
| 2g | `PATCH /api/clientes/:doc/estado` | Desactivación y reactivación | `200` | `false -> true` |
| 3a | `POST /api/compras` | Compra de 20 kg Fresca (`$8.000/kg`) | `201` | `id_compra=9`, `total_compra=160000` |
| 3b | `POST /api/compras/:id/lote/:det` | Creación de lote transformable | `201` | `id_lote=13`, `numero_lote="F7FR-923332"` |
| 3c | `GET /api/productos/stock` | Impacto en stock vendible | `200` | Producto `#2` (Fresca): `20 -> 40 kg` |
| 4a | `POST /api/produccion` | Iniciar procesamiento de 10 kg | `201` | `id_produccion=8`, `estado="En proceso"` |
| 4b | `PATCH /api/produccion/:id/finalizar` | Rechazo de producto obtenido Fresca | `400` | `"Los productos obtenidos en producción deben ser Congelada."` |
| 4c | `PATCH /api/produccion/:id/finalizar` | Finalización con 8 bolsas Congelada (`merma=2`) | `200` | `estado="Finalizada"`, lote `"F7CG-923332"` |
| 4d | `GET /api/productos/stock` | Reconciliación tras transformación | `200` | Fresca `#2`: `40 -> 30 kg`; Congelada `#1`: `105 -> 113 bolsas` |
| 5 | `POST /api/ventas` | Prueba explícita de atomicidad (ver sección 2) | `409` | `ROLLBACK` total verificado |
| 6a | `POST /api/ventas` | Venta FEFO exitosa (2 bolsas `#1` + 2 kg `#2`) | `201` | `id_venta=6`, `total_pagar=54000` |
| 6b | `GET /api/productos/stock` | Descuento FEFO | `200` | Congelada `#1`: `113 -> 111`; Fresca `#2`: `30 -> 28` |
| 6c | `PATCH /api/ventas/:id/anular` | Anulación de venta `#6` | `200` | `estado=false` |
| 6d | `GET /api/productos/stock` | Devolución de stock tras anulación | `200` | Congelada `#1`: `113`; Fresca `#2`: `30` |
| 6e | `PATCH /api/ventas/:id/anular` | Rechazo de doble anulación | `409` | `"La venta ya está anulada."` |
| 7a | `GET /api/dashboard/resumen` | Métricas e ingresos/costos | `200` | `ventas_dia={"cantidad":2,"importe":120000}`, `ingresos_mes=120000`, `costos_mes=1420000` |
| 7b | `GET /api/dashboard/ventas` | Serie diaria por rango de fechas | `200` | `agrupacion="diaria"` |

---

## 2. Prueba Explícita de Atomicidad en Ventas (`ROLLBACK`)

**Objetivo:** Garantizar que una venta multi-ítem donde el primer producto tiene stock disponible pero el segundo no alcanza el stock solicitado aborte completamente sin descontar inventario ni crear registros parciales.

- **Estado previo:**
  - Producto `#2` (Fresca): `30 kg` vendibles.
  - Producto `#1` (Congelada): `113 bolsas` vendibles.
  - Total de ventas registradas en BD: `5`.
- **Petición enviada (`POST /api/ventas`):**
  - Ítem 1: `id_producto=2`, `cantidad=1` (stock suficiente).
  - Ítem 2: `id_producto=1`, `cantidad=999999` (stock insuficiente).
- **Respuesta:** `409 Conflict` — `"Stock insuficiente para producto 1. Disponible: 113, solicitado: 999999."`
- **Estado posterior verificado:**
  - Producto `#2` (Fresca): `30 kg` (sin descuento parcial).
  - Producto `#1` (Congelada): `113 bolsas`.
  - Total de ventas registradas en BD: `5` (sin cabecera, detalle ni pagos huérfanos).

---

## 3. Reconciliación Numérica del Dashboard

- **Ingresos del mes:** se mantuvo en `$120.000` (ventas activas `#4` y `#5`). La venta `#6` (`$54.000`) quedó anulada (`estado=false`) y no alteró ingresos ni conteo de ventas del día (`2`).
- **Costos del mes:** aumentó exactamente de `$1.260.000` (Fase 5) a `$1.420.000` al registrar la compra `#9` por `$160.000` (`20 kg × $8.000`).

---

## 4. Calidad y Pruebas Automatizadas Flutter

Ejecución local en el proyecto Flutter (con repositorios falsos inyectados, sin llamadas a red):

- `flutter analyze` → `No issues found!` (`0` errores, `0` warnings, `0` infos).
- `flutter test` (`test/widget_test.dart`) → `9/9` pruebas aprobadas:
  1. `LoginScreen muestra campos correo y contraseña`
  2. `LoginScreen muestra error de validación con campos vacíos`
  3. `AuthProvider.login autentica y expone permisos RBAC`
  4. `AuthProvider.login expone error con credenciales incorrectas`
  5. `LoginScreen navega a HomeScreen y construye menú RBAC real`
  6. `VentaProvider.calcularTotal calcula totales en Detal y Mayorista`
  7. `VentaProvider.validarStockCarrito detecta stock insuficiente`
  8. `VentaProvider.crear registra la venta y maneja error 409`
  9. `VentasPosScreen calcula total y valida stock insuficiente en el carrito`

---

## 5. Datos auxiliares generados en Neon (para limpieza en Fase 8)

Durante las pruebas de Fase 7 se crearon los siguientes registros (además de los de Fases 1–5):
- Proveedores `id_proveedor=9, 10` (desactivados al finalizar).
- Clientes `F7891842`, `F7923332` (desactivados al finalizar).
- Compra `#9`, lote `#13` (`F7FR-923332`), producción `#8` (`F7CG-923332`) y venta anulada `#6`.
