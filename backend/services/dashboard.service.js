'use strict';

const repo = require('../repositories/dashboard.repository');

const DIAS_ALERTA_DEFAULT = 3;

async function resumen() {
  const dias = parseInt(process.env.DIAS_ALERTA, 10) || DIAS_ALERTA_DEFAULT;
  return repo.resumen(dias);
}

async function ventasPorRango(query) {
  const { desde, hasta } = query;

  if (!desde || !hasta) {
    throw Object.assign(
      new Error('Los parámetros desde y hasta son obligatorios (formato YYYY-MM-DD).'),
      { status: 400 }
    );
  }

  // Validar formato de fecha
  const reFecha = /^\d{4}-\d{2}-\d{2}$/;
  if (!reFecha.test(desde) || !reFecha.test(hasta)) {
    throw Object.assign(
      new Error('Las fechas deben tener formato YYYY-MM-DD.'),
      { status: 400 }
    );
  }

  if (new Date(desde) > new Date(hasta)) {
    throw Object.assign(
      new Error('La fecha "desde" no puede ser posterior a "hasta".'),
      { status: 400 }
    );
  }

  return repo.ventasPorRango(desde, hasta);
}

module.exports = { resumen, ventasPorRango };
