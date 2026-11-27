'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/dashboard.service');

const router = Router();
const A = 'Dashboard';

// GET /api/dashboard/resumen
router.get('/resumen',
  autenticar, autorizar(A, 'Consultar'),
  async (_req, res) => {
    try { res.json(await svc.resumen()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

// GET /api/dashboard/ventas?desde=YYYY-MM-DD&hasta=YYYY-MM-DD
router.get('/ventas',
  autenticar, autorizar(A, 'Consultar'),
  async (req, res) => {
    try { res.json(await svc.ventasPorRango(req.query)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;
