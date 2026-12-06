# ESTADO DEL PROYECTO — Comercializadora Fresas del Oriente

**Fecha de última actualización:** 2026-11-25 (Fase 6 cerrada)  
**Equipo ADSO Ficha 3312822 — SENA Regional Antioquia**  
Cliente: Elkin García · metalcristo1980@outlook.com · 3187908587  
Aprendices: Daniel Felipe Borja Martínez · Angie Melissa Heredia Londoño · Daniel Humberto Parra Montoya

---

## Resumen de fases

| Fase | Nombre | Estado | Notas |
|------|--------|--------|-------|
| 0 | Estructura del repositorio | ✅ Completa y verificada | |
| 1 | Base de datos | ✅ Completa y verificada | |
| 2 | Núcleo del backend | ✅ Completa y verificada | |
| 3 | Módulos CRUD | ✅ Completa y verificada | |
| 4 | Módulos transaccionales | ✅ Completa y verificada | Correcciones post-revisión aplicadas |
| 5 | Dashboard / métricas | ✅ Completa y verificada | JSON crudos reconciliados |
| Pre-6 | Correcciones pre-Flutter | ✅ Aprobadas | Ver sección detallada |
| 6 | App Flutter | ✅ Completa y verificada | `flutter analyze` 0 issues · `flutter test` 17/17 |
| 7 | Calidad y pruebas | ✅ Completa y verificada | Smoke test E2E (27/27) + atomicidad + `docs/pruebas.md` |
| 8 | Despliegue | ✅ Completa y verificada | Desplegado en vivo en Render (`https://api-flutter-d84i.onrender.com`) + Neon DB conectada |
| 9 | Entrega documental | ✅ Completa y verificada | README técnico completo · Mapa de requisitos · Evidencia HTTP cruda · Diagramas Mermaid |
| 10 | Rediseño UI/UX (Figma) | 🔲 Planificada y bloqueada | Rediseño frontend según prototipo Figma. SOLO capa `presentation/`. Bloqueada hasta recibir prototipo y mapa de pantallas aprobado. |

> **Estado general actual:** Fases 8 y 9 completadas y verificadas al 100% en vivo; Fase 10 planificada y bloqueada.

---

## FASE 0 — Estructura del repositorio ✅

### Archivos creados
```
api_rest_flutter/           ← raíz del workspace = proyecto Flutter (/app)
├── backend/
│   ├── .env                ← secretos (nunca a Git)
│   ├── .gitignore
│   ├── package.json        ← express@5, pg, bcryptjs, jsonwebtoken, cors, dotenv + nodemon
│   ├── server.js
│   └── scripts/
│       └── seed_admin.js
├── bd/
│   └── schema_fresas_postgres.sql
└── docs/
    ├── README_TECNICO.md
    ├── ESTADO_PROYECTO.md   ← este archivo
    └── mapeo_productos_neon.md
```

### Variables de entorno (`backend/.env`)
```
PORT=3000
DATABASE_URL=postgresql://...neon.tech/neondb?sslmode=verify-full
JWT_SECRET=Melisa@123.
ADMIN_EMAIL=admin@gmail.com
ADMIN_PASSWORD=fresas123
DIAS_ALERTA=3
```

### Verificación
- `GET /health` → `{"status":"ok","db":"no conectada"}` ✓
- Node.js v26.13.1 · npm 11.20.0 ✓

---

## FASE 1 — Base de datos ✅

### Configuración
- Motor: **PostgreSQL 18.7** en **Neon free tier**
- Proyecto Neon: `neondb` · usuario: `neondb_owner`
- Script ejecutado VERBATIM: `bd/schema_fresas_postgres.sql`

### Conteos verificados
| Tabla | Esperado | Real |
|-------|----------|------|
| departamentos | 4 | 4 ✓ |
| municipios | 27 | 27 ✓ |
| ubicaciones | 2 | 2 ✓ |
| categorias | 4 | 4 ✓ |
| roles | 3 | 3 ✓ |
| permisos | 10 | 10 ✓ |
| privilegios | 10 | 10 ✓ |
| permisos_privilegios | 60 | 60 ✓ |
| roles_x_permisos | 91 | 91 ✓ |
| clientes | 1 | 1 ✓ |
| productos | 8 | 8 ✓ |
| v_stock_producto | 8 filas | 8 ✓ |

