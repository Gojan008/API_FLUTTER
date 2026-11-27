# Mapa de Requisitos del Sistema — Comercializadora Fresas del Oriente

**Cliente:** Elkin García · metalcristo1980@outlook.com · 3187908587  
**Equipo ADSO Ficha 3312822 — SENA Regional Antioquia:**  
Daniel Felipe Borja Martínez · Angie Melissa Heredia Londoño · Daniel Humberto Parra Montoya  
**Documento:** Trazabilidad de Requisitos de Software (Fase 9)

---

## 1. Matriz de Trazabilidad: Subproceso -> Módulo -> Endpoint -> Pantalla

| Subproceso de Negocio | Módulo Backend | Permiso RBAC | Método & Endpoint REST | Pantalla Flutter (`lib/presentation/screens/`) | Provider Responsable |
|---|---|---|---|---|---|
| **Acceso al Sistema** | Autenticación | Público | `POST /api/auth/login` | [`LoginScreen`](file:///lib/presentation/screens/login_screen.dart) | `AuthProvider` |
| **Validación de Sesión** | Autenticación | Autenticado | `GET /api/auth/me` | [`HomeScreen`](file:///lib/presentation/screens/home_screen.dart) | `AuthProvider` |
| **Consulta de Usuarios** | Usuarios | `Usuarios: Consultar` | `GET /api/usuarios` | [`UsuariosScreen` (Tab 1)](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Detalle de Usuario** | Usuarios | `Usuarios: Ver detalle` | `GET /api/usuarios/:id` | [`UsuariosScreen`](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Creación de Usuario** | Usuarios | `Usuarios: Registrar` | `POST /api/usuarios` | [`UsuariosScreen` (Diálogo)](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Edición de Usuario** | Usuarios | `Usuarios: Editar` | `PUT /api/usuarios/:id` | [`UsuariosScreen` (Diálogo)](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Activar/Inactivar Usuario** | Usuarios | `Usuarios: Cambiar estado` | `PATCH /api/usuarios/:id/estado` | [`UsuariosScreen` (Acción)](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Consulta de Roles** | Roles y permisos | `Roles y permisos: Consultar`| `GET /api/roles` | [`UsuariosScreen` (Tab 2)](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Consulta de Permisos** | Roles y permisos | `Roles y permisos: Consultar`| `GET /api/roles/permisos-disponibles` | [`UsuariosScreen`](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Asignación de Matriz RBAC**| Roles y permisos | `Roles y permisos: Editar` | `PUT /api/roles/:id/permisos` | [`UsuariosScreen`](file:///lib/presentation/screens/usuarios_screen.dart) | `UsuarioRolProvider` |
| **Consulta de Clientes** | Clientes | `Clientes: Consultar` | `GET /api/clientes` | [`ClientesScreen`](file:///lib/presentation/screens/clientes_screen.dart) | `ClienteProvider` |
| **Detalle de Cliente** | Clientes | `Clientes: Ver detalle` | `GET /api/clientes/:doc` | [`ClientesScreen`](file:///lib/presentation/screens/clientes_screen.dart) | `ClienteProvider` |
| **Creación de Cliente** | Clientes | `Clientes: Registrar` | `POST /api/clientes` | [`ClientesScreen` (Diálogo)](file:///lib/presentation/screens/clientes_screen.dart) | `ClienteProvider` |
| **Edición de Cliente** | Clientes | `Clientes: Editar` | `PUT /api/clientes/:doc` | [`ClientesScreen` (Diálogo)](file:///lib/presentation/screens/clientes_screen.dart) | `ClienteProvider` |
| **Activar/Inactivar Cliente** | Clientes | `Clientes: Cambiar estado` | `PATCH /api/clientes/:doc/estado` | [`ClientesScreen` (Acción)](file:///lib/presentation/screens/clientes_screen.dart) | `ClienteProvider` |
| **Catálogo de Categorías** | Catálogos | `Categorías: Consultar` | `GET /api/categorias` | [`ProductosScreen`](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Catálogo de Ubicaciones** | Catálogos | `Categorías: Consultar` | `GET /api/ubicaciones` | Modal de lotes / compras | `ApiClient` |
| **Catálogo Geográfico** | Catálogos | Autenticado | `GET /api/departamentos`, `GET /api/municipios` | Formularios de clientes/proveedores | `ApiClient` |
| **Consulta de Productos** | Productos | `Productos: Consultar` | `GET /api/productos` | [`ProductosScreen` (Tab 1)](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Detalle de Producto** | Productos | `Productos: Ver detalle` | `GET /api/productos/:id` | [`ProductosScreen`](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Creación de Producto** | Productos | `Productos: Registrar` | `POST /api/productos` | [`ProductosScreen` (Diálogo)](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Edición de Producto** | Productos | `Productos: Editar` | `PUT /api/productos/:id` | [`ProductosScreen` (Diálogo)](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Activar/Inactivar Producto**| Productos | `Productos: Cambiar estado` | `PATCH /api/productos/:id/estado` | [`ProductosScreen` (Acción)](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Monitoreo de Stock Real** | Productos | `Productos: Consultar` | `GET /api/productos/stock` | [`ProductosScreen` (Tab 2)](file:///lib/presentation/screens/productos_screen.dart) | `ProductoProvider` |
| **Registro de Compra** | Compras | `Compras: Registrar` | `POST /api/compras` | Pantalla de Compras | `CompraProvider` / API |
| **Generación de Lote Compra**| Compras | `Compras: Registrar` | `POST /api/compras/:id/lote` | Pantalla de Compras | `CompraProvider` / API |
| **Anulación de Compra** | Compras | `Compras: Anular` | `PATCH /api/compras/:id/anular` | Pantalla de Compras | `CompraProvider` / API |
| **Orden de Producción** | Producción | `Producción: Registrar` | `POST /api/produccion` | [`ProduccionScreen`](file:///lib/presentation/screens/produccion_screen.dart) | `ProduccionProvider` |
| **Finalización de Producción**| Producción | `Producción: Editar` | `PATCH /api/produccion/:id/finalizar` | [`ProduccionScreen`](file:///lib/presentation/screens/produccion_screen.dart) | `ProduccionProvider` |
| **Punto de Venta (POS)** | Ventas | `Ventas: Registrar` | `POST /api/ventas` | [`VentasPosScreen`](file:///lib/presentation/screens/ventas_pos_screen.dart) | `VentaProvider` |
| **Anulación de Venta** | Ventas | `Ventas: Anular` | `PATCH /api/ventas/:id/anular` | [`VentasPosScreen`](file:///lib/presentation/screens/ventas_pos_screen.dart) | `VentaProvider` |
| **Dashboard Resumen** | Dashboard | `Dashboard: Consultar` | `GET /api/dashboard/resumen` | [`DashboardScreen`](file:///lib/presentation/screens/dashboard_screen.dart) | `DashboardProvider` |
| **Dashboard Gráficas** | Dashboard | `Dashboard: Consultar` | `GET /api/dashboard/ventas` | [`DashboardScreen`](file:///lib/presentation/screens/dashboard_screen.dart) | `DashboardProvider` |
| **Verificación de Salud** | Infraestructura | Público | `GET /health` | Monitor de Conectividad | `ApiClient` |

---

## 2. Cobertura de Requisitos de Calidad

1. **FEFO Invisible al Cajero**: En `POST /api/ventas`, el backend consume primero los lotes más próximos a vencer sin intervención manual del usuario de la caja, garantizando rotación óptima de inventario perecedero.
2. **Validación Preventiva en POS**: En `VentasPosScreen`, el carrito de compra valida en tiempo real que la cantidad solicitada no exceda el `stockVendible` del producto antes de intentar registrar la venta, evitando bloqueos operativos.
3. **Manejo Centralizado de Errores**: Todo error `400` y `409` del backend es recibido como `{ "error": "mensaje legible en español" }` por `ApiClient`, lanzado como `ApiException` y desplegado en SnackBars de alerta contextuales.
4. **Protección de Datos Fundamentales**:
   - El Cliente General (`CC 222222222222`) no puede ser inactivado.
   - El Administrador Principal (`id_usuario = 1`) no puede ser inactivado.
