'use strict';

const { Router }     = require('express');
const { autenticar } = require('../middlewares/auth');
const authService    = require('../services/auth.service');

const router = Router();

// POST /api/auth/login — correo + contrasenia → token + datos + permisos
router.post('/login', async (req, res) => {
  try {
    const { correo, contrasenia } = req.body || {};
    const resultado = await authService.login(correo, contrasenia);
    res.json(resultado);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en login:', err);
    res.status(status).json({
      error: err.message || 'No se pudo completar el inicio de sesión.',
    });
  }
});

// GET /api/auth/me — devuelve los datos actualizados del usuario autenticado
router.get('/me', autenticar, async (req, res) => {
  try {
    const usuario = await authService.me(req.usuario.id_usuario);
    res.json(usuario);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en /me:', err);
    res.status(status).json({ error: err.message });
  }
});

// POST /api/auth/recuperar-clave — pre-login, sin RBAC, rate limit en memoria
router.post('/recuperar-clave', async (req, res) => {
  try {
    const resultado = await authService.recuperarClave(req.body?.correo);
    res.json(resultado);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en /recuperar-clave:', err);
    res.status(status).json({ error: err.message, mensaje: err.message });
  }
});

// POST /api/auth/validar-token — pre-login, sin RBAC, contador de fallos en memoria
router.post('/validar-token', async (req, res) => {
  try {
    const resultado = await authService.validarToken(
      req.body?.correo,
      req.body?.codigo
    );
    res.json(resultado);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en /validar-token:', err);
    res.status(status).json({ error: err.message, mensaje: err.message });
  }
});

// POST /api/auth/cambiar-clave — pre-login, sin RBAC, transacción atómica
router.post('/cambiar-clave', async (req, res) => {
  try {
    const resultado = await authService.cambiarClave(req.body || {});
    res.json(resultado);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en /cambiar-clave:', err);
    res.status(status).json({ error: err.message, mensaje: err.message });
  }
});

module.exports = router;
