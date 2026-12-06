'use strict';

const repo = require('../repositories/produccion.repository');

async function listar(query) {
  return repo.listar({
    busqueda: query.busqueda || '',
    estado:   query.estado   || '',
  });
}

async function detalle(id_produccion) {
  const p = await repo.findById(id_produccion);
  if (!p) throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
  return p;
}

async function iniciar(body, id_usuario) {
  const {
    id_lote_origen, cantidad_a_procesar, observaciones,
    merma_estimada, cantidad_estimada_congelada, id_producto_salida,
  } = body;

  if (!id_lote_origen || !cantidad_a_procesar) {
    throw Object.assign(
      new Error('Campos obligatorios: id_lote_origen, cantidad_a_procesar.'), { status: 400 }
    );
  }
  if (Number(cantidad_a_procesar) <= 0) {
    throw Object.assign(
      new Error('cantidad_a_procesar debe ser mayor a 0.'), { status: 400 }
    );
  }
  if (merma_estimada !== undefined && Number(merma_estimada) < 0) {
    throw Object.assign(
      new Error('merma_estimada no puede ser negativa.'), { status: 400 }
    );
  }
  if (cantidad_estimada_congelada !== undefined && Number(cantidad_estimada_congelada) < 0) {
    throw Object.assign(
      new Error('cantidad_estimada_congelada no puede ser negativa.'), { status: 400 }
    );
  }

  const id = await repo.iniciar({
    id_usuario,
    id_lote_origen,
    cantidad_a_procesar,
    observaciones,
    merma_estimada,
    cantidad_estimada_congelada,
    id_producto_salida,
  });
  return repo.findById(id);
}

async function editar(id_produccion, body) {
  const { observaciones, merma_estimada, cantidad_estimada_congelada } = body;
  if (merma_estimada !== undefined && Number(merma_estimada) < 0) {
    throw Object.assign(
      new Error('merma_estimada no puede ser negativa.'), { status: 400 }
    );
  }
  if (cantidad_estimada_congelada !== undefined && Number(cantidad_estimada_congelada) < 0) {
    throw Object.assign(
      new Error('cantidad_estimada_congelada no puede ser negativa.'), { status: 400 }
    );
  }
  return repo.editar(id_produccion, { observaciones, merma_estimada, cantidad_estimada_congelada });
}

async function registrarDetalles(id_produccion, body) {
  const { detalles } = body;
  if (!Array.isArray(detalles) || detalles.length === 0) {
    throw Object.assign(
      new Error('detalles debe ser un arreglo no vacío.'),
      { status: 400 }
    );
  }
  for (const detalle of detalles) {
    if (
      !detalle.id_producto ||
      detalle.cantidad_obtenida === undefined ||
      !detalle.numero_lote ||
      !detalle.fecha_vencimiento ||
      !detalle.id_ubicacion
    ) {
      throw Object.assign(
        new Error('Cada detalle requiere producto, cantidad, lote, vencimiento y ubicación.'),
        { status: 400 }
      );
    }
  }
  await repo.registrarDetalles(id_produccion, detalles);
  return repo.findById(id_produccion);
}

async function finalizar(id_produccion, body) {
  const { merma, obtenidos = [] } = body;

  if (merma === undefined || merma === null) {
    throw Object.assign(
      new Error('El campo merma es obligatorio para finalizar.'), { status: 400 }
    );
  }
  if (!Array.isArray(obtenidos)) {
    throw Object.assign(
      new Error('obtenidos debe ser un arreglo de productos congelados generados.'),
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

module.exports = {
  listar,
  detalle,
  iniciar,
  editar,
  registrarDetalles,
  finalizar,
  anular,
};