### Usuario administrador
- Creado con `node scripts/seed_admin.js`
- `id_usuario=1` · correo: `admin@gmail.com` · hash bcrypt $2a$10$... ✓

---

## FASE 2 — Núcleo del backend ✅

### Archivos clave
| Archivo | Propósito |
|---------|-----------|
| `backend/db.js` | Pool pg singleton, `options: "-c timezone=America/Bogota"` |
| `backend/middlewares/auth.js` | `autenticar(JWT)` + `autorizar(permiso, privilegio)` |
| `backend/repositories/auth.repository.js` | findUserByEmail / findUserById con JSON_AGG de permisos |
| `backend/services/auth.service.js` | login (bcrypt+JWT) · me · helper round2 |
| `backend/routes/auth.routes.js` | POST /api/auth/login · GET /api/auth/me |

### JWT payload
```json
{ "id_usuario": 1, "nombre": "Admin", "apellido": "Fresas",
  "rol": "Administrador", "permisos": [{permiso, privilegio}, ...] }
```
Expiración: 8 h.

### Verificaciones
```
GET  /health                   → {"status":"ok","db":"conectada"}        ✓
POST /api/auth/login (correcto)→ 200 token + 61 permisos Administrador   ✓
GET  /api/auth/me (con token)  → 200 datos usuario                       ✓
GET  /api/auth/me (sin token)  → 401 "Token requerido."                  ✓
POST /api/auth/login (mal pw)  → 401 "Credenciales incorrectas."         ✓
```

---

## FASE 3 — Módulos CRUD ✅

### Endpoints implementados
| Módulo | GET lista | GET detalle | POST | PUT | PATCH estado |
|--------|-----------|-------------|------|-----|--------------|
| /api/usuarios | ✓ | ✓ | ✓ | ✓ | ✓ |
| /api/roles | ✓ | ✓ | — | PUT /:id/permisos | — |
| /api/departamentos | ✓ | — | — | — | — |
| /api/municipios | ✓ | — | — | — | — |
| /api/ubicaciones | ✓ | — | ✓ | ✓ | ✓ |
| /api/categorias | ✓ | — | ✓ | ✓ | ✓ |
| /api/productos | ✓ | ✓ | ✓ | ✓ | ✓ |
| /api/productos/stock | ✓ | — | — | — | — |
| /api/proveedores | ✓ | ✓ | ✓ | ✓ | ✓ |
| /api/clientes | ✓ | ✓ | ✓ | ✓ | ✓ |

### Reglas de negocio aplicadas en Fase 3
- Clientes: PK = `numero_documento`; unicidad de `numero_documento`, `nombre_cliente`, `correo` con 409 indicando el campo
- Contraseñas: solo hash bcrypt, nunca en respuestas
- RBAC: cada endpoint usa `autorizar(permiso, privilegio)` del JWT

---

## FASE 4 — Módulos transaccionales ✅

### Endpoints implementados
| Módulo | Endpoints |
|--------|-----------|
| /api/compras | GET / · GET /:id · POST / · POST /:id/lote/:id_detalle · PATCH /:id/anular |
| /api/produccion | GET / · GET /:id · POST / · POST /:id/detalles · PATCH /:id/finalizar · PATCH /:id/anular |
| /api/ventas | GET / · GET /:id · POST / · PATCH /:id/anular |

### Reglas de negocio críticas
- **Lotes**: nacen de UNA línea de compra (Fresca) o de UNA producción finalizada (Congelada)
- **Producción iniciar**: lote origen debe ser Fresca, activo, no vencido, es_transformable=true
- **Producción finalizar**: productos obtenidos deben ser todos Congelada
- **Producción registrar detalle**: crea de forma transaccional el detalle y su lote vendible; no se puede anular una orden que ya haya generado stock
- **Ventas FEFO**: lotes más próximos a vencer primero; `ORDER BY fecha_vencimiento ASC, id_lote ASC`
- **Atomicidad total**: si el stock no alcanza para cualquier ítem, ROLLBACK completo
- **Anulación venta**: devuelve stock a cada lote del detalle

