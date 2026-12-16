
DROP TABLE IF EXISTS public.tblnorthwind_error;

CREATE TABLE public.tblnorthwind_error AS
SELECT
    *,
    NULL::TEXT AS error_reason
FROM public.land_tblnorthwind
WHERE 1 = 0;
