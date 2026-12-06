-- Guarda la presentación congelada prevista para cada orden de producción.
ALTER TABLE public.produccion
    ADD COLUMN IF NOT EXISTS id_producto_salida integer;

-- Una orden puede acumular varios detalles/lotes de una misma presentación.
ALTER TABLE public.detalle_produccion
    DROP CONSTRAINT IF EXISTS uq_detalle_produccion;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_produccion_producto_salida'
          AND conrelid = 'public.produccion'::regclass
    ) THEN
        ALTER TABLE public.produccion
            ADD CONSTRAINT fk_produccion_producto_salida
            FOREIGN KEY (id_producto_salida)
            REFERENCES public.productos (id_producto);
    END IF;
END $$;