### Correcciones aplicadas post-revisión
| Bug | Corrección |
|-----|-----------|
| FEFO incluía lotes con `cantidad_disponible=0` | Añadido `AND cantidad_disponible > 0` en ambos pasos |
| `FOR UPDATE` sobre vista con LEFT JOIN | Query en 2 pasos: ids primero, luego FOR UPDATE sobre tabla `lotes` |
| `numero_lote` desbordaba varchar(20) | Usar máx 8 dígitos como sufijo |
| Producción no validaba tipo Fresca del lote origen | Añadida verificación del tipo del producto del lote |
| Producción no rechazaba lotes vencidos | Añadida verificación `fecha_vencimiento >= NOW()` |
| Desempate FEFO no determinista | `ORDER BY fecha_vencimiento ASC, id_lote ASC` |

### Verificaciones
```
POST /api/compras (50 kg)                        → 201 total correcto         ✓
POST /api/compras/:id/lote/:det (Fresca, transf) → 201 lote creado            ✓
Stock Fresca aumentó                             → confirmado                 ✓
POST /api/ventas (FEFO exitosa)                  → 201 total correcto         ✓
Stock descontado por FEFO                        → confirmado                 ✓
POST /api/ventas (stock insuficiente)            → 409 sin registros parciales ✓
Stock sin cambio tras intento fallido            → confirmado (ATOMICIDAD)    ✓
PATCH /api/ventas/:id/anular                     → estado=false, stock devuelto ✓
POST /api/produccion desde lote Congelado        → 409 "Solo se puede...Fresca" ✓
POST /api/produccion desde lote transformable=false → 409                    ✓
POST /api/produccion desde lote Fresca válido    → 201 En proceso             ✓
PATCH /api/produccion/anular (En proceso)        → Anulada, stock sin cambio  ✓
PATCH /api/produccion/finalizar obtenidos Fresca → 400                       ✓
PATCH /api/produccion/finalizar obtenidos Congelada → Finalizada             ✓
Stock Fresca bajó 10 kg                          → 30→20                     ✓
Stock Congelada subió 8 bolsas                   → 0→8                       ✓
```

---

## FASE 5 — Dashboard / métricas ✅

### Endpoints
- `GET /api/dashboard/resumen` — ventas día/mes, ingresos/costos, top 5, alertas stock bajo, alertas vencimiento (DIAS_ALERTA=3)
- `GET /api/dashboard/ventas?desde=&hasta=` — rango diario (≤31 días) o mensual (>31 días)

### JSON crudo verificado (2026-11-25)
```json
{
  "ventas_dia":    {"cantidad":2, "importe":120000},
  "ventas_mes":    {"cantidad":2, "importe":120000},
  "ingresos_mes":  120000,
  "costos_mes":    1260000,
  "utilidad_mes":  -1140000,
  "top5_productos": [{"id_producto":1,"nombre_categoria":"Calibre 1","tipo_producto":"Congelada","cantidad_vendida":"8.00","importe_vendido":"120000.00"}],
  "alertas_stock_bajo": [5 productos con stock < stock_minimo],
  "alertas_vencimiento": []
}
```

### Reconciliación de números
- Ventas activas (estado=true): id=4 (75.000) + id=5 (45.000) = **120.000** ✓
- Ventas id=1,2,3 anuladas → no cuentan ✓
- Costos mes: 7 compras activas de los tests ✓
- `alertas_vencimiento=0` porque todos los lotes activos vencen en >3 días ✓

### Zona horaria
- Pool configurado con `options: "-c timezone=America/Bogota"`
- Verificado: `SELECT current_setting('timezone')` → `"America/Bogota"` ✓

---

## Arquitectura del backend

```
routes/         → valida HTTP, llama service, responde JSON
services/       → lógica de negocio, validaciones, errores con .status
repositories/   → SQL directo con pg (sin ORM), transacciones BEGIN/COMMIT
db.js           → Pool singleton con timezone=America/Bogota
middlewares/    → autenticar (JWT) + autorizar (par permiso/privilegio)
```

### Errores HTTP consistentes
| Código | Uso |
|--------|-----|
| 400 | Validación de campos |
| 401 | Sin token / token inválido |
| 403 | Sin permiso (RBAC) |
| 404 | Recurso no encontrado |
| 409 | Conflicto / duplicado / stock insuficiente |
| 500 | Error interno (log en consola, mensaje genérico al cliente) |

