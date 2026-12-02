'use strict';

const { Router } = require('express');
const { autenticar } = require('../middlewares/auth');
const svc = require('../services/perfil.service');

const router = Router();

router.get('/', autenticar, async (req, res) => {
  try {
    res.json(await svc.obtener(req.usuario.id_usuario));
  } catch (e) {
    res.status(e.status || 500).json({ error: e.message });
  }
});

router.put('/', autenticar, async (req, res) => {
  try {
    res.json(await svc.actualizar(req.usuario.id_usuario, req.body || {}));
  } catch (e) {
    res.status(e.status || 500).json({ error: e.message });
  }
});

module.exports = router;
