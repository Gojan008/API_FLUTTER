# Comercializadora Fresas del Oriente — Documentación Técnica

**Cliente:** Elkin García · metalcristo1980@outlook.com · 3187908587  
**Equipo ADSO Ficha 3312822 — SENA Regional Antioquia:**  
Daniel Felipe Borja Martínez · Angie Melissa Heredia Londoño · Daniel Humberto Parra Montoya  
**Fecha:** Noviembre 2026 · Versión: 1.0.0

---

## 1. Arquitectura del Sistema

El sistema implementa una arquitectura desacoplada cliente-servidor con base de datos relacional PostgreSQL administrada en la nube:

```mermaid
graph TD
    subgraph Frontend ["Cliente Flutter (Multiplataforma Web / Móvil)"]
        UI["Capa de Presentación (Screens, Widgets, Material 3)"]
        PROV["Capa de Estado (ChangeNotifier / Provider)"]
        DOM["Capa de Dominio (Entities, Repositories Interfaces)"]
        DATA["Capa de Datos (Models, Repositories Impl, ApiClient HTTP)"]
        UI --> PROV --> DOM
        DATA -.->|Implementa| DOM
        PROV --> DATA
    end

    subgraph Backend ["Servidor REST (Node.js 20+ / Express 5)"]
        MW["Middlewares (CORS, Express.json, Autenticar, Autorizar RBAC)"]
        ROUTES["Enrutadores (/api/*)"]
        SVC["Servicios de Negocio (Validaciones, FEFO, Cálculos)"]
        REPO["Repositorios (Consultas SQL parametrizadas, Pool pg)"]
        MW --> ROUTES --> SVC --> REPO
    end

    subgraph Database ["Base de Datos Cloud (Neon Free Tier)"]
        PG[("PostgreSQL 18.7\nZona horaria: America/Bogota\nTransacciones ACID (BEGIN / COMMIT / ROLLBACK)")]
        REPO -->|Pool pg sslmode=verify-full| PG
    end

    DATA -->|HTTP REST JSON / Bearer JWT| MW
```

### 1.1 Diagrama de Despliegue en Producción

```mermaid
flowchart LR
    subgraph Cliente ["Cliente de Usuario"]
        Browser["Navegador Web / App Móvil\nFlutter Web / Android\nApiClient baseUrl: --dart-define=API_URL"]
    end

    subgraph CloudRender ["Render (PaaS)"]
        RenderService["Render Web Service\nNode.js 20+ / Express 5 API REST\nPuerto dinámico $PORT\nHealth Check: /health"]
    end

    subgraph CloudNeon ["Neon (Cloud Serverless Postgres)"]
        NeonDB[("PostgreSQL 18.7\nProyecto: neondb\nAWS us-east-2\nSSL verify-full")]
    end

    Browser -->|"HTTPS (Puerto 443)\nAuthorization: Bearer <JWT>"| RenderService
    RenderService -->|"TCP TLS Encrypted (Puerto 5432)\nDATABASE_URL"| NeonDB
```

---

## 2. Instalación y Configuración

### 2.1 Requisitos del Sistema
- **Node.js**: versión `>= 20.0.0` (verificado en v26.13.1)
- **npm**: versión `>= 10.0.0`
- **Flutter SDK**: versión `>= 3.24.0` (Dart `>= 3.5.0`)
- **Navegador**: Google Chrome (para ejecución Web)

### 2.2 Variables de Entorno (`backend/.env`)

