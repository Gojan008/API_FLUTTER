'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/catalogos.service');

const router = Router();

/* ── DEPARTAMENTOS (solo lectura) ── */
router.get('/departamentos',
  autenticar,
  async (_req, res) => {
    try { res.json(await svc.listarDepartamentos()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

/* ── MUNICIPIOS (solo lectura; ?id_departamento=X) ── */
router.get('/municipios',
  autenticar,
  async (req, res) => {
    try { res.json(await svc.listarMunicipios(req.query.id_departamento)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

/* ── UBICACIONES ── */
router.get('/ubicaciones',
  autenticar,
  async (req, res) => {
    try { res.json(await svc.listarUbicaciones(req.query)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.post('/ubicaciones',
  autenticar, autorizar('Categorías', 'Registrar'),   // reutiliza permiso de catálogos
  async (req, res) => {
    try { res.status(201).json(await svc.crearUbicacion(req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.put('/ubicaciones/:id',
  autenticar, autorizar('Categorías', 'Editar'),
  async (req, res) => {
    try { res.json(await svc.editarUbicacion(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/ubicaciones/:id/estado',
  autenticar, autorizar('Categorías', 'Cambiar estado'),
  async (req, res) => {
    try { res.json(await svc.cambiarEstadoUbicacion(req.params.id, req.body.estado)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

/* ── CATEGORÍAS ── */
router.get('/categorias',
  autenticar, autorizar('Categorías', 'Consultar'),
  async (req, res) => {
    try { res.json(await svc.listarCategorias(req.query)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.post('/categorias',
  autenticar, autorizar('Categorías', 'Registrar'),
  async (req, res) => {
    try { res.status(201).json(await svc.crearCategoria(req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.put('/categorias/:id',
  autenticar, autorizar('Categorías', 'Editar'),
  async (req, res) => {
    try { res.json(await svc.editarCategoria(req.params.id, req.body)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

router.patch('/categorias/:id/estado',
  autenticar, autorizar('Categorías', 'Cambiar estado'),
  async (req, res) => {
    try { res.json(await svc.cambiarEstadoCategoria(req.params.id, req.body.estado)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

module.exports = router;


/* ── LOTES FRESCOS TRANSFORMABLES (para formulario de producción) ── */
router.get('/lotes-frescos',
  autenticar,
  async (_req, res) => {
    try { res.json(await svc.listarLotesFrescosTransformables()); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);

/* ── LOTES POR PRODUCTO (para ventas) ── */
router.get('/productos/:id/lotes',
  autenticar,
  async (req, res) => {
    try { res.json(await svc.listarLotesPorProducto(req.params.id)); }
    catch (e) { res.status(e.status || 500).json({ error: e.message }); }
  }
);