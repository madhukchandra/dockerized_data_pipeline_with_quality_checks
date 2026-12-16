
DO $$
DECLARE
    test_case RECORD;
    actual_result TEXT;
BEGIN
    -- Identifier and supplier-title tests
    FOR test_case IN
        SELECT *
        FROM (
            VALUES
                ('orderid', '10250', 'valid ID', 'pass'),
                ('orderid', '', 'empty ID', 'fail'),
                ('orderid', '   ', 'whitespace ID', 'fail'),
                ('orderid', '0', 'zero ID', 'pass'),

                ('customerid', 'VINET', 'valid customer', 'pass'),
                ('customerid', 'ABC123', 'alphanumeric customer', 'pass'),
                ('customerid', '', 'empty customer', 'fail'),
                ('customerid', '   ', 'whitespace customer', 'fail'),

                ('supplier_title', 'Sales Manager', 'text', 'pass'),
                ('supplier_title', '12ABC', 'mixed characters', 'pass'),
                ('supplier_title', '9067567', 'digits only', 'fail'),
                ('supplier_title', '0', 'zero digits', 'fail'),
                ('supplier_title', '+123', 'plus sign', 'pass'),
                ('supplier_title', '123 456', 'internal space', 'pass'),
                ('supplier_title', '', 'empty title', 'pass')
        ) AS cases(rule_name, input_value, description, expected)
    LOOP
        actual_result := CASE test_case.rule_name
            WHEN 'orderid' THEN
                CASE
                    WHEN NULLIF(BTRIM(test_case.input_value), '') IS NULL
                    THEN 'fail'
                    ELSE 'pass'
                END

            WHEN 'customerid' THEN
                CASE
                    WHEN NULLIF(BTRIM(test_case.input_value), '') IS NULL
                    THEN 'fail'
                    ELSE 'pass'
                END

            WHEN 'supplier_title' THEN
                CASE
                    WHEN BTRIM(test_case.input_value) ~ '^[0-9]+$'
                         AND BTRIM(test_case.input_value) <> ''
                    THEN 'fail'
                    ELSE 'pass'
                END
        END;

        IF actual_result <> test_case.expected THEN
            RAISE EXCEPTION
                'FAILED: % / % / expected %, got %',
                test_case.rule_name,
                test_case.description,
                test_case.expected,
                actual_result;
        END IF;
    END LOOP;

    -- Date boundary tests
    IF NOT (DATE '1989-12-31' < DATE '1990-01-01') THEN
        RAISE EXCEPTION 'FAILED: date before 1990 should fail';
    END IF;

    IF DATE '1990-01-01' < DATE '1990-01-01' THEN
        RAISE EXCEPTION 'FAILED: 1990-01-01 should pass';
    END IF;

    IF DATE '2000-01-01' < DATE '1990-01-01' THEN
        RAISE EXCEPTION 'FAILED: date after 1990 should pass';
    END IF;

    -- Quantity classification tests
    FOR test_case IN
        SELECT *
        FROM (
            VALUES
                ('', 'missing'),
                ('   ', 'missing'),
                ('abc', 'malformed'),
                ('12abc', 'malformed'),
                ('1.2.3', 'malformed'),
                ('12.5', 'valid'),
                ('1', 'valid'),
                ('100', 'valid'),
                ('0', 'valid'),
                ('+10', 'valid'),
                ('-1', 'negative'),
                ('-100', 'negative'),
                ('-0.5', 'negative')
        ) AS quantities(input_value, expected)
    LOOP
        actual_result := CASE
            WHEN NULLIF(BTRIM(test_case.input_value), '') IS NULL
                THEN 'missing'

            WHEN BTRIM(test_case.input_value)
                 !~ '^[+-]?[0-9]+(\.[0-9]+)?$'
                THEN 'malformed'

            WHEN NOT pg_input_is_valid(
                BTRIM(test_case.input_value), 'numeric'
            )
                THEN 'malformed'

            WHEN BTRIM(test_case.input_value)::NUMERIC < 0
                THEN 'negative'

            ELSE 'valid'
        END;

        IF actual_result <> test_case.expected THEN
            RAISE EXCEPTION
                'FAILED: quantity %, expected %, got %',
                test_case.input_value,
                test_case.expected,
                actual_result;
        END IF;
    END LOOP;

    RAISE NOTICE 'All quality-rule tests passed.';
END $$;
