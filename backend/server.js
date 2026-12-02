'use strict';

require('dotenv').config();
const express = require('express');
const cors    = require('cors');
const pool    = require('./db');

const app  = express();
const PORT = process.env.PORT || 3000;

// Middleware global
app.use(cors());
app.use(express.json());

// Rutas
app.use('/api/auth',        require('./routes/auth.routes'));
app.use('/api/perfil',      require('./routes/perfil.routes'));
app.use('/api/usuarios',    require('./routes/usuarios.routes'));
app.use('/api/roles',       require('./routes/roles.routes'));
app.use('/api',             require('./routes/catalogos.routes'));   // /api/departamentos, /municipios, /ubicaciones, /categorias
app.use('/api/productos',   require('./routes/productos.routes'));
app.use('/api/proveedores', require('./routes/proveedores.routes'));
app.use('/api/clientes',    require('./routes/clientes.routes'));
app.use('/api/compras',    require('./routes/compras.routes'));
app.use('/api/produccion', require('./routes/produccion.routes'));
app.use('/api/ventas',     require('./routes/ventas.routes'));
app.use('/api/dashboard', require('./routes/dashboard.routes'));

// GET /health — estado real de la conexión a la BD
app.get('/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', db: 'conectada' });
  } catch {
    res.status(503).json({ status: 'error', db: 'no conectada' });
  }
});

// Manejador global de errores
app.use((err, _req, res, _next) => {
  console.error('Error no controlado:', err);
  res.status(500).json({ error: 'Error interno del servidor.' });
});

app.listen(PORT, () => {
  console.log(`Servidor corriendo en http://localhost:${PORT}`);
});