Copiar la plantilla [`backend/.env.example`](file:///backend/.env.example) como `.env` y configurar:

```env
PORT=3000
DATABASE_URL=postgresql://neondb_owner:CONTRASEÑA@ep-cool-butterfly-a51g7f8e.us-east-2.aws.neon.tech/neondb?sslmode=verify-full
JWT_SECRET=Melisa@123.
ADMIN_EMAIL=admin@gmail.com
ADMIN_PASSWORD=fresas123
DIAS_ALERTA=3
```

---

## 3. Credenciales Reales de Acceso

El sistema arranca con un usuario administrador pre-sembrado en Neon con rol de acceso total:

| Parámetro | Valor de Producción / Desarrollo |
|---|---|
| **Correo electrónico** | `admin@gmail.com` |
| **Contraseña** | `fresas123` |
| **Rol** | `Administrador` |
| **Permisos asignados** | 60 pares `(Permiso, Privilegio)` — Control total de todos los módulos |
| **Cliente General por Defecto** | CC `222222222222` — `"Cliente General / Final"` (Protegido contra inactivación) |

---

## 4. Ejecución del Proyecto

### 4.1 Backend (Node.js)
```bash
cd backend
npm install
node server.js
# Servidor escuchando en http://localhost:3000
```

### 4.2 Frontend (Flutter)
```bash
# Modo desarrollo local (conecta automáticamente a http://localhost:3000):
flutter pub get
flutter run -d chrome

# Modo producción (apuntando a Render):
flutter run -d chrome --dart-define=API_URL=https://NOMBRE-SERVICIO.onrender.com

# Compilación para despliegue web estático:
flutter build web --dart-define=API_URL=https://NOMBRE-SERVICIO.onrender.com
```

### 4.3 Pruebas Automatizadas y Calidad
```bash
# Análisis estático (0 issues):
flutter analyze

# Suite de pruebas unitarias y de widgets (11/11 aprobadas):
flutter test
```

---

## 5. Tabla de Evidencia HTTP <-> Endpoint

Todos los métodos han sido probados y validados contra el contrato de datos real con respuestas JSON crudas:

| Módulo | Método | Endpoint | Código | Payload de Envío / Parámetros | JSON de Respuesta Crudo Verificado |
|---|---|---|---|---|---|
| **Salud** | `GET` | `/health` | `200 OK` | Ninguno | `{"status":"ok","db":"conectada"}` |
| **Auth** | `POST` | `/api/auth/login` | `200 OK` | `{"correo":"admin@gmail.com","contrasenia":"fresas123"}` | `{"token":"eyJhbG...","usuario":{"id_usuario":1,"nombre":"Admin","rol":"Administrador","permisos":[{"permiso":"Ventas","privilegio":"Registrar"},...]}}` |
| **Auth** | `GET` | `/api/auth/me` | `200 OK` | Header `Bearer <token>` | `{"id_usuario":1,"nombre":"Admin","apellido":"Fresas","correo":"admin@gmail.com","rol":"Administrador","permisos":[...]}` |
| **Clientes** | `GET` | `/api/clientes` | `200 OK` | Query `?busqueda=&estado=true` | `[{"numero_documento":"222222222222","tipo_documento":"CC","nombre_cliente":"Cliente General / Final","estado":true,...}]` |
| **Clientes** | `POST` | `/api/clientes` | `201 Created` | `{"numero_documento":"EVIDENCIA_CLI","tipo_documento":"CC","nombre_cliente":"Cliente Evidencia","correo":"evidencia@fresas.co","telefono":"3001234567","direccion":"Calle Falsa 123"}` | `{"numero_documento":"EVIDENCIA_CLI","tipo_documento":"CC","nombre_cliente":"Cliente Evidencia","telefono":"3001234567","correo":"evidencia@fresas.co","direccion":"Calle Falsa 123","id_municipio":null,"estado":true}` |
| **Clientes** | `PUT` | `/api/clientes/:doc` | `200 OK` | `{"nombre_cliente":"Cliente Evidencia Editado","telefono":"3009876543"}` | `{"numero_documento":"EVIDENCIA_CLI","tipo_documento":"CC","nombre_cliente":"Cliente Evidencia Editado","telefono":"3009876543","estado":true,...}` |
| **Clientes** | `PATCH` | `/api/clientes/:doc/estado` | `200 OK` | `{"estado":false}` | `{"numero_documento":"EVIDENCIA_CLI","tipo_documento":"CC","estado":false,...}` |
| **Productos** | `GET` | `/api/productos` | `200 OK` | Query `?busqueda=&tipo_producto=Fresca` | `[{"id_producto":2,"nombre_categoria":"Calibre 1","tipo_producto":"Fresca","presentacion":"Granel","precio_venta_detal":"12000.00",...}]` |
| **Productos** | `GET` | `/api/productos/stock` | `200 OK` | Ninguno | `[{"id_producto":1,"nombre_categoria":"Calibre 1","tipo_producto":"Congelada","stock_vendible":"0.00","stock_vencido":"0.00","stock_minimo":"5.00","stock_bajo":true},...]` |
| **Productos** | `POST` | `/api/productos` | `201 Created` | `{"id_categoria":1,"tipo_producto":"Fresca","presentacion":"Evidencia Box 5kg","unidad_medida":"kg","precio_compra":8000,"precio_venta_detal":12000,"precio_venta_mayorista":10000,"stock_minimo":5}` | `{"id_producto":9,"id_categoria":1,"tipo_producto":"Fresca","presentacion":"Evidencia Box 5kg","unidad_medida":"kg","peso_unidad_kg":null,"precio_compra":"8000.00","precio_venta_detal":"12000.00","precio_venta_mayorista":"10000.00","stock_minimo":"5.00","estado":true,"nombre_categoria":"Calibre 1"}` |
| **Productos** | `PUT` | `/api/productos/:id` | `200 OK` | `{"presentacion":"Evidencia Box 5kg Editada","precio_venta_detal":12500}` | `{"id_producto":9,"id_categoria":1,"tipo_producto":"Fresca","presentacion":"Evidencia Box 5kg Editada","precio_venta_detal":"12500.00",...}` |
| **Productos** | `PATCH` | `/api/productos/:id/estado` | `200 OK` | `{"estado":false}` | `{"id_producto":9,"id_categoria":1,"estado":false,...}` |
| **Catálogos** | `GET` | `/api/categorias` | `200 OK` | Ninguno | `[{"id_categoria":1,"nombre_categoria":"Calibre 1","estado":true},{"id_categoria":2,"nombre_categoria":"Calibre 2","estado":true},...]` |
| **Catálogos** | `GET` | `/api/departamentos` | `200 OK` | Ninguno | `[{"id_departamento":1,"nombre_departamento":"Antioquia"},...]` |
| **Catálogos** | `GET` | `/api/municipios` | `200 OK` | Query `?id_departamento=1` | `[{"id_municipio":1,"nombre_municipio":"Medellín","id_departamento":1},...]` |
| **Usuarios** | `GET` | `/api/usuarios` | `200 OK` | Query `?busqueda=` | `[{"id_usuario":1,"nombre":"Admin","apellido":"Fresas","correo":"admin@gmail.com","telefono":null,"estado":true,"rol":"Administrador"}]` |
| **Usuarios** | `POST` | `/api/usuarios` | `201 Created` | `{"id_rol":2,"nombre":"Operario","apellido":"Test","correo":"operario@fresas.co","contrasenia":"operario123"}` | `{"id_usuario":2,"nombre":"Operario","apellido":"Test","correo":"operario@fresas.co","rol":"Operario","estado":true}` |
| **Roles** | `GET` | `/api/roles` | `200 OK` | Ninguno | `[{"id_rol":1,"nombre_rol":"Administrador","estado":true,"permisos":[...]},{"id_rol":2,"nombre_rol":"Operario","estado":true,...},{"id_rol":3,"nombre_rol":"Vendedor","estado":true,...}]` |
| **Roles** | `GET` | `/api/roles/permisos-disponibles` | `200 OK` | Ninguno | `[{"id_permiso":1,"nombre_permiso":"Usuarios","id_privilegio":1,"nombre_privilegio":"Consultar"},...]` (60 pares disponibles) |
| **Compras** | `POST` | `/api/compras` | `201 Created` | `{"id_proveedor":1,"numero_factura":"F-001","items":[{"id_producto":2,"cantidad":20,"precio_unitario":8000}]}` | `{"id_compra":1,"numero_factura":"F-001","total_compra":"160000.00","estado":"Completada"}` |
| **Producción** | `POST` | `/api/produccion` | `201 Created` | `{"id_lote_origen":1,"id_producto_destino":1,"cantidad_origen":10,"cantidad_obtenida":8}` | `{"id_produccion":1,"merma_kg":2,"id_lote_nuevo":2}` |
| **Ventas** | `POST` | `/api/ventas` | `201 Created` | `{"numero_documento_cliente":"222222222222","tipo_precio":"detal","items":[{"id_producto":2,"cantidad":1}],"pagos":[{"metodo_pago":"Efectivo","monto":12000}]}` | `{"id_venta":1,"total_venta":"12000.00","estado":"Completada","detalles":[{"id_producto":2,"cantidad":"1.00","precio_unitario":"12000.00"}]}` |
| **Ventas** | `PATCH` | `/api/ventas/:id/anular` | `200 OK` | `{"motivo":"Error cajero"}` | `{"id_venta":1,"estado":"Anulada","motivo_anulacion":"Error cajero"}` |
| **Dashboard** | `GET` | `/api/dashboard/resumen` | `200 OK` | Ninguno | `{"ventas_dia":{"cantidad":0,"importe":0},"ventas_mes":{"cantidad":0,"importe":0},"ingresos_mes":0,"costos_mes":0,"utilidad_mes":0,"top_5_productos":[],"alertas_stock_bajo":[...],"alertas_vencimiento":[]}` |
| **Dashboard** | `GET` | `/api/dashboard/ventas` | `200 OK` | Query `?desde=2026-11-01&hasta=2026-11-30` | `{"resumen":{"total_ventas":0,"total_ingresos":0},"serie_diaria":[]}` |

---

## 6. Seguridad y Buenas Prácticas

1. **Autenticación JWT**: Tokens firmados con HMAC SHA-256 (`jsonwebtoken`) con expiración y payload RBAC precalculado.
2. **Criptografía**: Contraseñas hasheadas con salt rounds en `bcryptjs`.
3. **Atomicidad en Base de Datos**: Todas las transacciones complejas (ventas con asignación FEFO, compras con generación de lotes, conversiones de producción y anulaciones) se ejecutan dentro de bloques `BEGIN...COMMIT` / `ROLLBACK`. Si el stock disponible en los lotes no alcanza, la operación falla por completo dejando intacto el stock y la cuenta de ventas (probado con `ROLLBACK` total verificado).
4. **Protección de Datos Clave**:
   - `id_usuario = 1` (Admin) protegido en frontend y backend.
   - `numero_documento = '222222222222'` (Cliente General) protegido contra inactivación.
5. **Control de Orígenes (CORS)**: Habilitado en backend para permitir comunicación fluida desde el cliente Flutter Web.
