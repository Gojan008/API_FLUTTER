'use strict';

const { Router }     = require('express');
const { autenticar } = require('../middlewares/auth');
const authService    = require('../services/auth.service');

const router = Router();

// POST /api/auth/login — correo + contrasenia → token + datos + permisos
router.post('/login', async (req, res) => {
  try {
    const { correo, contrasenia } = req.body;
    const resultado = await authService.login(correo, contrasenia);
    res.json(resultado);
  } catch (err) {
    const status = err.status || 500;
    if (status === 500) console.error('Error en login:', err);
    res.status(status).json({ error: err.message });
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

module.exports = router;
