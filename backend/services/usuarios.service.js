'use strict';

const bcrypt = require('bcryptjs');
const repo   = require('../repositories/usuarios.repository');

async function listar(query) {
  // estado puede venir como string 'true'/'false' desde query string
  let estado = query.estado;
  if (estado === 'true')  estado = true;
  if (estado === 'false') estado = false;
  return repo.listar({ busqueda: query.busqueda || '', estado });
}

async function detalle(id_usuario) {
  const u = await repo.findById(id_usuario);
  if (!u) { const e = new Error('Usuario no encontrado.'); e.status = 404; throw e; }
  return u;
}

async function crear(datos) {
  const { id_rol, nombre, apellido, correo, telefono, contrasenia } = datos;
  if (!id_rol || !nombre || !apellido || !correo || !contrasenia) {
    const e = new Error('Campos obligatorios: id_rol, nombre, apellido, correo, contrasenia.');
    e.status = 400; throw e;
  }
  // Unicidad de correo
  const existe = await repo.findByCorreo(correo);
  if (existe) {
    const e = new Error('Ya existe un usuario con ese correo.'); e.status = 409; throw e;
  }
  const hash = await bcrypt.hash(contrasenia, 10);
  const id = await repo.crear({ id_rol, nombre, apellido, correo, telefono, contrasenia: hash });
  return repo.findById(id);
}

async function editar(id_usuario, datos) {
  const u = await repo.findById(id_usuario);
  if (!u) { const e = new Error('Usuario no encontrado.'); e.status = 404; throw e; }

  // Si viene nuevo correo, verificar unicidad
  if (datos.correo) {
    const existe = await repo.findByCorreo(datos.correo);
    if (existe && existe.id_usuario !== Number(id_usuario)) {
      const e = new Error('Ya existe un usuario con ese correo.'); e.status = 409; throw e;
    }
  }

  // Si viene nueva contraseña, hashearla
  if (datos.contrasenia) {
    datos.contrasenia = await bcrypt.hash(datos.contrasenia, 10);
  }

  await repo.editar(id_usuario, datos);
  return repo.findById(id_usuario);
}

async function cambiarEstado(id_usuario, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('El campo estado debe ser boolean.'); e.status = 400; throw e;
  }
  const u = await repo.findById(id_usuario);
  if (!u) { const e = new Error('Usuario no encontrado.'); e.status = 404; throw e; }
  await repo.cambiarEstado(id_usuario, estado);
  return repo.findById(id_usuario);
}

async function eliminar(id_usuario) {
  if (Number(id_usuario) === 1) {
    const e = new Error('No se puede eliminar al usuario administrador principal.');
    e.status = 409;
    throw e;
  }
  const u = await repo.findById(id_usuario);
  if (!u) { const e = new Error('Usuario no encontrado.'); e.status = 404; throw e; }
  await repo.eliminar(id_usuario);
}

module.exports = { listar, detalle, crear, editar, cambiarEstado, eliminar };
