'use strict';

const repo = require('../repositories/ventas.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

async function listar(query) {
  return repo.listar({ busqueda: query.busqueda || '', estado: parseBool(query.estado) });
}

async function detalle(id_venta) {
  const v = await repo.findById(id_venta);
  if (!v) throw Object.assign(new Error('Venta no encontrada.'), { status: 404 });
  return v;
}

async function crear(body, id_usuario) {
  const { numero_documento, tipo_venta, items, pagos } = body;

  if (!numero_documento || !tipo_venta || !Array.isArray(items) || items.length === 0) {
    throw Object.assign(
      new Error('Campos obligatorios: numero_documento, tipo_venta, items (arreglo no vacío).'),
      { status: 400 }
    );
  }
  if (!['Detal', 'Mayorista'].includes(tipo_venta)) {
    throw Object.assign(
      new Error('tipo_venta debe ser Detal o Mayorista.'), { status: 400 }
    );
  }
  for (const item of items) {
    if (!item.id_producto || !item.cantidad || Number(item.cantidad) <= 0) {
      throw Object.assign(
        new Error('Cada ítem requiere id_producto y cantidad mayor a 0.'), { status: 400 }
      );
    }
  }
  if (!Array.isArray(pagos) || pagos.length === 0) {
    throw Object.assign(
      new Error('Se requiere al menos un pago con metodo y monto_recibido.'), { status: 400 }
    );
  }
  for (const p of pagos) {
    if (!['Efectivo','Transferencia'].includes(p.metodo) || !p.monto_recibido) {
      throw Object.assign(
        new Error('Cada pago requiere metodo (Efectivo|Transferencia) y monto_recibido.'),
        { status: 400 }
      );
    }
  }

  const id = await repo.crear({ numero_documento, id_usuario, tipo_venta, items, pagos });
  return repo.findById(id);
}

async function anular(id_venta, body) {
  if (!body?.motivo_anulacion) {
    throw Object.assign(
      new Error('El campo motivo_anulacion es obligatorio para anular.'), { status: 400 }
    );
  }
  const v = await repo.findById(id_venta);
  if (!v) throw Object.assign(new Error('Venta no encontrada.'), { status: 404 });
  if (!v.estado) throw Object.assign(new Error('La venta ya está anulada.'), { status: 409 });

  await repo.anular(id_venta, body.motivo_anulacion);
  return repo.findById(id_venta);
}

module.exports = { listar, detalle, crear, anular };
