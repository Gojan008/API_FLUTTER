-- Migración incremental 003: Soporte de foto de perfil en usuarios
-- Idempotente: no borra datos ni altera restricciones existentes.

ALTER TABLE public.usuarios
    ADD COLUMN IF NOT EXISTS foto_url text;
