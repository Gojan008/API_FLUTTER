'use strict';

const repo = require('../repositories/produccion.repository');

async function listar(query) {
  return repo.listar({ estado: query.estado || '' });
}

async function detalle(id_produccion) {
  const p = await repo.findById(id_produccion);
  if (!p) throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
  return p;
}

async function iniciar(body, id_usuario) {
  const { id_lote_origen, cantidad_a_procesar, observaciones } = body;
  if (!id_lote_origen || !cantidad_a_procesar) {
    throw Object.assign(
      new Error('Campos obligatorios: id_lote_origen, cantidad_a_procesar.'), { status: 400 }
    );
  }
  if (Number(cantidad_a_procesar) <= 0) {
    throw Object.assign(new Error('cantidad_a_procesar debe ser mayor a 0.'), { status: 400 });
  }
  const id = await repo.iniciar({ id_usuario, id_lote_origen, cantidad_a_procesar, observaciones });
  return repo.findById(id);
}

async function finalizar(id_produccion, body) {
  const { merma, obtenidos } = body;
  if (merma === undefined || merma === null) {
    throw Object.assign(new Error('El campo merma es obligatorio para finalizar.'), { status: 400 });
  }
  if (!Array.isArray(obtenidos) || obtenidos.length === 0) {
    throw Object.assign(
      new Error('obtenidos debe ser un arreglo no vacío con los productos congelados generados.'),
      { status: 400 }
    );
  }
  for (const o of obtenidos) {
    if (!o.numero_lote || !o.fecha_vencimiento) {
      throw Object.assign(
        new Error('Cada ítem obtenido requiere numero_lote y fecha_vencimiento.'), { status: 400 }
      );
    }
  }
  await repo.finalizar(id_produccion, { merma, obtenidos });
  return repo.findById(id_produccion);
}

async function anular(id_produccion) {
  await repo.anular(id_produccion);
  return repo.findById(id_produccion);
}

module.exports = { listar, detalle, iniciar, finalizar, anular };
