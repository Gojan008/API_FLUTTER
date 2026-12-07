'use strict';

const repo = require('../repositories/compras.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

async function listar(query) {
  return repo.listar({ busqueda: query.busqueda || '', estado: parseBool(query.estado) });
}

async function detalle(id_compra) {
  const c = await repo.findById(id_compra);
  if (!c) { throw Object.assign(new Error('Compra no encontrada.'), { status: 404 }); }
  return c;
}

async function crear(body, id_usuario) {
  const { id_proveedor, iva, descuento, observaciones, detalle } = body;
  if (!id_proveedor || !Array.isArray(detalle) || detalle.length === 0) {
    throw Object.assign(
      new Error('Campos obligatorios: id_proveedor, detalle (arreglo no vacío).'),
      { status: 400 }
    );
  }
  for (const d of detalle) {
    if (!d.id_producto || !d.cantidad || !d.precio_unitario) {
      throw Object.assign(
        new Error('Cada ítem del detalle requiere: id_producto, cantidad, precio_unitario.'),
        { status: 400 }
      );
    }
  }
  const id = await repo.crear({ id_proveedor, id_usuario, iva, descuento, observaciones, detalle });
  return repo.findById(id);
}

async function crearLote(id_compra, id_detalle_compra, body) {
  const { numero_lote, fecha_vencimiento, tipo_empaque, id_ubicacion, es_transformable } = body;
  if (!numero_lote || !fecha_vencimiento || !tipo_empaque || !id_ubicacion) {
    throw Object.assign(
      new Error('Campos obligatorios: numero_lote, fecha_vencimiento, tipo_empaque, id_ubicacion.'),
      { status: 400 }
    );
  }
  if (!['Bulto','Caja','Bolsa','Canastilla','Granel'].includes(tipo_empaque)) {
    throw Object.assign(
      new Error('tipo_empaque debe ser Bulto, Caja, Bolsa, Canastilla o Granel.'), { status: 400 }
    );
  }
  // Verificar que el detalle pertenece a la compra
  const compra = await repo.findById(id_compra);
  if (!compra) throw Object.assign(new Error('Compra no encontrada.'), { status: 404 });
  const detallePert = compra.detalle.find(d => d.id_detalle_compra === Number(id_detalle_compra));
  if (!detallePert) {
    throw Object.assign(
      new Error('El detalle indicado no pertenece a esta compra.'), { status: 400 }
    );
  }

  const id_lote = await repo.crearLote(id_detalle_compra, {
    numero_lote, fecha_vencimiento, tipo_empaque, id_ubicacion, es_transformable
  });
  return repo.findById(id_compra);
}

async function anular(id_compra, body) {
  const compra = await repo.findById(id_compra);
  if (!compra) throw Object.assign(new Error('Compra no encontrada.'), { status: 404 });
  if (!compra.estado) throw Object.assign(new Error('La compra ya está anulada.'), { status: 409 });
  if (!body?.motivo) {
    throw Object.assign(new Error('El campo motivo es obligatorio para anular.'), { status: 400 });
  }
  await repo.anular(id_compra, { motivo: body.motivo });
  return repo.findById(id_compra);
}

module.exports = { listar, detalle, crear, crearLote, anular };