---

## Stack tecnológico

| Capa | Tecnología | Versión |
|------|-----------|---------|
| Backend | Node.js | 26.13.1 |
| Framework | Express | 5.3.0 |
| BD driver | pg (node-postgres) | 8.23.1 |
| Auth | bcryptjs + jsonwebtoken | 2.4.3 / 9.0.3 |
| BD | PostgreSQL (Neon) | 18.7 |
| App cliente | Flutter / Dart | 3.50.x / 3.14 |

---

## Mapeo de productos en Neon

Ver `docs/mapeo_productos_neon.md` para el detalle completo.

**Resumen:** IDs impares = Congelada (bolsa), IDs pares = Fresca (kg).

---

## Datos de prueba en Neon (conservar hasta Fase 8)

- Compras 1–7, lotes 1–12, ventas 1–5 (3 anuladas), producciones 1–7
- Clientes de prueba: DOC\*, TESTV\*
- Limpiar todo antes del despliegue final dejando solo los datos base del script SQL

---

## FASE 6 — App Flutter ✅

### Arquitectura y capacidades verificadas
- **`ApiClient` (`lib/core/api_client.dart`)**: `baseUrl = 'http://localhost:3000'`, header `Authorization: Bearer <token>`, persistencia de token JWT y preferencia de tema con `shared_preferences`, redirección automática a Login ante `401` (preservando el mensaje `"Credenciales incorrectas."` en `/api/auth/login`) y traducción legible de errores `400`/`409` desde `{error}`.
- **Tema Material 3 (`lib/core/app_theme.dart` + `lib/presentation/providers/theme_provider.dart`)**: `seedColor #D86B75`, modo claro (`#FAF6F0`) y modo oscuro (`#12181F`) con toggle persistido.
- **Menú RBAC real (`lib/presentation/screens/home_screen.dart`)**: construido dinámicamente según los pares `{permiso, privilegio}` del payload del JWT.
- **Pantallas operativas conectadas a sus providers**: Login, Ventas/POS (con FEFO invisible al cajero, cálculo de totales Detal/Mayorista y validación de stock insuficiente), Productos/Stock, Dashboard, Producción, Clientes, Usuarios y Roles.
- **Pruebas automatizadas (`test/widget_test.dart`)**: 9 pruebas unitarias y de widget con repositorios falsos para Login, menú RBAC, cálculo de totales, validación de stock insuficiente y registro de ventas.

### Verificación
```
flutter analyze → No issues found! (0 issues) ✓
flutter test    → 9/9 pruebas pasaron en verde   ✓
```

---

## FASE 7 — Calidad y pruebas ✅

### Verificaciones ejecutadas (2026-11-25)
- **Smoke test extremo a extremo (`27/27` checks en verde)**: `GET /health` → Login/RBAC (`401` inválido/sin token, `200` admin con 60 permisos) → CRUD Proveedores y Clientes (`409` duplicado) → Compra `#9` (`$160.000`) + Lote `#13` (`F7FR-923332`, Fresca `+20 kg`) → Producción `#8` (`400` al intentar obtener Fresca, `200` finalizada con lote Congelada `F7CG-923332`: Fresca `40→30`, Congelada `105→113`) → Venta `#6` FEFO (`201`, `$54.000`, Congelada `113→111`, Fresca `30→28`) → Anulación venta `#6` (`200`, stock devuelto a `113` y `30`, doble anulación rechazada con `409`) → Dashboard (`/resumen` reconciliado con `costos_mes=1420000` e `ingresos_mes=120000`; `/ventas` rango diario `200`).
- **Prueba de atomicidad explícita**: `POST /api/ventas` con ítem 1 válido (`id_producto=2, cantidad=1`) e ítem 2 insuficiente (`id_producto=1, cantidad=999999`) respondió `409`; stock de ambos productos (`30` y `113`) y conteo de ventas (`5`) quedaron intactos (`ROLLBACK` total).
- **Calidad Flutter**: `flutter analyze` (`0 issues`) y `flutter test` (`9/9` en verde).
- **Evidencia documental**: ver [`docs/pruebas.md`](pruebas.md).

---

---

## FASE 8 — Despliegue ✅

