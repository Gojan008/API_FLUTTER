'use strict';

const { Router }             = require('express');
const { autenticar, autorizar } = require('../middlewares/auth');
const svc                    = require('../services/clientes.service');

const router = Router();
const A = 'Clientes';

router.get('/',          autenticar, autorizar(A,'Consultar'),    async (req,res) => { try { res.json(await svc.listar(req.query)); } catch(e){ res.status(e.status||500).json({error:e.message}); } });
router.get('/:doc',      autenticar, autorizar(A,'Ver detalle'),  async (req,res) => { try { res.json(await svc.detalle(req.params.doc)); } catch(e){ res.status(e.status||500).json({error:e.message}); } });
router.post('/',         autenticar, autorizar(A,'Registrar'),    async (req,res) => { try { res.status(201).json(await svc.crear(req.body)); } catch(e){ res.status(e.status||500).json({error:e.message}); } });
router.put('/:doc',      autenticar, autorizar(A,'Editar'),       async (req,res) => { try { res.json(await svc.editar(req.params.doc,req.body)); } catch(e){ res.status(e.status||500).json({error:e.message}); } });
router.patch('/:doc/estado', autenticar, autorizar(A,'Cambiar estado'), async (req,res) => { try { res.json(await svc.cambiarEstado(req.params.doc,req.body.estado)); } catch(e){ res.status(e.status||500).json({error:e.message}); } });
router.delete('/:doc', autenticar, autorizar(A,'Editar'), async (req,res) => { try { await svc.eliminar(req.params.doc); res.status(204).send(); } catch(e){ res.status(e.status||500).json({error:e.message}); } });

module.exports = router;
