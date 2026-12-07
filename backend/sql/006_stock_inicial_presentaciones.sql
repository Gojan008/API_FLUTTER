-- 006 — Carga inicial idempotente para los seis productos sin stock informados.
-- Ejecutar completo en Neon después de 004 y 005.
-- Registra una compra de prueba/operación y los lotes ligados a sus detalles.
-- Si ya hay stock vendible o el lote de esta carga ya existe, no repone stock.

BEGIN;

SELECT pg_advisory_xact_lock(16992, 20261206);

-- Canastilla/Granel caben en varchar(10); se conservan los empaques existentes.
ALTER TABLE public.lotes
    DROP CONSTRAINT IF EXISTS ck_lotes_empaque;
ALTER TABLE public.lotes
    ADD CONSTRAINT ck_lotes_empaque
    CHECK (tipo_empaque IN ('Bulto', 'Caja', 'Bolsa', 'Canastilla', 'Granel'));

CREATE TEMP TABLE fdo_seed_stock_config (
    id_producto integer PRIMARY KEY,
    nombre_categoria varchar(20) NOT NULL,
    tipo_producto varchar(10) NOT NULL,
    presentacion varchar(40) NOT NULL,
    unidad_medida varchar(15) NOT NULL,
    fecha_vencimiento date NOT NULL,
    tipo_empaque varchar(10) NOT NULL,
    numero_lote varchar(20) NOT NULL,
    es_transformable boolean NOT NULL
) ON COMMIT DROP;

INSERT INTO fdo_seed_stock_config VALUES
    (3,  'Calibre 2', 'Congelada', 'Bolsa 1 kg', 'bolsa', DATE '2027-03-15', 'Bolsa',     'FDO26-P03', false),
    (26, 'Calibre 2', 'Fresca',    '10',         'kg',    DATE '2026-12-20', 'Canastilla','FDO26-P26', true),
    (5,  'Calibre 3', 'Congelada', 'Bolsa 1 kg', 'bolsa', DATE '2027-03-15', 'Bolsa',     'FDO26-P05', false),
    (6,  'Calibre 3', 'Fresca',    'Granel',     'kg',    DATE '2026-12-20', 'Canastilla','FDO26-P06', true),
    (7,  'Jumbo',     'Congelada', 'Bolsa 1 kg', 'bolsa', DATE '2027-03-15', 'Bolsa',     'FDO26-P07', false),
    (8,  'Jumbo',     'Fresca',    'Granel',     'kg',    DATE '2026-12-20', 'Canastilla','FDO26-P08', true);

DO $validate$
DECLARE
    v_validos integer;
BEGIN
    SELECT count(*) INTO v_validos
    FROM pg_temp.fdo_seed_stock_config cfg
    JOIN public.productos p
      ON p.id_producto = cfg.id_producto
     AND p.estado = true
     AND p.tipo_producto = cfg.tipo_producto
     AND p.presentacion = cfg.presentacion
     AND p.unidad_medida = cfg.unidad_medida
    JOIN public.categorias c
      ON c.id_categoria = p.id_categoria
     AND c.nombre_categoria = cfg.nombre_categoria;

    IF v_validos <> 6 THEN
        RAISE EXCEPTION
            'Carga cancelada: los 6 productos no coinciden con el catálogo activo de Neon.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pg_temp.fdo_seed_stock_config
        WHERE fecha_vencimiento < CURRENT_DATE
    ) THEN
        RAISE EXCEPTION
            'Carga cancelada: una fecha de vencimiento ya es anterior a CURRENT_DATE.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pg_temp.fdo_seed_stock_config cfg
        JOIN public.lotes lote ON lote.numero_lote = cfg.numero_lote
        LEFT JOIN public.detalle_compra dc
          ON dc.id_detalle_compra = lote.id_detalle_compra
        LEFT JOIN public.compras compra ON compra.id_compra = dc.id_compra
        WHERE lote.id_detalle_produccion IS NOT NULL
           OR dc.id_producto IS DISTINCT FROM cfg.id_producto
           OR compra.observaciones IS DISTINCT FROM 'FDO-SEED-STOCK-2026-12-v1'
    ) THEN
        RAISE EXCEPTION
            'Carga cancelada: un número de lote reservado ya pertenece a otro origen.';
    END IF;
END;
$validate$;

CREATE TEMP TABLE fdo_seed_stock_plan ON COMMIT DROP AS
SELECT cfg.*
FROM pg_temp.fdo_seed_stock_config cfg
JOIN public.v_stock_producto stock USING (id_producto)
WHERE COALESCE(stock.stock_vendible, 0) <= 0
  AND NOT EXISTS (
      SELECT 1
      FROM public.lotes lote
      WHERE lote.numero_lote = cfg.numero_lote
  );

