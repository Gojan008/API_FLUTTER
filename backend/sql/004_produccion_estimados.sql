-- ============================================================
-- Migración 004 — Columnas de estimados en tabla produccion
-- Idempotente: ADD COLUMN IF NOT EXISTS no falla si ya existe.
-- ============================================================
-- PARA EJECUTAR EN NEON:
--   Opción A (psql CLI):
--     psql "$DATABASE_URL" -f backend/sql/004_produccion_estimados.sql
--   Opción B (dashboard de Neon):
--     Pega el bloque SQL de abajo en el SQL Editor y ejecuta.
-- ============================================================

ALTER TABLE public.produccion
    ADD COLUMN IF NOT EXISTS merma_estimada             numeric(12,2),
    ADD COLUMN IF NOT EXISTS cantidad_estimada_congelada numeric(12,2);

-- Restricciones de dominio: no negativas cuando se informan
ALTER TABLE public.produccion
    DROP CONSTRAINT IF EXISTS ck_produccion_estimados;

ALTER TABLE public.produccion
    ADD CONSTRAINT ck_produccion_estimados CHECK (
        (merma_estimada IS NULL OR merma_estimada >= 0)
        AND (cantidad_estimada_congelada IS NULL OR cantidad_estimada_congelada >= 0)
    );

COMMIT;
