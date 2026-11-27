'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/roles.service');

const router = Router();
const A = 'Roles y permisos';

router.get('/',
  autenticar, autorizar(A, 'Consultar'),
  async (_req, res) => {
    try { res.json(await svc.listar()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.get('/permisos-disponibles',
  autenticar, autorizar(A, 'Consultar'),
  async (_req, res) => {
    try { res.json(await svc.permisosDisponibles()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.get('/:id',
  autenticar, autorizar(A, 'Ver detalle'),
  async (req, res) => {
    try { res.json(await svc.detalle(req.params.id)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

// Reemplaza la matriz de permisos de un rol
router.put('/:id/permisos',
  autenticar, autorizar(A, 'Editar'),
  async (req, res) => {
    try { res.json(await svc.asignarPermisos(req.params.id, req.body.pares)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;
