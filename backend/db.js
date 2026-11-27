'use strict';

const { Pool } = require('pg');

// Pool singleton: se reutiliza en todo el proceso Node.js.
// options: fuerza zona horaria America/Bogota en cada conexión
// (Neon corre en UTC; sin esto CURRENT_DATE y LOCALTIMESTAMP
//  devuelven hora UTC y el corte de caja diario sale incorrecto).
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
  options: "-c timezone=America/Bogota",
});

pool.on('error', (err) => {
  console.error('Error inesperado en cliente del pool:', err.message);
});

module.exports = pool;
