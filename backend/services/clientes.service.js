'use strict';

const repo = require('../repositories/clientes.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

async function listar(query) {
  return repo.listar({ busqueda: query.busqueda||'', estado: parseBool(query.estado) });
}

async function detalle(numero_documento) {
  const c = await repo.findByDocumento(numero_documento);
  if (!c) { const e = new Error('Cliente no encontrado.'); e.status = 404; throw e; }
  return c;
}

async function crear(datos) {
  const { numero_documento, tipo_documento, nombre_cliente } = datos;
  if (!numero_documento || !tipo_documento || !nombre_cliente) {
    const e = new Error('Campos obligatorios: numero_documento, tipo_documento, nombre_cliente.');
    e.status = 400; throw e;
  }
  if (!['CC','CE','NIT','PAS'].includes(tipo_documento)) {
    const e = new Error('tipo_documento debe ser CC, CE, NIT o PAS.'); e.status = 400; throw e;
  }

  const campo = await repo.checkDuplicado(numero_documento, nombre_cliente, datos.correo);
  if (campo) {
    const e = new Error(`Ya existe un cliente con ese ${campo}.`); e.status = 409; throw e;
  }

  await repo.crear(datos);
  return repo.findByDocumento(numero_documento);
}

async function editar(numero_documento, datos) {
  const c = await repo.findByDocumento(numero_documento);
  if (!c) { const e = new Error('Cliente no encontrado.'); e.status = 404; throw e; }

  if (datos.tipo_documento && !['CC','CE','NIT','PAS'].includes(datos.tipo_documento)) {
    const e = new Error('tipo_documento debe ser CC, CE, NIT o PAS.'); e.status = 400; throw e;
  }

  // Verificar unicidad de nombre y correo excluyendo el cliente actual
  const campo = await repo.checkDuplicado(
    numero_documento,
    datos.nombre_cliente || c.nombre_cliente,
    datos.correo !== undefined ? datos.correo : c.correo,
    numero_documento  // excluir el propio registro
  );
  if (campo && campo !== 'numero_documento') {
    const e = new Error(`Ya existe un cliente con ese ${campo}.`); e.status = 409; throw e;
  }

  await repo.editar(numero_documento, datos);
  return repo.findByDocumento(numero_documento);
}

async function cambiarEstado(numero_documento, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('estado debe ser boolean.'); e.status = 400; throw e;
  }
  const c = await repo.findByDocumento(numero_documento);
  if (!c) { const e = new Error('Cliente no encontrado.'); e.status = 404; throw e; }
  await repo.cambiarEstado(numero_documento, estado);
  return repo.findByDocumento(numero_documento);
}

async function eliminar(numero_documento) {
  const c = await repo.findByDocumento(numero_documento);
  if (!c) { const e = new Error('Cliente no encontrado.'); e.status = 404; throw e; }
  await repo.eliminar(numero_documento);
}

module.exports = { listar, detalle, crear, editar, cambiarEstado, eliminar };