DO $seed$
DECLARE
    v_marker constant text := 'FDO-SEED-STOCK-2026-12-v1';
    v_usuario integer;
    v_proveedor integer;
    v_ubicacion integer;
    v_compra integer;
    v_compra_estado boolean;
    v_detalle integer;
    v_lote integer;
    v_cantidad numeric(12,2);
    v_unidad varchar(15);
    v_precio numeric(12,2);
    v_plan_count integer;
    cfg record;
BEGIN
    SELECT count(*) INTO v_plan_count FROM pg_temp.fdo_seed_stock_plan;
    IF v_plan_count = 0 THEN
        RAISE NOTICE 'Sin cambios: los productos ya tienen stock vendible o sus lotes de carga ya existen.';
        RETURN;
    END IF;

    SELECT id_compra, estado
      INTO v_compra, v_compra_estado
    FROM public.compras
    WHERE observaciones = v_marker
    ORDER BY id_compra
    LIMIT 1
    FOR UPDATE;

    IF v_compra IS NOT NULL AND v_compra_estado IS NOT TRUE THEN
        RAISE EXCEPTION 'La compra marcada para esta carga existe pero está anulada.';
    END IF;

    SELECT id_usuario
      INTO v_usuario
    FROM public.usuarios
    WHERE estado = true
    ORDER BY (correo = 'admin@fresasdeloriente.com') DESC, id_usuario
    LIMIT 1;

    SELECT id_proveedor
      INTO v_proveedor
    FROM public.proveedores
    WHERE estado = true
    ORDER BY id_proveedor
    LIMIT 1;

    SELECT id_ubicacion
      INTO v_ubicacion
    FROM public.ubicaciones
    WHERE estado = true
    ORDER BY id_ubicacion
    LIMIT 1;

    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'No hay un usuario activo para registrar la compra.';
    END IF;
    IF v_proveedor IS NULL THEN
        RAISE EXCEPTION 'No hay un proveedor activo para registrar la compra.';
    END IF;
    IF v_ubicacion IS NULL THEN
        RAISE EXCEPTION 'No hay una ubicación activa para asignar los lotes.';
    END IF;

    IF v_compra IS NULL THEN
        INSERT INTO public.compras (
            id_proveedor, id_usuario, iva, descuento, total_compra, observaciones
        )
        VALUES (
            v_proveedor,
            v_usuario,
            0,
            0,
            v_plan_count * 50 * 8000,
            v_marker
        )
        RETURNING id_compra INTO v_compra;
    END IF;

    FOR cfg IN
        SELECT * FROM pg_temp.fdo_seed_stock_plan ORDER BY id_producto
    LOOP
        SELECT id_detalle_compra, cantidad, unidad_medida, precio_unitario
          INTO v_detalle, v_cantidad, v_unidad, v_precio
        FROM public.detalle_compra
        WHERE id_compra = v_compra
          AND id_producto = cfg.id_producto
        ORDER BY id_detalle_compra
        LIMIT 1
        FOR UPDATE;

        IF v_detalle IS NULL THEN
            INSERT INTO public.detalle_compra (
                id_compra, id_producto, cantidad, unidad_medida, precio_unitario
            )
            VALUES (
                v_compra, cfg.id_producto, 50, cfg.unidad_medida, 8000
            )
            RETURNING id_detalle_compra INTO v_detalle;
        ELSIF v_cantidad <> 50
           OR v_unidad <> cfg.unidad_medida
           OR v_precio <> 8000 THEN
            RAISE EXCEPTION
                'La línea de compra existente para producto % no coincide con los datos configurados.',
                cfg.id_producto;
        END IF;

        SELECT id_lote
          INTO v_lote
        FROM public.lotes
        WHERE id_detalle_compra = v_detalle
           OR numero_lote = cfg.numero_lote
        ORDER BY id_lote
        LIMIT 1
        FOR UPDATE;

        IF v_lote IS NULL THEN
            INSERT INTO public.lotes (
                numero_lote,
                id_detalle_compra,
                fecha_vencimiento,
                tipo_empaque,
                cantidad_disponible,
                id_ubicacion,
                es_transformable,
                estado
            )
            VALUES (
                cfg.numero_lote,
                v_detalle,
                cfg.fecha_vencimiento,
                cfg.tipo_empaque,
                50,
                v_ubicacion,
                cfg.es_transformable,
                true
            );
            RAISE NOTICE 'Lote % creado para producto %.', cfg.numero_lote, cfg.id_producto;
        ELSE
            RAISE NOTICE 'Se conserva el lote existente para producto %.', cfg.id_producto;
        END IF;
    END LOOP;

    UPDATE public.compras compra
       SET total_compra = detalle.subtotal + compra.iva - compra.descuento
      FROM (
          SELECT COALESCE(SUM(cantidad * precio_unitario), 0)::numeric(12,2) AS subtotal
          FROM public.detalle_compra
          WHERE id_compra = v_compra
      ) detalle
     WHERE compra.id_compra = v_compra;
END;
$seed$;

COMMIT;
