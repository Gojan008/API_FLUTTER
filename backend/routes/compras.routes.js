'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/compras.service');

const router = Router();
const A = 'Compras';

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
    try { res.status(201).json(await svc.crear(req.body, req.usuario.id_usuario)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

// Crear lote para un detalle específico de la compra
// POST /api/compras/:id/lote/:id_detalle
router.post('/:id/lote/:id_detalle',
  autenticar, autorizar(A, 'Asociar lote'),
  async (req, res) => {
    try {
      res.status(201).json(
        await svc.crearLote(req.params.id, req.params.id_detalle, req.body)
      );
    }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/:id/anular',
  autenticar, autorizar(A, 'Anular'),
  async (req, res) => {
    try { res.json(await svc.anular(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;