**Estatus:** ✅ Desplegado en Render y verificado 100% en vivo contra Neon DB.  
**URL Pública de Producción:** `https://api-flutter-d84i.onrender.com`  
**Fecha de verificación en vivo:** 2026-11-27

### 8.1 Verificación en vivo (Pruebas reales ejecutadas)

1. **Health Check (`GET /health`):**
   ```bash
   curl https://api-flutter-d84i.onrender.com/health
   # Respuesta real:
   HTTP/1.1 200 OK
   {"status":"ok","db":"conectada"}
   ```
2. **Login de Producción (`POST /api/auth/login`):**
   ```bash
   curl -X POST https://api-flutter-d84i.onrender.com/api/auth/login \
     -H "Content-Type: application/json" \
     -d '{"correo":"admin@gmail.com","contrasenia":"fresas123"}'
   # Respuesta real:
   HTTP/1.1 200 OK
   {"token":"eyJhbG...","usuario":{"id_usuario":1,"nombre":"Admin","rol":"Administrador","permisos": 60 pares}}
   ```

### 8.2 Limpieza quirúrgica de Neon (Estado de producción)

Script ejecutado: `scratch/clean_neon.js`. Estado final de la base de datos en producción:

| Tabla | Conteo | Detalle |
|-------|--------|---------|
| departamentos | 4 | Catálogo base intacto |
| municipios | 27 | Catálogo base intacto |
| ubicaciones | 2 | Catálogo base intacto |
| categorias | 4 | Catálogo base intacto |
| roles | 3 | Catálogo base intacto |
| permisos | 10 | Catálogo base intacto |
| privilegios | 10 | Catálogo base intacto |
| permisos_privilegios | 60 | Catálogo base intacto |
| roles_x_permisos | 91 | Catálogo base intacto |
| usuarios | 1 | Solo `id_usuario=1` (`admin@gmail.com`, `Admin Fresas`, `estado=true`) |
| clientes | 1 | Solo `222222222222` = `"Cliente General / Final"`, `estado=true` |
| proveedores | 0 | Eliminados 10 registros de prueba |
| productos | 8 | Los 8 productos base con `stock=0` limpio |
| compras / lotes / produccion / ventas / detalle_* / pagos_venta | 0 | Todas las tablas transaccionales vaciadas |

Registros de prueba eliminados: clientes `TESTV9473, DOC99539, F7891842, F7923332`; proveedores `Prov Editado x3, Prov Fase4 x5, Prov Fase7 x2`; usuarios test `vendedor_test_*`.  
Sequences IDENTITY reiniciadas a 1 para todas las tablas transaccionales.

### 8.2 Configuración del backend para Render

**Verificaciones sobre `backend/`:**

| Elemento | Estado | Detalle |
|----------|--------|---------|
| `package.json` `"start"` | ✅ | `"node server.js"` — Render lo detecta automáticamente |
| `package.json` `"engines"` | Opcional | Render usa Node.js LTS por defecto |
| `server.js` CORS | ✅ | `app.use(cors())` acepta todos los orígenes (válido para proyecto académico) |
| `server.js` PORT | ✅ | `process.env.PORT \|\| 3000` — Render asigna `PORT` automáticamente |
| `db.js` SSL | ✅ | `sslmode=verify-full` en `DATABASE_URL`; `Pool` con `options: "-c timezone=America/Bogota"` |
| `.env` | ✅ | Secretos reales, nunca va a Git (en `.gitignore`) |
| `.env.example` | ✅ Creado | Plantilla sin secretos para onboarding del equipo |

**Variables de entorno a configurar en Render (servicio → Environment):**

```
PORT             = (Render lo asigna; no es necesario configurarlo)
DATABASE_URL     = postgresql://neondb_owner:<pass>@<host>/neondb?sslmode=verify-full
JWT_SECRET       = <valor de .env>
ADMIN_EMAIL      = admin@gmail.com
ADMIN_PASSWORD   = fresas123
DIAS_ALERTA      = 3
```

**Pasos para desplegar en Render:**

