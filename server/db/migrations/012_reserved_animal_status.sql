LOCK TABLE public.animals IN SHARE ROW EXCLUSIVE MODE;

DO $$
DECLARE
    current_definition TEXT;
BEGIN
    SELECT pg_get_constraintdef(oid, true)
      INTO current_definition
      FROM pg_constraint
     WHERE conrelid = 'public.animals'::regclass
       AND conname = 'animals_status_check'
       AND contype = 'c';

    IF current_definition =
       'CHECK (status = ANY (ARRAY[''draft''::text, ''pending''::text, ''approved''::text, ''rejected''::text, ''suspended''::text, ''reserved''::text, ''sold''::text, ''closed''::text]))'
    THEN
        RETURN;
    END IF;

    IF current_definition IS DISTINCT FROM
       'CHECK (status = ANY (ARRAY[''draft''::text, ''pending''::text, ''approved''::text, ''rejected''::text, ''suspended''::text, ''sold''::text, ''closed''::text]))'
    THEN
        RAISE EXCEPTION 'Unexpected animals_status_check definition; aborting';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM pg_constraint
         WHERE conrelid = 'public.animals'::regclass
           AND conname = 'animals_status_check_v2'
    ) THEN
        RAISE EXCEPTION 'animals_status_check_v2 already exists; aborting';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM public.animals
         WHERE status NOT IN (
             'draft', 'pending', 'approved', 'rejected',
             'suspended', 'reserved', 'sold', 'closed'
         )
    ) THEN
        RAISE EXCEPTION 'Unexpected animal status found; aborting';
    END IF;

    ALTER TABLE public.animals
        ADD CONSTRAINT animals_status_check_v2
        CHECK (status IN (
            'draft', 'pending', 'approved', 'rejected',
            'suspended', 'reserved', 'sold', 'closed'
        )) NOT VALID;
    ALTER TABLE public.animals DROP CONSTRAINT animals_status_check;
    ALTER TABLE public.animals
        RENAME CONSTRAINT animals_status_check_v2 TO animals_status_check;
    ALTER TABLE public.animals
        VALIDATE CONSTRAINT animals_status_check;
END
$$;
