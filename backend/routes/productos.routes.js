'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/productos.service');

const router = Router();
const A = 'Productos';

router.get('/stock',
  autenticar, autorizar(A, 'Consultar'),
  async (_req, res) => {
    try { res.json(await svc.stock()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.get('/',
  autenticar, autorizar(A, 'Consultar'),
  async (req, res) => {
    try { res.json(await svc.listar(req.query)); }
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

router.post('/',
  autenticar, autorizar(A, 'Registrar'),
  async (req, res) => {
    try { res.status(201).json(await svc.crear(req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.put('/:id',
  autenticar, autorizar(A, 'Editar'),
  async (req, res) => {
    try { res.json(await svc.editar(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/:id/estado',
  autenticar, autorizar(A, 'Cambiar estado'),
  async (req, res) => {
    try { res.json(await svc.cambiarEstado(req.params.id, req.body.estado)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.delete('/:id',
  autenticar, autorizar(A, 'Editar'),
  async (req, res) => {
    try { await svc.eliminar(req.params.id); res.status(204).send(); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;
