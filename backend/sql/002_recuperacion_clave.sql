-- Migración incremental 002: tabla para códigos de recuperación de contraseña
-- Ejecutar manualmente en Neon PostgreSQL.
-- NO modifica schema_fresas_postgres.sql.

CREATE TABLE IF NOT EXISTS public.tokens_recuperacion (
    id          serial PRIMARY KEY,
    id_usuario  integer NOT NULL,
    codigo_hash varchar(64) NOT NULL,
    expira_en   timestamptz NOT NULL,
    usado       boolean NOT NULL DEFAULT false,
    creado_en   timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT fk_tokens_rec_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES public.usuarios (id_usuario)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_tokens_recuperacion_usuario
    ON public.tokens_recuperacion (id_usuario);
