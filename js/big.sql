-- 1. Create the refunds table
CREATE TABLE IF NOT EXISTS public.refunds (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    original_sale_id uuid REFERENCES public.sales(id),
    business_id uuid REFERENCES public.business_info(id),
    user_id uuid REFERENCES public.users(id),
    username text,
    product_name text NOT NULL,
    quantity numeric NOT NULL,
    price numeric NOT NULL,
    total_amount numeric NOT NULL,
    refund_reason text,
    payment_type text DEFAULT 'Refund',
    exchange_product_name text,
    exchange_quantity numeric,
    extra_paid numeric DEFAULT 0,
    public_token text,
    date_refunded date DEFAULT CURRENT_DATE,
    created_at timestamptz DEFAULT NOW()
);

-- 2. Enable RLS (but we'll only access via Edge Functions)
ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.refunds 
ADD COLUMN IF NOT EXISTS original_sale_date date;
-- 4. Create the list function (for refund history)


CREATE OR REPLACE FUNCTION public.get_refunds_list_secure(
    p_business_id uuid,
    p_start_date date,
    p_end_date date
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
    v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', id,
            'original_sale_id', original_sale_id,
            'original_sale_date', original_sale_date,  -- 🚨 NOW INCLUDED
            'product_name', product_name,
            'quantity', quantity,
            'price', price,
            'total_amount', total_amount,
            'refund_reason', refund_reason,
            'payment_type', payment_type,
            'exchange_product_name', exchange_product_name,
            'extra_paid', extra_paid,
            'username', username,
            'public_token', public_token,
            'date_refunded', date_refunded,
            'created_at', created_at
        )
    ) INTO v_result
    FROM (
        SELECT * FROM public.refunds
        WHERE business_id = p_business_id
          AND date_refunded BETWEEN p_start_date AND p_end_date
        ORDER BY created_at DESC
    ) AS filtered;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

NOTIFY pgrst, 'reload schema';



DROP FUNCTION IF EXISTS public.insert_refund_secure(jsonb, uuid, uuid);

CREATE OR REPLACE FUNCTION public.insert_refund_secure(
    p_record jsonb,
    p_user_id uuid,
    p_business_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
    v_result jsonb;
    v_token text;
    v_orig_sale public.sales;
    v_refund_id uuid;
    v_original_sale_id uuid;
    v_is_exchange boolean;
    v_qty numeric;
    v_price numeric;
    v_reason text;
    v_product_name text;
    v_now timestamptz := NOW();
    v_sale_date date;
    v_new_payment_type text;
    v_total_refunded numeric;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    -- 🚨 DEBUG LOGS
    RAISE NOTICE '🔍 Step 1: p_record = %', p_record;
    RAISE NOTICE '🔍 Step 2: p_user_id = %, p_business_id = %', p_user_id, p_business_id;

    v_original_sale_id := NULLIF(p_record->>'original_sale_id', '')::uuid;
    v_qty := COALESCE((p_record->>'quantity')::numeric, 0);
    v_price := COALESCE((p_record->>'price')::numeric, 0);
    v_reason := p_record->>'refund_reason';
    v_product_name := p_record->>'product_name';
    v_is_exchange := COALESCE((p_record->>'payment_type') = 'Exchange', false);

    RAISE NOTICE '🔍 Step 3: original_sale_id = %, qty = %, price = %', v_original_sale_id, v_qty, v_price;

    IF v_original_sale_id IS NULL THEN
        RAISE EXCEPTION 'original_sale_id is required (got: %)', p_record->>'original_sale_id';
    END IF;

    SELECT * INTO v_orig_sale FROM public.sales
    WHERE id = v_original_sale_id 
      AND business_id = p_business_id;
    
    IF v_orig_sale.id IS NULL THEN
        RAISE EXCEPTION 'Original sale not found: id = %, business_id = %', v_original_sale_id, p_business_id;
    END IF;

    RAISE NOTICE '🔍 Step 4: Found sale: product = %, qty = %', v_orig_sale.product_name, v_orig_sale.quantity;

    SELECT COALESCE(SUM(quantity), 0) INTO v_total_refunded
    FROM public.refunds
    WHERE original_sale_id = v_original_sale_id;

    RAISE NOTICE '🔍 Step 5: Total refunded so far = %', v_total_refunded;

    IF v_total_refunded + v_qty > v_orig_sale.quantity THEN
        RAISE EXCEPTION 'Total refunded (%) exceeds sold (%)', 
            v_total_refunded + v_qty, v_orig_sale.quantity;
    END IF;

    v_sale_date := v_orig_sale.date_sold;
    v_token := substr(md5(random()::text || clock_timestamp()::text), 1, 16);
    v_refund_id := gen_random_uuid();

    RAISE NOTICE '🔍 Step 6: Inserting into refunds...';

    INSERT INTO public.refunds (
        id, original_sale_id, business_id, user_id, username,
        product_name, quantity, price, total_amount,
        refund_reason, payment_type, exchange_product_name,
        exchange_quantity, extra_paid, public_token,
        date_refunded, original_sale_date, created_at
    ) VALUES (
        v_refund_id, v_original_sale_id, p_business_id, p_user_id,
        p_record->>'username',
        COALESCE(v_product_name, v_orig_sale.product_name),
        v_qty, v_price, v_price * v_qty,
        v_reason,
        COALESCE(NULLIF(p_record->>'payment_type', ''), 'Refund'),
        NULLIF(p_record->>'exchange_product_name', ''),
        COALESCE((p_record->>'exchange_quantity')::numeric, 0),
        COALESCE((p_record->>'extra_paid')::numeric, 0),
        v_token,
        COALESCE(NULLIF(p_record->>'date_refunded', '')::date, CURRENT_DATE),
        v_sale_date, v_now
    );

    RAISE NOTICE '🔍 Step 7: Updating original sale...';

    v_new_payment_type := CASE WHEN v_is_exchange THEN 'Exchange' ELSE 'Refund' END;

    UPDATE public.sales
    SET 
        payment_type = v_new_payment_type,
        refund_reason = v_reason,
        updated_at = v_now,
        metadata = COALESCE(metadata, '{}'::jsonb) || jsonb_build_object(
            'refund_id', v_refund_id,
            'refunded_at', v_now,
            'refunded_by', p_record->>'username',
            'refund_quantity', v_qty,
            'refund_price', v_price,
            'refund_reason', v_reason,
            'is_exchange', v_is_exchange,
            'exchange_product_name', p_record->>'exchange_product_name'
        )
    WHERE id = v_original_sale_id
      AND business_id = p_business_id;

    SELECT row_to_json(r.*)::jsonb INTO v_result 
    FROM public.refunds r WHERE r.id = v_refund_id;

    RAISE NOTICE '🔍 Step 8: Success! Refund ID = %', v_refund_id;

    RETURN v_result;
END;
$function$;

NOTIFY pgrst, 'reload schema';
-- Reload schema cache
NOTIFY pgrst, 'reload schema';