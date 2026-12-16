DROP TABLE IF EXISTS public.fct_tblnorthwind;

CREATE TABLE public.fct_tblnorthwind AS
SELECT
    l.*,
    CURRENT_DATE AS load_date
FROM public.land_tblnorthwind l
WHERE NOT EXISTS (
    SELECT 1
    FROM public.tblnorthwind_error e
    WHERE e.orderid = l.orderid
      AND e.productid = l.productid
);

ALTER TABLE public.fct_tblnorthwind
ADD CONSTRAINT pk_fct_tblnorthwind
PRIMARY KEY (orderid, productid);