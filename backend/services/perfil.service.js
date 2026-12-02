'use strict';

const repo = require('../repositories/perfil.repository');

const MAX_FOTO_LENGTH = 2500000;

async function obtener(id_usuario) {
  const perfil = await repo.findById(id_usuario);
  if (!perfil) {
    const err = new Error('Usuario no encontrado.');
    err.status = 404;
    throw err;
  }
  return perfil;
}

async function actualizar(id_usuario, body) {
  const actual = await repo.findById(id_usuario);
  if (!actual) {
    const err = new Error('Usuario no encontrado.');
    err.status = 404;
    throw err;
  }

  const datos = {};
  if (body.nombre !== undefined) {
    const n = String(body.nombre).trim();
    if (!n) {
      const err = new Error('El nombre no puede estar vacío.');
      err.status = 400;
      throw err;
    }
    datos.nombre = n;
  }
  if (body.apellido !== undefined) {
    const a = String(body.apellido).trim();
    if (!a) {
      const err = new Error('El apellido no puede estar vacío.');
      err.status = 400;
      throw err;
    }
    datos.apellido = a;
  }
  if (body.telefono !== undefined) {
    const t = String(body.telefono ?? '').trim();
    if (t.length > 15) {
      const err = new Error('El teléfono no puede superar 15 caracteres.');
      err.status = 400;
      throw err;
    }
    datos.telefono = t || null;
  }
  if (body.foto_url !== undefined) {
    const f = body.foto_url ? String(body.foto_url).trim() : null;
    if (f && f.length > MAX_FOTO_LENGTH) {
      const err = new Error('La imagen de perfil supera el tamaño permitido.');
      err.status = 400;
      throw err;
    }
    datos.foto_url = f;
  }

  await repo.actualizar(id_usuario, datos);
  return repo.findById(id_usuario);
}

module.exports = { obtener, actualizar };
