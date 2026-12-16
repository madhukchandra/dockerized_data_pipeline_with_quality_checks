
TRUNCATE TABLE public.tblnorthwind_error;

INSERT INTO public.tblnorthwind_error
SELECT
    l.*,
    CONCAT_WS(
        '; ',

        CASE
            WHEN NULLIF(BTRIM(l.orderid), '') IS NULL
            THEN 'orderid is NULL or empty'
        END,

        CASE
            WHEN NULLIF(BTRIM(l.customerid), '') IS NULL
            THEN 'customerid is NULL or empty'
        END,

        CASE
            WHEN l.orderdate < DATE '1990-01-01'
            THEN 'orderdate is earlier than 1990-01-01'
        END,

        CASE
            WHEN q.quantity_error = 'missing'
            THEN 'quantity is NULL or empty'
            WHEN q.quantity_error = 'malformed'
            THEN 'quantity is not numeric'
            WHEN q.quantity_error = 'negative'
            THEN 'quantity is negative'
        END,

        CASE
            WHEN BTRIM(l.supplierscontacttitle) ~ '^[0-9]+$'
                 AND BTRIM(l.supplierscontacttitle) <> ''
            THEN 'supplierscontacttitle contains only digits'
        END

    ) AS error_reason

FROM public.land_tblnorthwind l

CROSS JOIN LATERAL (
    SELECT
        CASE
            WHEN NULLIF(BTRIM(l.quantity), '') IS NULL
                THEN 'missing'

            WHEN BTRIM(l.quantity) !~ '^[+-]?[0-9]+(\.[0-9]+)?$'
                THEN 'malformed'

            WHEN NOT pg_input_is_valid(BTRIM(l.quantity), 'numeric')
                THEN 'malformed'

            WHEN BTRIM(l.quantity)::NUMERIC < 0
                THEN 'negative'

            ELSE NULL
        END AS quantity_error
) q

WHERE
    NULLIF(BTRIM(l.orderid), '') IS NULL
    OR NULLIF(BTRIM(l.customerid), '') IS NULL
    OR l.orderdate < DATE '1990-01-01'
    OR q.quantity_error IS NOT NULL
    OR (
        BTRIM(l.supplierscontacttitle) ~ '^[0-9]+$'
        AND BTRIM(l.supplierscontacttitle) <> ''
    );
