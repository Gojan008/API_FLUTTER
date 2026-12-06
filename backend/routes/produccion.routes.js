'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/produccion.service');

const router = Router();
const A = 'Producción';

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
    try { res.status(201).json(await svc.iniciar(req.body, req.usuario.id_usuario)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

// Editar datos mientras está "En proceso" (observaciones, merma_estimada, cantidad_estimada_congelada)
router.patch('/:id',
  autenticar, autorizar(A, 'Editar'),
  async (req, res) => {
    try { res.json(await svc.editar(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.post('/:id/detalles',
  autenticar, autorizar(A, 'Registrar'),
  async (req, res) => {
    try { res.status(201).json(await svc.registrarDetalles(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/:id/finalizar',
  autenticar, autorizar(A, 'Finalizar'),
  async (req, res) => {
    try { res.json(await svc.finalizar(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/:id/anular',
  autenticar, autorizar(A, 'Anular'),
  async (req, res) => {
    try { res.json(await svc.anular(req.params.id)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;
