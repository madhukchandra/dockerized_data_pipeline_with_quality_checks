
DO $$
DECLARE
    raw_count BIGINT;
    landing_count BIGINT;
BEGIN
    SELECT COUNT(*)
    INTO raw_count
    FROM public.tblnorthwind;

    SELECT COUNT(*)
    INTO landing_count
    FROM public.land_tblnorthwind;

    IF raw_count <> landing_count THEN
        RAISE EXCEPTION
            'Record count validation failed: raw_count = %, landing_count = %',
            raw_count,
            landing_count;
    END IF;

    RAISE NOTICE
        'Record count validation passed: raw_count = %, landing_count = %',
        raw_count,
        landing_count;
END $$;
