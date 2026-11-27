'use strict';

const jwt = require('jsonwebtoken');

/**
 * Valida el JWT del header Authorization: Bearer <token>.
 * Adjunta el payload decodificado a req.usuario.
 */
function autenticar(req, res, next) {
  const header = req.headers['authorization'] || '';
  const token  = header.startsWith('Bearer ') ? header.slice(7) : null;

  if (!token) {
    return res.status(401).json({ error: 'Token requerido.' });
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET);
    req.usuario   = payload; // { id_usuario, nombre, apellido, rol, permisos }
    next();
  } catch (e) {
    return res.status(401).json({ error: 'Token inválido o expirado.' });
  }
}

/**
 * Verifica que el usuario tenga el par (permiso, privilegio)
 * en su lista de permisos proveniente del JWT.
 * Uso: autorizar('Ventas', 'Registrar')
 */
function autorizar(permiso, privilegio) {
  return (req, res, next) => {
    const permisos = req.usuario?.permisos || [];
    const tiene = permisos.some(
      (p) => p.permiso === permiso && p.privilegio === privilegio
    );
    if (!tiene) {
      return res.status(403).json({
        error: `Sin permiso para ${privilegio} en ${permiso}.`,
      });
    }
    next();
  };
}

module.exports = { autenticar, autorizar };