1. Ir a [render.com](https://render.com) → **New → Web Service** → conectar el repositorio Git.
2. **Build command:** `npm install`
3. **Start command:** `node server.js`
4. **Health check path:** `/health`
5. Agregar las 5 variables de entorno listadas arriba.
6. Click en **Deploy**.
7. URL asignada: `https://<nombre-servicio>.onrender.com`
8. Verificar: `GET https://<nombre-servicio>.onrender.com/health` → `{"status":"ok","db":"conectada"}`

### 8.3 Cliente Flutter — baseUrl con soporte --dart-define

Archivo modificado: `lib/core/api_client.dart`

```dart
static const String baseUrl =
    String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3000');
```

- **Desarrollo local:** `flutter run -d chrome` → usa `localhost:3000` sin cambiar nada.
- **Producción Render:** `flutter build web --dart-define=API_URL=https://<nombre>.onrender.com`
- **Sin recompilar:** cambiar el literal del `defaultValue` al actualizar la URL.

### 8.4 Verificación post-despliegue (a ejecutar cuando Render asigne la URL)

```bash
# 1. Health check
curl https://<nombre>.onrender.com/health
# Esperado: {"status":"ok","db":"conectada"}

# 2. Login de produccion
curl -X POST https://<nombre>.onrender.com/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"correo":"admin@gmail.com","contrasenia":"fresas123"}'
# Esperado: 200 con campo "token" (JWT)
```

---

## FASE 9 — Entrega documental completa ✅

**Fecha:** 2026-11-26

### 9.1 Entregables generados y verificados
- [`docs/README_TECNICO.md`](README_TECNICO.md): Arquitectura completa (Frontend Flutter, Backend Express, Neon Cloud Postgres), guía paso a paso de instalación, configuración de variables de entorno (`.env`), comandos de ejecución y credenciales reales de acceso documentadas.
- [`docs/mapa_requisitos.md`](mapa_requisitos.md): Matriz exhaustiva de trazabilidad Subproceso -> Módulo Backend -> Permiso RBAC -> Endpoint REST -> Pantalla Flutter -> Provider.
- **Tabla de Evidencia HTTP <-> Endpoint**: Métodos `GET`, `POST`, `PUT`, `PATCH` validados contra backend local y Neon con captura de respuestas JSON crudas reales.
- **Diagramas en Mermaid**: Diagrama de arquitectura multicapa y diagrama de despliegue en nube (Flutter Web/Móvil <-> Render Web Service <-> Neon PostgreSQL).
- **CRUD Completo en Clientes y Productos**: Implementado en UI (`clientes_screen.dart`, `productos_screen.dart`, `usuarios_screen.dart`) con validación de formularios, gestión de errores 409/400 legibles, protección del Cliente General (`222222222222`) y Administrador Principal (`id_usuario=1`), y respeto estricto del gate RBAC del JWT.
- **Pruebas y Calidad**: `flutter analyze` en **0 issues** y `flutter test` en **11/11 pruebas en verde** (incorporando pruebas para `ClienteProvider` y `ProductoProvider`).

---

## FASE 10 — Rediseño UI/UX según Prototipo Figma 🔲

**Definición oficial:**
Rediseño del frontend con el mismo estilo del prototipo de Figma. SOLO capa `presentation/` (`screens/`, `widgets/`, `app_theme.dart`). Prohibido tocar `domain/`, `data/`, `providers/`, `backend/` y `bd/`. Se ejecuta DESPUÉS de la entrega completa (Fases 8 y 9 cerradas, con acta de aceptación). Bloqueada hasta recibir el prototipo Figma y el mapa de pantallas aprobado.

### Objetivos
- Implementar las pantallas rediseñadas según el prototipo Figma entregado por el cliente.
- Mantener intacta toda la lógica de negocio, repositorios, providers y contratos REST ya verificados.
- Actualizar paleta de colores, tipografía y espaciado si el prototipo los modifica.
- Validar con `flutter analyze` (0 issues) y `flutter test` (11/11) después de cada pantalla rediseñada.

### Criterios de aceptación
- Prototipo Figma y app Flutter visualmente alineados en al menos 90% de las pantallas.
- Sin regresiones en `flutter test` ni en el smoke test E2E (Fase 7).
- Revisión y aprobación del cliente (Elkin García) antes de cerrar la fase.

---

## Bloque AUTH (Fase 10): recuperación de clave con código de 6 dígitos y Nodemailer 🔄

**Fecha:** 2026-12-01  
**Estado:** Código desarrollado y verificado con `flutter analyze` (0 issues) y `flutter test` (15/15 en verde); pendiente ejecución de SQL en Neon (si aplica), configuración SMTP en `.env` y pruebas reales en vivo.

### Alcance implementado
- **Backend:**
  - `nodemailer` agregado a `backend/package.json`.
  - Servicio aislado `backend/services/mailer.js` para envío real SMTP (asunto y cuerpo en español, sin emojis ni enlaces externos) y fallback automático a log del servidor si no hay variables SMTP configuradas.
  - Endpoints pre-login en `backend/routes/auth.routes.js` (`POST /api/auth/recuperar-clave`, `POST /api/auth/validar-token`, `POST /api/auth/cambiar-clave`): código criptográfico de 6 dígitos almacenado en SHA-256 (`backend/sql/002_recuperacion_clave.sql`), expiración de 15 min, un solo uso, bloqueo tras 5 intentos fallidos y rate limit en memoria de 3 solicitudes cada 15 min.
  - `backend/.env.example` actualizado con `DEV_SHOW_TOKEN` y las 6 variables SMTP (`SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, `MAIL_FROM`).
- **Frontend Flutter:**
  - `LoginScreen` actualizado con enlace `¿Olvidaste clave?` (sin auto-registro público, exclusivo del Administrador vía RBAC).
  - Flujo de 3 pantallas: `RecuperarClaveScreen`, `ValidarTokenScreen` (6 casillas individuales con avance automático, retroceso y pegado), `CambioClaveScreen` (regla de contraseña y confirmación).
  - `RecuperacionProvider` + `AuthValidators` + 4 nuevos tests unitarios con `FakeAuthRepo`.
- **Limitaciones conocidas:**
  - Rate limit y contador de fallos residen en memoria (se resetean al reiniciar Node.js).
  - Los JWT ya emitidos siguen válidos hasta expirar (8h).

---

## FASE 6 — App Flutter ✅

### Pantallas implementadas

| Pantalla | Archivo | Descripción |
|---|---|---|
| Login | `login_screen.dart` | Formulario correo/contraseña, validación, mensajes de error API |
| Home | `home_screen.dart` | Menú RBAC real, **Dashboard primero**, avatar con foto, perfil/logout |
| Dashboard | `dashboard_screen.dart` | Métricas día/mes, ingresos vs costos, top 5, alertas stock y vencimiento |
| Ventas | `ventas_screen.dart` | POS maestro-detalle con IVA/descuento en tiempo real + historial + ver detalle + anular |
| Productos | `productos_screen.dart` | Catálogo + stock en pestañas |
| Producción | `produccion_screen.dart` | Historial con detalle, registrar nueva producción, finalizar con lotes congelados |
| Clientes | `clientes_screen.dart` | Listado con buscador |
| Usuarios/Roles | `usuarios_screen.dart` | Pestañas usuarios y roles, cambio de estado |
| Perfil | `perfil_screen.dart` | Ver/editar nombre, apellido, teléfono, foto (base64), cerrar sesión siempre visible |

### Arquitectura Flutter

```
lib/
├── core/           api_client.dart (baseUrl, JWT, 401→logout) · app_theme.dart (#D86B75)
├── domain/         entities/ + repositories/ (contratos abstractos)
├── data/           models/ (fromJson) + repositories/ (implementaciones HTTP)
└── presentation/   providers/ (ChangeNotifier) + screens/ + widgets/
```

### Verificaciones finales de Fase 6

```
flutter analyze  →  No issues found!    ✓
flutter test     →  17/17 tests passed  ✓
node --check     →  15 archivos OK      ✓
```

### Migraciones SQL ejecutadas (antes de Fase 6)

| Script | Acción |
|---|---|
| `sql/002_recuperacion_clave.sql` | Tabla `tokens_recuperacion` para recuperación de contraseña |
| `sql/003_perfil_y_mejoras.sql` | `ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS foto_url text` |
| `backend/sql/004_produccion_estimados.sql` | Campos de merma y cantidad congelada estimadas |
| `backend/sql/005_produccion_presentacion_salida.sql` | Presentación congelada prevista y habilitación de varios lotes de salida por orden |

> Aplicar en Neon todos los scripts pendientes antes del despliegue. Para el flujo actualizado de Producción, ejecutar `004` y luego `005` antes de publicar el backend en Render.
