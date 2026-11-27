'use strict';

const repo = require('../repositories/roles.repository');

async function listar() {
  return repo.listar();
}

async function detalle(id_rol) {
  const r = await repo.findById(id_rol);
  if (!r) { const e = new Error('Rol no encontrado.'); e.status = 404; throw e; }
  return r;
}

// Devuelve todos los pares permiso-privilegio disponibles para asignar
async function permisosDisponibles() {
  return repo.listarPermisoPrivilegios();
}

// Reemplaza la matriz de permisos del rol
async function asignarPermisos(id_rol, pares) {
  if (!Array.isArray(pares)) {
    const e = new Error('El campo "pares" debe ser un arreglo [{id_permiso, id_privilegio}].');
    e.status = 400; throw e;
  }
  const r = await repo.findById(id_rol);
  if (!r) { const e = new Error('Rol no encontrado.'); e.status = 404; throw e; }
  await repo.asignarPermisos(id_rol, pares);
  return repo.findById(id_rol);
}

module.exports = { listar, detalle, permisosDisponibles, asignarPermisos };
