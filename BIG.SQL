SET local check_function_bodies = off;

ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" REVOKE ALL ON FUNCTIONS FROM "anon";

ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" REVOKE ALL ON FUNCTIONS FROM "authenticated";

CREATE EXTENSION "http" SCHEMA "extensions";

CREATE EXTENSION "pg_cron";

CREATE EXTENSION "pg_net" SCHEMA "public";

CREATE SEQUENCE "public"."app_events_id_seq" AS integer INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 START WITH 1 CACHE 1 NO CYCLE;

CREATE SEQUENCE "public"."business_events_id_seq" AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 CACHE 1 NO CYCLE;

CREATE SEQUENCE "public"."session_revoke_log_id_seq" AS bigint INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START WITH 1 CACHE 1 NO CYCLE;

CREATE SEQUENCE "public"."visits_id_seq" AS integer INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 START WITH 1 CACHE 1 NO CYCLE;

CREATE TABLE "public"."active_devices" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "business_id"        uuid,
  "device_fingerprint" text                     NOT NULL,
  "device_name"        text,
  "last_active"        timestamp with time zone DEFAULT now(),
  "created_at"         timestamp with time zone DEFAULT now(),
  "updated_at"         timestamp with time zone DEFAULT now(),
  "user_id"            uuid,
  CONSTRAINT "active_devices_pkey" PRIMARY KEY (id),
  CONSTRAINT "unique_business_device" UNIQUE (business_id, device_fingerprint)
);

ALTER TABLE "public"."active_devices"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."app_events" (
  "id"         integer                  NOT NULL DEFAULT nextval('public.app_events_id_seq'::regclass),
  "device_id"  text                     NOT NULL,
  "event_type" text                     NOT NULL,
  "event_data" jsonb,
  "ip_hash"    text,
  "country"    text,
  "city"       text,
  "latitude"   double precision,
  "longitude"  double precision,
  "user_agent" text,
  "username"   text,
  "created_at" timestamp with time zone DEFAULT now(),
  "updated_at" timestamp with time zone DEFAULT now(),
  "user_id"    uuid,
  "version"    text,
  CONSTRAINT "app_events_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."app_events"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."business_events" (
  "id"          bigint                   NOT NULL DEFAULT nextval('public.business_events_id_seq'::regclass),
  "business_id" uuid                     NOT NULL,
  "event_type"  text                     NOT NULL,
  "payload"     jsonb                    NOT NULL DEFAULT '{}'::jsonb,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "business_events_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."business_events"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."business_info" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"                  text                     DEFAULT ''::text,
  "address"               text                     DEFAULT ''::text,
  "phone"                 text                     DEFAULT ''::text,
  "email"                 text                     DEFAULT ''::text,
  "website"               text                     DEFAULT ''::text,
  "details"               text                     DEFAULT ''::text,
  "logo_url"              text                     DEFAULT ''::text,
  "currency"              text                     DEFAULT 'XAF'::text,
  "language"              text                     DEFAULT 'en'::text,
  "setup_completed"       boolean                  DEFAULT false,
  "owner_name"            text                     DEFAULT ''::text,
  "weekly_target"         numeric                  DEFAULT 0,
  "monthly_target"        numeric                  DEFAULT 0,
  "email_schedule"        jsonb                    DEFAULT '{"enabled": false, "frequency": "daily"}'::jsonb,
  "alert_types"           jsonb                    DEFAULT '{"expiry": true, "restock": true, "lowStock": true}'::jsonb,
  "warranty_duration"     integer                  DEFAULT 0,
  "warranty_unit"         text                     DEFAULT 'days'::text,
  "warranty_text"         text                     DEFAULT ''::text,
  "font_style"            text                     DEFAULT 'default'::text,
  "festive_badge_enabled" boolean                  DEFAULT false,
  "current_badge_index"   integer                  DEFAULT 0,
  "social_media_handles"  text                     DEFAULT ''::text,
  "phone_number_two"      text                     DEFAULT ''::text,
  "created_at"            timestamp with time zone DEFAULT now(),
  "updated_at"            timestamp with time zone DEFAULT now(),
  "description"           text,
  "email_alerts_enabled"  boolean                  DEFAULT false,
  "license_plan"          text,
  "license_status"        text                     DEFAULT 'inactive'::text,
  "license_expires_at"    timestamp with time zone,
  "license_activated_at"  timestamp with time zone,
  "max_devices"           integer                  DEFAULT 1,
  "custom_badge_text"     text,
  "use_custom_badge"      boolean,
  "created_by"            uuid,
  "created_by_name"       text,
  "dashboard_preferences" jsonb                    DEFAULT '{}'::jsonb,
  "supermarket_settings"  jsonb                    DEFAULT '{}'::jsonb,
  "cover_url"             text,
  "bio"                   text                     DEFAULT ''::text,
  "storefront_enabled"    boolean                  DEFAULT false,
  "whatsapp_number"       text,
  "social_links"          jsonb                    DEFAULT '{}'::jsonb,
  "slug"                  text,
  "country"               text                     DEFAULT ''::text,
  "meta_feed_token"       text,
  "shipping_price"        text                     DEFAULT '1500.00'::text,
  CONSTRAINT "business_info_meta_feed_token_unique" UNIQUE (meta_feed_token),
  CONSTRAINT "business_info_pkey" PRIMARY KEY (id),
  CONSTRAINT "business_info_slug_unique" UNIQUE (slug)
);

ALTER TABLE "public"."business_info"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."credit_sales" (
  "id"                   uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "product_name"         text,
  "quantity"             integer                  DEFAULT 1,
  "price"                numeric(10,2)            DEFAULT 0,
  "total_amount"         numeric(15,2)            DEFAULT 0,
  "customer_name"        text                     DEFAULT ''::text,
  "customer_phone"       text                     DEFAULT ''::text,
  "advance_payment"      numeric(15,2)            DEFAULT 0,
  "advance_payment_date" date,
  "credit_balance"       numeric(15,2)            DEFAULT 0,
  "status"               text                     DEFAULT 'pending'::text,
  "payments"             jsonb                    DEFAULT '[]'::jsonb,
  "related_sale_id"      text,
  "paid_amount"          numeric                  DEFAULT 0,
  "date_paid"            date,
  "username"             text                     DEFAULT ''::text,
  "type"                 text                     DEFAULT 'product'::text,
  "business_id"          uuid,
  "date_sold"            date,
  "payment_type"         text                     DEFAULT 'Credit'::text,
  "created_at"           timestamp with time zone DEFAULT now(),
  "updated_at"           timestamp with time zone DEFAULT now(),
  "receipt_id"           text,
  "user_id"              uuid,
  "public_token"         text,
  CONSTRAINT "credit_sales_pkey" PRIMARY KEY (id),
  CONSTRAINT "credit_sales_status_check" CHECK ((status = ANY (ARRAY['pending'::text, 'partial'::text, 'paid'::text, 'unpaid'::text, 'Active'::text, 'active'::text])))
);

ALTER TABLE "public"."credit_sales"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."customer_receipts" (
  "id"                     uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "receipt_id"             text                     NOT NULL,
  "date"                   date,
  "customer_name"          text                     DEFAULT ''::text,
  "cashier"                text                     DEFAULT ''::text,
  "customer_phone"         text                     DEFAULT ''::text,
  "items"                  jsonb                    DEFAULT '[]'::jsonb,
  "amount_paid"            numeric                  DEFAULT 0,
  "balance_due"            numeric                  DEFAULT 0,
  "advance_payment_amount" numeric                  DEFAULT 0,
  "advance_payment_date"   date,
  "payment_type_display"   text                     DEFAULT 'Cash'::text,
  "business_id"            uuid,
  "source"                 text                     DEFAULT 'custom'::text,
  "created_at"             timestamp with time zone DEFAULT now(),
  "updated_at"             timestamp with time zone DEFAULT now(),
  "advance_payment"        numeric                  DEFAULT '0'::numeric,
  "user_id"                uuid,
  "public_token"           text,
  CONSTRAINT "customer_receipts_pkey" PRIMARY KEY (id),
  CONSTRAINT "customer_receipts_receipt_id_key" UNIQUE (receipt_id)
);

ALTER TABLE "public"."customer_receipts"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."customers" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"        text                     NOT NULL,
  "phone"       text                     DEFAULT ''::text,
  "email"       text                     DEFAULT ''::text,
  "address"     text                     DEFAULT ''::text,
  "notes"       text                     DEFAULT ''::text,
  "business_id" uuid,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  "user_id"     uuid,
  CONSTRAINT "customers_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."customers"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."device_clear_challenges" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "business_id"    uuid                     NOT NULL,
  "user_id"        uuid                     NOT NULL,
  "challenge_hash" text                     NOT NULL,
  "expires_at"     timestamp with time zone NOT NULL,
  "used_at"        timestamp with time zone,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "device_clear_challenges_challenge_hash_key" UNIQUE (challenge_hash),
  CONSTRAINT "device_clear_challenges_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."device_clear_challenges"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."device_clear_challenges" FROM "anon", "authenticated";

CREATE TABLE "public"."email_verifications" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "email"       text                     NOT NULL,
  "code_hash"   text                     NOT NULL,
  "purpose"     text                     NOT NULL DEFAULT 'setup'::text,
  "attempts"    integer                  NOT NULL DEFAULT 0,
  "expires_at"  timestamp with time zone NOT NULL,
  "consumed_at" timestamp with time zone,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "email_verifications_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."email_verifications"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."email_verifications" FROM "anon", "authenticated";

CREATE TABLE "public"."expenses" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "description" text                     NOT NULL,
  "amount"      numeric(15,2)            DEFAULT 0,
  "category"    text                     DEFAULT 'general'::text,
  "date"        date                     DEFAULT CURRENT_DATE,
  "type"        text                     DEFAULT ''::text,
  "notes"       text                     DEFAULT ''::text,
  "loan_id"     uuid,
  "username"    text                     DEFAULT ''::text,
  "business_id" uuid,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  "user_id"     uuid,
  CONSTRAINT "expenses_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."expenses"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."loans" (
  "id"               uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "borrower"         text                     DEFAULT ''::text,
  "borrower_contact" text                     DEFAULT ''::text,
  "loan_type"        text                     DEFAULT 'personal'::text,
  "amount"           numeric(15,2)            DEFAULT 0,
  "interest_rate"    numeric                  DEFAULT 0,
  "issue_date"       date,
  "due_date"         date,
  "purpose"          text                     DEFAULT ''::text,
  "status"           text                     DEFAULT 'Active'::text,
  "repayments"       jsonb                    DEFAULT '[]'::jsonb,
  "paid_date"        date,
  "marked_as_paid"   boolean                  DEFAULT false,
  "created_by"       text                     DEFAULT ''::text,
  "business_id"      uuid,
  "created_at"       timestamp with time zone DEFAULT now(),
  "updated_at"       timestamp with time zone DEFAULT now(),
  "user_id"          uuid,
  CONSTRAINT "loans_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."loans"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."notes" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "title"       text                     DEFAULT 'Untitled'::text,
  "content"     text                     DEFAULT ''::text,
  "user_id"     uuid,
  "business_id" uuid,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  CONSTRAINT "notes_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."notes"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."notifications" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "type"               text                     NOT NULL DEFAULT 'general'::text,
  "event"              text                     DEFAULT ''::text,
  "username"           text,
  "promoter_name"      text,
  "message"            text                     NOT NULL,
  "recipient_username" text                     DEFAULT 'all'::text,
  "business_id"        uuid,
  "is_read"            boolean                  DEFAULT false,
  "created_at"         timestamp with time zone DEFAULT now(),
  "data"               jsonb,
  "title"              text,
  "updated_at"         timestamp with time zone,
  "user_id"            uuid,
  CONSTRAINT "notifications_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."notifications"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."password_reset_attempts" (
  "user_id"         uuid                     NOT NULL,
  "failed_attempts" integer                  NOT NULL DEFAULT 0,
  "locked_until"    timestamp with time zone,
  CONSTRAINT "password_reset_attempts_pkey" PRIMARY KEY (user_id)
);

ALTER TABLE "public"."password_reset_attempts"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."password_reset_attempts" FROM "anon", "authenticated";

CREATE TABLE "public"."password_reset_codes" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"     uuid                     NOT NULL,
  "code_hash"   text                     NOT NULL,
  "expires_at"  timestamp with time zone NOT NULL,
  "attempts"    integer                  NOT NULL DEFAULT 0,
  "consumed_at" timestamp with time zone,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "password_reset_codes_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."password_reset_codes"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."password_reset_codes" FROM "anon", "authenticated";

CREATE TABLE "public"."password_reset_tokens" (
  "id"         uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"    uuid                     NOT NULL,
  "token_hash" text                     NOT NULL,
  "method"     text                     NOT NULL,
  "expires_at" timestamp with time zone NOT NULL,
  "used_at"    timestamp with time zone,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "password_reset_tokens_pkey" PRIMARY KEY (id),
  CONSTRAINT "password_reset_tokens_token_hash_key" UNIQUE (token_hash)
);

ALTER TABLE "public"."password_reset_tokens"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."password_reset_tokens" FROM "anon", "authenticated";

CREATE TABLE "public"."payment_intents" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "reference"    text                     NOT NULL,
  "business_id"  uuid,
  "user_id"      uuid,
  "plan"         text                     NOT NULL,
  "interval"     text                     NOT NULL,
  "amount"       numeric                  NOT NULL,
  "status"       text                     DEFAULT 'pending'::text,
  "created_at"   timestamp with time zone DEFAULT now(),
  "completed_at" timestamp with time zone,
  CONSTRAINT "payment_intents_pkey" PRIMARY KEY (id),
  CONSTRAINT "payment_intents_reference_key" UNIQUE (reference)
);

ALTER TABLE "public"."payment_intents"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."platform_broadcasts" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "message"     text                     NOT NULL,
  "level"       text                     NOT NULL DEFAULT 'info'::text,
  "is_active"   boolean                  NOT NULL DEFAULT false,
  "dismissible" boolean                  NOT NULL DEFAULT true,
  "starts_at"   timestamp with time zone NOT NULL DEFAULT now(),
  "ends_at"     timestamp with time zone,
  "created_by"  uuid,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"  timestamp with time zone NOT NULL DEFAULT now(),
  "link_url"    text,
  "link_label"  text,
  CONSTRAINT "platform_broadcasts_level_check" CHECK ((level = ANY (ARRAY['info'::text, 'warning'::text, 'danger'::text, 'success'::text]))),
  CONSTRAINT "platform_broadcasts_link_label_len" CHECK (((link_label IS NULL) OR (length(link_label) <= 60))),
  CONSTRAINT "platform_broadcasts_link_url_len" CHECK (((link_url IS NULL) OR (length(link_url) <= 500))),
  CONSTRAINT "platform_broadcasts_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."platform_broadcasts"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."push_subscriptions" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "business_id" uuid,
  "user_id"     text,
  "endpoint"    text                     NOT NULL,
  "p256dh"      text                     NOT NULL,
  "auth"        text                     NOT NULL,
  "user_agent"  text,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  "vapid_key"   text,
  CONSTRAINT "push_subscriptions_endpoint_key" UNIQUE (endpoint),
  CONSTRAINT "push_subscriptions_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."push_subscriptions"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."rate_limits" (
  "key"      text                     NOT NULL,
  "count"    integer                  NOT NULL DEFAULT 0,
  "reset_at" timestamp with time zone NOT NULL,
  CONSTRAINT "rate_limits_pkey" PRIMARY KEY (key)
);

ALTER TABLE "public"."rate_limits"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."rate_limits" FROM "anon", "authenticated";

CREATE TABLE "public"."refunds" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "original_sale_id"      uuid,
  "business_id"           uuid,
  "user_id"               uuid,
  "username"              text,
  "product_name"          text                     NOT NULL,
  "quantity"              numeric                  NOT NULL,
  "price"                 numeric                  NOT NULL,
  "total_amount"          numeric                  NOT NULL,
  "refund_reason"         text,
  "payment_type"          text                     DEFAULT 'Refund'::text,
  "exchange_product_name" text,
  "exchange_quantity"     numeric,
  "extra_paid"            numeric                  DEFAULT 0,
  "public_token"          text,
  "date_refunded"         date                     DEFAULT CURRENT_DATE,
  "created_at"            timestamp with time zone DEFAULT now(),
  "original_sale_date"    date,
  CONSTRAINT "refunds_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."refunds"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."reminders" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "title"        text                     NOT NULL,
  "message"      text                     DEFAULT ''::text,
  "type"         text                     DEFAULT 'once'::text,
  "date"         date,
  "time"         text                     DEFAULT '09:00'::text,
  "status"       text                     DEFAULT 'active'::text,
  "is_active"    boolean                  DEFAULT true,
  "username"     text                     DEFAULT ''::text,
  "created_by"   text                     DEFAULT ''::text,
  "business_id"  uuid,
  "completed_at" timestamp with time zone,
  "created_at"   timestamp with time zone DEFAULT now(),
  "updated_at"   timestamp with time zone DEFAULT now(),
  "user_id"      uuid,
  "notified_at"  timestamp with time zone,
  CONSTRAINT "reminders_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."reminders"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."sales" (
  "id"                   uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "product_name"         text                     NOT NULL,
  "productname"          text,
  "quantity"             integer                  DEFAULT 1,
  "price"                numeric(15,2)            DEFAULT 0,
  "total_amount"         numeric(15,2)            DEFAULT 0,
  "payment_type"         text                     DEFAULT 'Cash'::text,
  "customer_name"        text                     DEFAULT ''::text,
  "customer_phone"       text                     DEFAULT ''::text,
  "type"                 text                     DEFAULT 'product'::text,
  "tax_rate"             numeric                  DEFAULT 0,
  "tax_amount"           numeric                  DEFAULT 0,
  "credit_balance"       numeric                  DEFAULT 0,
  "amount_paid"          numeric                  DEFAULT 0,
  "balance_due"          numeric                  DEFAULT 0,
  "advance_payment"      numeric                  DEFAULT 0,
  "advance_payment_date" date,
  "mobile_money_type"    text                     DEFAULT ''::text,
  "hybrid_breakdown"     jsonb                    DEFAULT '{}'::jsonb,
  "receipt_id"           text,
  "serial_number"        text,
  "refund_of"            text,
  "refund_reason"        text,
  "exchange_with"        text,
  "extra_paid"           numeric                  DEFAULT 0,
  "product_id"           uuid,
  "exchange_product_id"  uuid,
  "is_exchange_extra"    boolean                  DEFAULT false,
  "is_loan_repayment"    boolean                  DEFAULT false,
  "loan_id"              uuid,
  "credit_sale_ref_id"   text,
  "credit_remaining"     numeric,
  "credit_status"        text,
  "notes"                text,
  "metadata"             jsonb                    DEFAULT '{}'::jsonb,
  "username"             text                     DEFAULT ''::text,
  "business_id"          uuid,
  "date_sold"            date                     DEFAULT CURRENT_DATE,
  "created_at"           timestamp with time zone DEFAULT now(),
  "category"             character varying(255),
  "unit_price"           numeric(10,2),
  "total_price"          numeric(10,2),
  "subtotal"             numeric(10,2),
  "updated_at"           timestamp with time zone DEFAULT now(),
  "user_id"              uuid,
  "public_token"         text,
  CONSTRAINT "sales_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."sales"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."session_revoke_log" (
  "id"               bigint                   NOT NULL DEFAULT nextval('public.session_revoke_log_id_seq'::regclass),
  "user_id"          uuid,
  "business_id"      uuid,
  "revoked_at"       timestamp with time zone,
  "db_user"          text,
  "application_name" text,
  "client_addr"      inet,
  "backend_pid"      integer,
  "txid"             bigint,
  "logged_at"        timestamp with time zone DEFAULT now(),
  "session_token"    text,
  "session_id"       text,
  CONSTRAINT "session_revoke_log_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."session_revoke_log"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."stock_history" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "item_name"       text,
  "action"          text                     DEFAULT ''::text,
  "quantity_change" text,
  "quantitychange"  text,
  "username"        text                     DEFAULT ''::text,
  "user_id"         uuid,
  "business_id"     uuid,
  "timestamp"       timestamp with time zone DEFAULT now(),
  "created_at"      timestamp with time zone DEFAULT now(),
  "type"            character varying(255),
  "updated_at"      timestamp with time zone DEFAULT now(),
  CONSTRAINT "stock_history_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."stock_history"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."stock" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"               text                     NOT NULL,
  "type"               text                     DEFAULT 'product'::text,
  "category"           text                     DEFAULT ''::text,
  "subcategory"        text                     DEFAULT ''::text,
  "quantity"           integer                  DEFAULT 0,
  "price"              numeric(15,2)            DEFAULT 0,
  "cost_price"         numeric(15,2)            DEFAULT 0,
  "image_url"          text                     DEFAULT ''::text,
  "date_added"         date                     DEFAULT CURRENT_DATE,
  "hasbeensold"        boolean                  DEFAULT false,
  "tax_rate"           numeric                  DEFAULT 0,
  "created_by"         uuid,
  "username"           text                     DEFAULT ''::text,
  "business_id"        uuid,
  "created_at"         timestamp with time zone DEFAULT now(),
  "updated_at"         timestamp with time zone DEFAULT now(),
  "barcode"            text,
  "user_id"            uuid,
  "description"        text                     DEFAULT ''::text,
  "is_featured"        boolean                  DEFAULT false,
  "show_in_storefront" boolean                  DEFAULT false,
  CONSTRAINT "stock_pkey" PRIMARY KEY (id),
  CONSTRAINT "stock_type_check" CHECK ((type = ANY (ARRAY['product'::text, 'service'::text])))
);

ALTER TABLE "public"."stock"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."storefront_products" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "business_id"  uuid,
  "stock_id"     uuid,
  "name"         text                     NOT NULL,
  "description"  text                     DEFAULT ''::text,
  "price"        numeric                  NOT NULL,
  "category"     text                     DEFAULT ''::text,
  "image_url"    text,
  "images"       jsonb                    DEFAULT '[]'::jsonb,
  "is_featured"  boolean                  DEFAULT false,
  "is_available" boolean                  DEFAULT true,
  "sort_order"   integer                  DEFAULT 0,
  "created_at"   timestamp with time zone DEFAULT now(),
  "updated_at"   timestamp with time zone DEFAULT now(),
  CONSTRAINT "storefront_products_pkey" PRIMARY KEY (id),
  CONSTRAINT "storefront_products_stock_id_unique" UNIQUE (stock_id)
);

ALTER TABLE "public"."storefront_products"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."tasks" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "title"           text                     NOT NULL,
  "description"     text                     DEFAULT ''::text,
  "assigned_to"     text                     DEFAULT 'all'::text,
  "created_by"      text                     DEFAULT ''::text,
  "due_date"        date,
  "status"          text                     DEFAULT 'pending'::text,
  "is_announcement" boolean                  DEFAULT false,
  "is_active"       boolean                  DEFAULT true,
  "completed_at"    timestamp with time zone,
  "completed_by"    text                     DEFAULT ''::text,
  "business_id"     uuid,
  "created_at"      timestamp with time zone DEFAULT now(),
  "updated_at"      timestamp with time zone DEFAULT now(),
  "user_id"         uuid,
  CONSTRAINT "tasks_pkey" PRIMARY KEY (id),
  CONSTRAINT "tasks_status_check" CHECK ((status = ANY (ARRAY['pending'::text, 'completed'::text])))
);

ALTER TABLE "public"."tasks"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."transactions" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"         uuid,
  "business_id"     uuid,
  "reference"       text                     NOT NULL,
  "plan"            text                     NOT NULL,
  "amount"          integer                  NOT NULL,
  "interval"        text                     NOT NULL,
  "status"          text                     DEFAULT 'pending'::text,
  "payment_method"  text                     DEFAULT 'paystack'::text,
  "created_at"      timestamp with time zone DEFAULT now(),
  "updated_at"      timestamp with time zone DEFAULT now(),
  "is_subscription" boolean                  DEFAULT false,
  CONSTRAINT "transactions_pkey" PRIMARY KEY (id),
  CONSTRAINT "transactions_reference_key" UNIQUE (reference)
);

ALTER TABLE "public"."transactions"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_backups" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"     uuid                     NOT NULL,
  "username"    text,
  "data"        jsonb                    DEFAULT '{}'::jsonb,
  "device_info" jsonb                    DEFAULT '{}'::jsonb,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  "business_id" uuid,
  CONSTRAINT "user_backups_pkey" PRIMARY KEY (id),
  CONSTRAINT "user_backups_user_id_unique" UNIQUE (user_id)
);

ALTER TABLE "public"."user_backups"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_device_visits" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"       uuid                     NOT NULL,
  "device_type"   text                     NOT NULL,
  "first_seen_at" timestamp with time zone NOT NULL DEFAULT now(),
  "last_seen_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "user_device_visits_device_type_check" CHECK ((device_type = ANY (ARRAY['mobile'::text, 'tablet'::text, 'desktop'::text]))),
  CONSTRAINT "user_device_visits_pkey" PRIMARY KEY (id),
  CONSTRAINT "user_device_visits_user_id_device_type_key" UNIQUE (user_id, device_type)
);

ALTER TABLE "public"."user_device_visits"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_feedback" (
  "id"               bigint                   GENERATED BY DEFAULT AS IDENTITY NOT NULL,
  "created_at"       timestamp with time zone DEFAULT now(),
  "sentiment"        text                     NOT NULL,
  "suggestions"      text                     NOT NULL,
  "username"         text,
  "email"            text,
  "device_id"        text,
  "actions"          text,
  "install_date"     text,
  "country"          text,
  "city"             text,
  "latitude"         double precision,
  "longitude"        double precision,
  "user_agent"       text,
  "platform"         text,
  "language"         text,
  "status"           text                     DEFAULT 'new'::text,
  "reviewed_at"      timestamp with time zone,
  "metadata"         jsonb                    DEFAULT '{}'::jsonb,
  "feedback_sources" text,
  "feedback_type"    text,
  "business_id"      uuid,
  "updated_at"       timestamp with time zone DEFAULT now(),
  "user_id"          uuid,
  CONSTRAINT "user_feedback_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."user_feedback"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_sessions" (
  "token"              text                     NOT NULL,
  "user_id"            uuid                     NOT NULL,
  "business_id"        uuid                     NOT NULL,
  "user_agent"         text,
  "ip_address"         text,
  "provider"           text                     DEFAULT 'email'::text,
  "created_at"         timestamp with time zone DEFAULT now(),
  "last_seen_at"       timestamp with time zone DEFAULT now(),
  "expires_at"         timestamp with time zone NOT NULL,
  "revoked_at"         timestamp with time zone,
  "device_fingerprint" text,
  CONSTRAINT "user_sessions_pkey" PRIMARY KEY (token)
);

ALTER TABLE "public"."user_sessions"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_setups" (
  "id"                   bigint                   GENERATED BY DEFAULT AS IDENTITY NOT NULL,
  "created_at"           timestamp with time zone DEFAULT now(),
  "username"             text                     NOT NULL,
  "email"                text,
  "owner_name"           text,
  "business_name"        text,
  "business_address"     text,
  "business_phone"       text,
  "business_website"     text,
  "business_description" text,
  "city"                 text,
  "country"              text,
  "region"               text,
  "latitude"             double precision,
  "longitude"            double precision,
  "location_source"      text,
  "language"             text                     DEFAULT 'en'::text,
  "currency"             text                     DEFAULT 'XAF'::text,
  "warranty_duration"    integer                  DEFAULT 0,
  "warranty_unit"        text                     DEFAULT 'days'::text,
  "device_id"            text,
  "ip_address"           text,
  "user_agent"           text,
  "setup_completed_at"   timestamp with time zone DEFAULT now(),
  "app_version"          text                     DEFAULT '1.0'::text,
  "metadata"             jsonb                    DEFAULT '{}'::jsonb,
  "business_id"          uuid,
  "updated_at"           timestamp with time zone DEFAULT now(),
  "user_id"              uuid,
  CONSTRAINT "user_setups_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."user_setups"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."users" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "username"              text                     NOT NULL,
  "password"              text,
  "full_name"             text                     DEFAULT ''::text,
  "first_name"            text                     DEFAULT ''::text,
  "surname"               text                     DEFAULT ''::text,
  "role"                  text                     DEFAULT 'sales'::text,
  "email"                 text                     DEFAULT ''::text,
  "phone"                 text                     DEFAULT ''::text,
  "address"               text                     DEFAULT ''::text,
  "is_owner"              boolean                  DEFAULT false,
  "photo_url"             text                     DEFAULT ''::text,
  "photo"                 text                     DEFAULT ''::text,
  "business_id"           uuid,
  "permissions"           jsonb                    DEFAULT '[]'::jsonb,
  "security_questions"    jsonb                    DEFAULT '[]'::jsonb,
  "promoted_at"           timestamp with time zone,
  "demoted_at"            timestamp with time zone,
  "created_at"            timestamp with time zone DEFAULT now(),
  "updated_at"            timestamp with time zone DEFAULT now(),
  "promoted_by"           text,
  "promotion_date_label"  date,
  "isOwner"               text,
  "created_by"            uuid,
  "created_by_name"       text,
  "ownerUserId"           text,
  "last_login"            text,
  "failed_login_attempts" integer                  DEFAULT 0,
  "locked_until"          timestamp with time zone,
  "bigmouse"              boolean                  DEFAULT false,
  "google_sub"            text,
  CONSTRAINT "users_pkey" PRIMARY KEY (id),
  CONSTRAINT "users_role_check" CHECK ((role = ANY (ARRAY['administrator'::text, 'manager'::text, 'sales'::text])))
);

ALTER TABLE "public"."users"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."userupdate" (
  "id"                   bigint                   GENERATED BY DEFAULT AS IDENTITY NOT NULL,
  "created_at"           timestamp with time zone DEFAULT now(),
  "username"             text                     NOT NULL,
  "email"                text,
  "owner_name"           text,
  "business_name"        text,
  "business_address"     text,
  "business_phone"       text,
  "business_website"     text,
  "business_description" text,
  "city"                 text,
  "country"              text,
  "region"               text,
  "latitude"             double precision,
  "longitude"            double precision,
  "location_source"      text,
  "language"             text                     DEFAULT 'en'::text,
  "currency"             text                     DEFAULT 'XAF'::text,
  "warranty_duration"    integer                  DEFAULT 0,
  "warranty_unit"        text                     DEFAULT 'days'::text,
  "device_id"            text,
  "ip_address"           text,
  "user_agent"           text,
  "setup_completed_at"   timestamp with time zone DEFAULT now(),
  "app_version"          text                     DEFAULT '1.0'::text,
  "metadata"             jsonb                    DEFAULT '{}'::jsonb,
  "business_id"          uuid,
  "user_id"              uuid,
  "updated_at"           timestamp with time zone DEFAULT now(),
  CONSTRAINT "userupdate_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."userupdate"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."verified_emails" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "email"       text                     NOT NULL,
  "token_hash"  text                     NOT NULL,
  "purpose"     text                     NOT NULL,
  "business_id" uuid,
  "expires_at"  timestamp with time zone NOT NULL,
  "consumed_at" timestamp with time zone,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "verified_emails_pkey" PRIMARY KEY (id),
  CONSTRAINT "verified_emails_token_hash_key" UNIQUE (token_hash)
);

ALTER TABLE "public"."verified_emails"
  ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE "public"."verified_emails" FROM "anon", "authenticated";

CREATE TABLE "public"."visits" (
  "id"              integer                  NOT NULL DEFAULT nextval('public.visits_id_seq'::regclass),
  "visitor_id"      text                     NOT NULL,
  "page_url"        text                     NOT NULL,
  "referrer"        text,
  "browser"         text,
  "browser_version" text,
  "os"              text,
  "os_version"      text,
  "device_type"     text,
  "device_model"    text,
  "country"         text,
  "city"            text,
  "latitude"        double precision,
  "longitude"       double precision,
  "ip_hash"         text,
  "visited_at"      timestamp with time zone DEFAULT now(),
  "updated_at"      timestamp with time zone DEFAULT now(),
  "user_id"         uuid,
  CONSTRAINT "visits_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."visits"
  ENABLE ROW LEVEL SECURITY;

ALTER SEQUENCE "public"."app_events_id_seq" OWNED BY "public"."app_events"."id";

ALTER SEQUENCE "public"."business_events_id_seq" OWNED BY "public"."business_events"."id";

ALTER SEQUENCE "public"."session_revoke_log_id_seq" OWNED BY "public"."session_revoke_log"."id";

ALTER SEQUENCE "public"."visits_id_seq" OWNED BY "public"."visits"."id";

CREATE OR REPLACE FUNCTION public.activate_license_secure (
  p_user_id        uuid,
  p_business_id    uuid,
  p_business_name  text,
  p_business_email text,
  p_business_phone text,
  p_owner_name     text,
  p_currency       text,
  p_language       text,
  p_plan           text,
  p_interval       text,
  p_amount         numeric,
  p_reference      text,
  p_payment_method text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_new_business_id uuid;
    v_business record;
    v_expiry timestamptz;
    v_result jsonb;
BEGIN
    -- Calculate expiry based on interval
    IF p_interval = 'yearly' THEN
        v_expiry := NOW() + INTERVAL '1 year';
    ELSE
        v_expiry := NOW() + INTERVAL '1 month';
    END IF;

    -- Check if business already exists
    SELECT * INTO v_business FROM public.business_info WHERE id = p_business_id;

    IF v_business.id IS NULL THEN
        -- Create new business
        INSERT INTO public.business_info (
            name, email, phone, owner_name, currency, language, 
            license_status, license_plan, license_expires_at, license_activated_at
        ) VALUES (
            p_business_name, p_business_email, p_business_phone, p_owner_name, p_currency, p_language,
            'active', p_plan, v_expiry, NOW()
        ) RETURNING id INTO v_new_business_id;
        
        -- Link user to the new business
        UPDATE public.users SET business_id = v_new_business_id WHERE id = p_user_id;
    ELSE
        -- Update existing business license
        UPDATE public.business_info SET
            license_status = 'active',
            license_plan = p_plan,
            license_expires_at = v_expiry,
            license_activated_at = NOW()
        WHERE id = p_business_id;
        v_new_business_id := p_business_id;
    END IF;

    -- Record the transaction securely
    INSERT INTO public.transactions (
        user_id, business_id, reference, plan, amount, interval, status, payment_method, is_subscription, created_at
    ) VALUES (
        p_user_id, v_new_business_id, p_reference, p_plan, p_amount, p_interval, 'completed', p_payment_method, (p_payment_method = 'paystack_subscription'), NOW()
    );

    -- Return the fully activated business info
    SELECT row_to_json(b) INTO v_result FROM public.business_info b WHERE b.id = v_new_business_id;
    RETURN v_result;
END; $function$;

REVOKE ALL ON FUNCTION "public"."activate_license_secure"(uuid, uuid, text, text, text, text, text, text, text, text, numeric, text, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.assert_session (
  p_token       text,
  p_business_id uuid
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_user_id uuid;
BEGIN
    IF p_token IS NULL OR btrim(p_token) = '' THEN
        RAISE EXCEPTION 'Missing session token' USING ERRCODE = '42501';
    END IF;
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Missing business id' USING ERRCODE = '42501';
    END IF;

    SELECT s.user_id INTO v_user_id
    FROM public.sessions s
    WHERE s.token       = p_token
      AND s.business_id = p_business_id
      AND s.expires_at  > now();

    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Invalid or expired session' USING ERRCODE = '42501';
    END IF;

    -- Refresh last_seen_at (cheap: one row update)
    UPDATE public.sessions
       SET last_seen_at = now()
     WHERE token = p_token;

    RETURN v_user_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."assert_session"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.assert_session_user (
  p_token   text,
  p_user_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    IF p_token IS NULL OR btrim(p_token) = '' THEN
        RAISE EXCEPTION 'Missing session token' USING ERRCODE = '42501';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.sessions
         WHERE token      = p_token
           AND user_id    = p_user_id
           AND expires_at > now()
    ) THEN
        RAISE EXCEPTION 'Invalid or expired session' USING ERRCODE = '42501';
    END IF;

    UPDATE public.sessions SET last_seen_at = now() WHERE token = p_token;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."assert_session_user"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.check_and_record_device_visit (
  p_user_id     uuid,
  p_business_id uuid,
  p_device_type text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
  v_row public.user_device_visits;
BEGIN
  IF p_user_id IS NULL OR p_business_id IS NULL THEN
    RAISE EXCEPTION 'user_id and business_id required' USING ERRCODE = 'check_violation';
  END IF;

  IF p_device_type NOT IN ('mobile','tablet','desktop') THEN
    RAISE EXCEPTION 'invalid device_type' USING ERRCODE = 'check_violation';
  END IF;

  -- Confirm the user actually belongs to this business (belt & braces)
  IF NOT EXISTS (
    SELECT 1 FROM public.users
    WHERE id = p_user_id AND business_id = p_business_id
  ) THEN
    RAISE EXCEPTION 'user does not belong to business' USING ERRCODE = 'check_violation';
  END IF;

  -- Try to find an existing record
  SELECT * INTO v_row
  FROM public.user_device_visits
  WHERE user_id = p_user_id AND device_type = p_device_type;

  IF v_row.id IS NULL THEN
    -- First visit on this device type for this user
    INSERT INTO public.user_device_visits (user_id, device_type)
    VALUES (p_user_id, p_device_type)
    RETURNING * INTO v_row;

    RETURN jsonb_build_object(
      'is_first_visit', true,
      'device_type',    p_device_type,
      'first_seen_at',  v_row.first_seen_at
    );
  ELSE
    -- Already visited — just bump last_seen_at
    UPDATE public.user_device_visits
    SET last_seen_at = now()
    WHERE id = v_row.id;

    RETURN jsonb_build_object(
      'is_first_visit', false,
      'device_type',    p_device_type,
      'first_seen_at',  v_row.first_seen_at
    );
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."check_and_record_device_visit"(uuid, uuid, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.check_and_record_device_visit_secure (
  p_user_id     uuid,
  p_business_id uuid,
  p_device_type text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
  v_row public.user_device_visits;
BEGIN
  IF p_user_id IS NULL OR p_business_id IS NULL THEN
    RAISE EXCEPTION 'user_id and business_id required' USING ERRCODE = 'check_violation';
  END IF;
  IF p_device_type NOT IN ('mobile','tablet','desktop') THEN
    RAISE EXCEPTION 'invalid device_type' USING ERRCODE = 'check_violation';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.users
    WHERE id = p_user_id AND business_id = p_business_id
  ) THEN
    RAISE EXCEPTION 'user does not belong to business' USING ERRCODE = 'check_violation';
  END IF;

  SELECT * INTO v_row FROM public.user_device_visits
  WHERE user_id = p_user_id AND device_type = p_device_type;

  IF v_row.id IS NULL THEN
    INSERT INTO public.user_device_visits (user_id, device_type)
    VALUES (p_user_id, p_device_type) RETURNING * INTO v_row;
    RETURN jsonb_build_object('is_first_visit', true, 'device_type', p_device_type);
  ELSE
    UPDATE public.user_device_visits SET last_seen_at = now() WHERE id = v_row.id;
    RETURN jsonb_build_object('is_first_visit', false, 'device_type', p_device_type);
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."check_and_record_device_visit_secure"(uuid, uuid, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.check_email_exists_secure (
  p_email text
)
  RETURNS boolean
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_exists boolean;
BEGIN
    -- Check if the email exists in the users table
    SELECT EXISTS (
        SELECT 1 FROM public.users WHERE email = p_email
    ) INTO v_exists;
    
    RETURN v_exists;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."check_email_exists_secure"(text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.check_rate_limit (
  p_key            text,
  p_max            integer,
  p_window_seconds integer
)
  RETURNS boolean
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_row public.rate_limits;
BEGIN
  IF p_max <= 0 OR p_window_seconds <= 0 THEN RETURN false; END IF;
  SELECT * INTO v_row FROM public.rate_limits WHERE key = p_key FOR UPDATE;
  IF NOT FOUND OR v_row.reset_at < now() THEN
    INSERT INTO public.rate_limits (key, count, reset_at)
    VALUES (p_key, 1, now() + (p_window_seconds || ' seconds')::interval)
    ON CONFLICT (key) DO UPDATE SET count = 1, reset_at = excluded.reset_at;
    RETURN true;
  END IF;
  IF v_row.count >= p_max THEN RETURN false; END IF;
  UPDATE public.rate_limits SET count = count + 1 WHERE key = p_key;
  RETURN true;
END; $function$;

REVOKE ALL ON FUNCTION "public"."check_rate_limit"(text, integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.check_slug_available_secure (
  p_slug text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_clean_slug text;
    v_taken boolean;
BEGIN
    v_clean_slug := LOWER(TRIM(COALESCE(p_slug, '')));

    IF v_clean_slug !~ '^[a-z0-9][a-z0-9-]{2,29}$' THEN
        RETURN jsonb_build_object(
            'available', false,
            'valid', false,
            'reason', 'Use 3-30 chars: lowercase letters, numbers, hyphens. Start with letter/number.'
        );
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.business_info
        WHERE slug = v_clean_slug
    )
    INTO v_taken;

    RETURN jsonb_build_object(
        'available', NOT v_taken,
        'valid', true,
        'reason',
            CASE
                WHEN v_taken THEN 'This slug is already taken'
                ELSE 'Available'
            END
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.check_username_exists_secure (
  p_username text
)
  RETURNS boolean
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_exists boolean;
BEGIN
    -- Check if the username exists in the users table
    SELECT EXISTS (
        SELECT 1 FROM public.users WHERE username = p_username
    ) INTO v_exists;
    
    RETURN v_exists;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."check_username_exists_secure"(text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.cleanup_ephemeral_tables()
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_deleted int;
BEGIN
  DELETE FROM public.password_reset_codes
  WHERE (consumed_at IS NOT NULL AND consumed_at < now() - interval '1 day')
     OR (expires_at  IS NOT NULL AND expires_at  < now() - interval '1 day');
  DELETE FROM public.password_reset_tokens
  WHERE (used_at    IS NOT NULL AND used_at    < now() - interval '1 day')
     OR (expires_at IS NOT NULL AND expires_at < now() - interval '1 day');
  DELETE FROM public.password_reset_attempts
  WHERE (locked_until IS NULL OR locked_until < now() - interval '1 day')
    AND COALESCE(failed_attempts, 0) = 0;
  DELETE FROM public.email_verifications
  WHERE (consumed_at IS NOT NULL AND consumed_at < now() - interval '1 day')
     OR (expires_at  IS NOT NULL AND expires_at  < now() - interval '1 day');
  DELETE FROM public.verified_emails
  WHERE (consumed_at IS NOT NULL AND consumed_at < now() - interval '1 day')
     OR (expires_at  IS NOT NULL AND expires_at  < now() - interval '1 day');
  DELETE FROM public.device_clear_challenges
  WHERE (used_at    IS NOT NULL AND used_at    < now() - interval '1 day')
     OR (expires_at IS NOT NULL AND expires_at < now() - interval '1 day');
  DELETE FROM public.rate_limits WHERE reset_at < now() - interval '1 day';
  DELETE FROM public.user_sessions
  WHERE (revoked_at IS NOT NULL AND revoked_at < now() - interval '30 days')
     OR (expires_at IS NOT NULL AND expires_at < now() - interval '30 days');
  DELETE FROM public.business_events WHERE created_at < now() - interval '90 days';
END; $function$;

REVOKE ALL ON FUNCTION "public"."cleanup_ephemeral_tables"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.cleanup_old_notifications()
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    -- Delete notifications older than 21 days (3 weeks) for specific types
    DELETE FROM public.notifications
    WHERE created_at < NOW() - INTERVAL '21 days'
    AND type IN ('daily_combined_report', 'manager_promoted', 'outstanding_balances_reminder');
END;
$function$;

REVOKE ALL ON FUNCTION "public"."cleanup_old_notifications"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.cleanup_old_sessions (
  p_retention_hours integer DEFAULT 24
)
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
  AS $function$
DECLARE
  v_cutoff  timestamptz := now() - make_interval(hours => p_retention_hours);
  v_deleted int;
BEGIN
  WITH deleted AS (
    DELETE FROM public.user_sessions
    WHERE (revoked_at IS NOT NULL OR expires_at < now())        -- dead
      AND COALESCE(last_seen_at, created_at) < v_cutoff         -- inactive 24h+
    RETURNING 1
  )
  SELECT COUNT(*) INTO v_deleted FROM deleted;

  RETURN v_deleted;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."cleanup_old_sessions"(integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.clear_active_devices_secure (
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required'
            USING ERRCODE = '22004';
    END IF;

    DELETE FROM public.active_devices
    WHERE business_id = p_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."clear_active_devices_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.clear_completed_tasks_secure (
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required'
            USING ERRCODE = '22004';
    END IF;

    DELETE FROM public.tasks
    WHERE business_id = p_business_id
      AND status = 'completed';
END;
$function$;

REVOKE ALL ON FUNCTION "public"."clear_completed_tasks_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.create_payment_intent_secure (
  p_plan        text,
  p_interval    text,
  p_amount      numeric,
  p_business_id uuid,
  p_user_id     uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_reference text;
BEGIN
    -- 🔒 HARD REQUIRE — edge function injects these from the session
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'user_id is required' USING ERRCODE = 'P0001';
    END IF;

    v_reference := 'SUB_' || EXTRACT(EPOCH FROM NOW())::bigint || '_' ||
                   substr(md5(random()::text), 1, 6);

    INSERT INTO public.payment_intents (
        reference, business_id, user_id, plan, interval, amount, status
    ) VALUES (
        v_reference, p_business_id, p_user_id, p_plan, p_interval, p_amount, 'pending'
    );

    RETURN jsonb_build_object(
        'reference', v_reference,
        'plan', p_plan,
        'interval', p_interval,
        'amount', p_amount
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."create_payment_intent_secure"(text, text, numeric, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.create_push_subscription_secure (
  p_endpoint    text,
  p_p256dh      text,
  p_auth        text,
  p_user_agent  text,
  p_user_id     uuid,
  p_business_id uuid,
  p_vapid_key   text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_row public.push_subscriptions;
BEGIN
    IF p_business_id IS NULL OR p_user_id IS NULL THEN
        RAISE EXCEPTION 'User and business are required'
            USING ERRCODE = '22004';
    END IF;

    IF p_endpoint IS NULL OR LENGTH(TRIM(p_endpoint)) = 0 THEN
        RAISE EXCEPTION 'Endpoint is required';
    END IF;

    IF p_p256dh IS NULL OR LENGTH(TRIM(p_p256dh)) = 0
       OR p_auth IS NULL OR LENGTH(TRIM(p_auth)) = 0 THEN
        RAISE EXCEPTION 'Push encryption keys are required';
    END IF;

    INSERT INTO public.push_subscriptions (
        business_id,
        user_id,
        endpoint,
        p256dh,
        auth,
        user_agent,
        vapid_key,
        created_at,
        updated_at
    )
    VALUES (
        p_business_id,
        p_user_id::text,
        p_endpoint,
        p_p256dh,
        p_auth,
        p_user_agent,
        p_vapid_key,
        NOW(),
        NOW()
    )
    ON CONFLICT (endpoint) DO UPDATE SET
        p256dh = EXCLUDED.p256dh,
        auth = EXCLUDED.auth,
        user_agent = EXCLUDED.user_agent,
        vapid_key = EXCLUDED.vapid_key,
        updated_at = NOW()
    WHERE
        public.push_subscriptions.business_id = EXCLUDED.business_id
        AND public.push_subscriptions.user_id = EXCLUDED.user_id
    RETURNING * INTO v_row;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'This push endpoint belongs to another account'
            USING ERRCODE = '42501';
    END IF;

    RETURN jsonb_build_object(
        'id', v_row.id,
        'endpoint', v_row.endpoint,
        'user_agent', v_row.user_agent,
        'created_at', v_row.created_at,
        'updated_at', v_row.updated_at
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."create_push_subscription_secure"(text, text, text, text, uuid, uuid, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_active_device_secure (
  p_business_id uuid,
  p_fingerprint text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_fingerprint IS NULL OR LENGTH(TRIM(p_fingerprint)) = 0 THEN
        RAISE EXCEPTION 'Device fingerprint is required';
    END IF;

    DELETE FROM public.active_devices
    WHERE business_id = p_business_id
      AND device_fingerprint = p_fingerprint;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_active_device_secure"(uuid, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_note_secure (
  p_id      uuid,
  p_user_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_business_id uuid;
BEGIN
    IF p_id IS NULL OR p_user_id IS NULL THEN
        RAISE EXCEPTION 'NOTE_AND_USER_REQUIRED';
    END IF;

    SELECT u.business_id
    INTO v_business_id
    FROM public.users u
    WHERE u.id = p_user_id;

    IF v_business_id IS NULL THEN
        RAISE EXCEPTION 'USER_NOT_FOUND_OR_NO_BUSINESS'
            USING ERRCODE = '42501';
    END IF;

    DELETE FROM public.notes
    WHERE id = p_id
      AND user_id = p_user_id
      AND business_id = v_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_note_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_reminder_secure (
  p_id          uuid,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'REMINDER_AND_BUSINESS_REQUIRED';
    END IF;

    DELETE FROM public.reminders
    WHERE id = p_id
      AND business_id = p_business_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'REMINDER_NOT_FOUND_OR_ACCESS_DENIED';
    END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_reminder_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_stock_secure (
  p_id          uuid,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'STOCK_ITEM_AND_BUSINESS_REQUIRED';
    END IF;

    DELETE FROM public.stock
    WHERE id = p_id
      AND business_id = p_business_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'STOCK_ITEM_NOT_FOUND_OR_ACCESS_DENIED';
    END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_stock_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_task_secure (
  p_id          uuid,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'TASK_AND_BUSINESS_REQUIRED';
    END IF;

    DELETE FROM public.tasks
    WHERE id = p_id
      AND business_id = p_business_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'TASK_NOT_FOUND_OR_ACCESS_DENIED';
    END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_task_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.delete_user_secure (
  p_username       text,
  p_business_id    uuid,
  p_admin_username text DEFAULT NULL::text,
  p_admin_password text DEFAULT NULL::text,
  p_session_token  text DEFAULT NULL::text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_target_id       uuid;
    v_target_role     text;
BEGIN

    IF p_username IS NULL OR length(trim(p_username)) = 0 THEN
        RAISE EXCEPTION 'username_required';
    END IF;

    SELECT id, role INTO v_target_id, v_target_role
      FROM public.users
     WHERE username = p_username AND business_id = p_business_id
     LIMIT 1;

    IF v_target_id IS NULL THEN RAISE EXCEPTION 'target_not_found'; END IF;
    IF v_target_role = 'administrator' THEN RAISE EXCEPTION 'cannot_delete_administrator'; END IF;

    -- Delete
    DELETE FROM public.users WHERE id = v_target_id AND business_id = p_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."delete_user_secure"(text, uuid, text, text, text) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.emit_business_event()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
  v_business_id UUID;
  v_event_type  TEXT;
  v_payload     JSONB;
BEGIN
  -- Which row changed?
  IF TG_TABLE_NAME = 'sales' THEN
    v_business_id := NEW.business_id;
    IF TG_OP = 'INSERT' THEN
      v_event_type := 'new_sale';
      v_payload := jsonb_build_object(
        'id',            NEW.id,
        'product_name',  NEW.product_name,
        'username',      NEW.username,
        'price',         NEW.price,
        'quantity',      NEW.quantity,
        'receipt_id',    NEW.receipt_id
      );
    END IF;

  ELSIF TG_TABLE_NAME = 'tasks' THEN
    v_business_id := NEW.business_id;
    IF TG_OP = 'INSERT' THEN
      v_event_type := 'new_task';
      v_payload := jsonb_build_object(
        'id',         NEW.id,
        'title',      NEW.title,
        'assigned_to', NEW.assigned_to,
        'created_by', NEW.created_by
      );
    END IF;

  ELSIF TG_TABLE_NAME = 'stock' THEN
    v_business_id := NEW.business_id;
    IF TG_OP = 'UPDATE' AND (OLD.quantity IS DISTINCT FROM NEW.quantity) THEN
      -- Only emit if we crossed the low-stock threshold
      IF NEW.quantity < 3 AND (OLD.quantity IS NULL OR OLD.quantity >= 3) THEN
        v_event_type := 'low_stock';
        v_payload := jsonb_build_object(
          'id',       NEW.id,
          'name',     NEW.name,
          'quantity', NEW.quantity
        );
      END IF;
    END IF;

  ELSIF TG_TABLE_NAME = 'credit_sales' THEN
    v_business_id := NEW.business_id;
    IF TG_OP = 'INSERT' THEN
      v_event_type := 'new_credit_sale';
      v_payload := jsonb_build_object(
        'id',             NEW.id,
        'customer_name',  NEW.customer_name,
        'total_amount',   NEW.total_amount,
        'due_date',       NEW.due_date
      );
    END IF;

  ELSIF TG_TABLE_NAME = 'customer_receipts' THEN
    v_business_id := NEW.business_id;
    IF TG_OP = 'INSERT' THEN
      v_event_type := 'new_receipt';
      v_payload := jsonb_build_object(
        'id',          NEW.id,
        'receipt_id',  NEW.receipt_id,
        'customer_name', NEW.customer_name
      );
    END IF;
  END IF;

  -- If nothing matched, do nothing
  IF v_business_id IS NULL OR v_event_type IS NULL THEN
    RETURN NEW;
  END IF;

  -- Insert the event
  INSERT INTO public.business_events (business_id, event_type, payload)
  VALUES (v_business_id, v_event_type, v_payload);

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."emit_business_event"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.emit_dashboard_prefs_change()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
BEGIN
    IF (OLD.dashboard_preferences IS DISTINCT FROM NEW.dashboard_preferences) THEN
        INSERT INTO public.business_events (business_id, event_type, payload)
        VALUES (
            NEW.id,
            'dashboard_preferences_changed',
            jsonb_build_object(
                'widgetVisibility', NEW.dashboard_preferences->'widgetVisibility',
                'compactNumbers',   NEW.dashboard_preferences->'compactNumbers'
            )
        );
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."emit_dashboard_prefs_change"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.emit_supermarket_settings_change()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    IF (OLD.supermarket_settings IS DISTINCT FROM NEW.supermarket_settings) THEN
        INSERT INTO public.business_events (business_id, event_type, payload)
        VALUES (
            NEW.id,
            'supermarket_settings_changed',
            jsonb_build_object(
                'settings', NEW.supermarket_settings,
                'changedAt', NOW()
            )
        );
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."emit_supermarket_settings_change"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.emit_user_role_change()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_event_type TEXT;
BEGIN
    -- Only fire on actual role changes
    IF OLD.role IS DISTINCT FROM NEW.role THEN
        IF NEW.role = 'manager' AND OLD.role = 'sales' THEN
            v_event_type := 'user_promoted';
        ELSIF NEW.role = 'sales' AND OLD.role = 'manager' THEN
            v_event_type := 'user_demoted';
        ELSE
            v_event_type := 'user_role_changed';
        END IF;

        INSERT INTO public.business_events (business_id, event_type, payload)
        VALUES (
            NEW.business_id,
            v_event_type,
            jsonb_build_object(
                'userId',         NEW.id,
                'username',       NEW.username,
                'fullName',       NEW.full_name,
                'email',          NEW.email,
                'photoUrl',       NEW.photo_url,
                'oldRole',        OLD.role,
                'newRole',        NEW.role,
                'promotedAt',     NEW.promoted_at,
                'promotedBy',     NEW.promoted_by,
                'demotedAt',      NEW.demoted_at,
                'promotionLabel', NEW.promotion_date_label,
                'changedAt',      NOW()
            )
        );
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."emit_user_role_change"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.fix_business_rls (
  tbl_name text
)
  RETURNS void
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    -- Drop old policies
    EXECUTE format('DROP POLICY IF EXISTS %I_select ON public.%I', tbl_name, tbl_name);
    EXECUTE format('DROP POLICY IF EXISTS %I_insert ON public.%I', tbl_name, tbl_name);
    EXECUTE format('DROP POLICY IF EXISTS %I_update ON public.%I', tbl_name, tbl_name);
    EXECUTE format('DROP POLICY IF EXISTS %I_delete_blocked ON public.%I', tbl_name, tbl_name);

    -- Create new policies with app.current_business_id
    EXECUTE format('CREATE POLICY %I_select ON public.%I FOR SELECT USING (business_id::text = current_setting(''app.current_business_id'', true))', tbl_name, tbl_name);
    EXECUTE format('CREATE POLICY %I_insert ON public.%I FOR INSERT WITH CHECK (business_id::text = current_setting(''app.current_business_id'', true))', tbl_name, tbl_name);
    EXECUTE format('CREATE POLICY %I_update ON public.%I FOR UPDATE USING (business_id::text = current_setting(''app.current_business_id'', true)) WITH CHECK (business_id::text = current_setting(''app.current_business_id'', true))', tbl_name, tbl_name);
    EXECUTE format('CREATE POLICY %I_delete_blocked ON public.%I FOR DELETE USING (false)', tbl_name, tbl_name);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."fix_business_rls"(text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_active_devices_secure (
  p_business_id uuid
)
  RETURNS TABLE (
    id                 uuid,
    device_fingerprint text,
    device_name        text,
    last_active        timestamp with time zone
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    RETURN QUERY
    SELECT
        ad.id,
        ad.device_fingerprint,
        ad.device_name,
        ad.last_active
    FROM public.active_devices ad
    WHERE ad.business_id = p_business_id
    ORDER BY ad.last_active DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_active_devices_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_admin_profile_secure (
  p_username    text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    -- 1. Require a valid business ID
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    -- 2. Require a username
    IF p_username IS NULL OR btrim(p_username) = '' THEN
        RAISE EXCEPTION 'Username is required'
            USING ERRCODE = '22004';
    END IF;

    -- 3. Fetch only the administrator belonging to this business
    SELECT jsonb_build_object(
        'id', id,
        'username', username,
        'full_name', full_name,
        'first_name', first_name,
        'surname', surname,
        'email', email,
        'phone', phone,
        'address', address,
        'role', role,
        'is_owner', is_owner,
        'photo_url', photo_url,
        'created_at', created_at
    )
    INTO v_result
    FROM public.users
    WHERE LOWER(username) = LOWER(btrim(p_username))
      AND role = 'administrator'
      AND business_id = p_business_id
    LIMIT 1;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_admin_profile_secure"(text, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_all_customers_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_customers jsonb;
BEGIN
    -- 1. Require a trusted business ID from the gateway.
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    -- 2. Collect customers from all three tenant-scoped tables.
    SELECT jsonb_agg(
        to_jsonb(subq)
        ORDER BY subq.name ASC
    )
    INTO v_customers
    FROM (
        SELECT
            name,
            MAX(phone) AS phone
        FROM (
            SELECT
                customer_name AS name,
                customer_phone AS phone
            FROM public.sales
            WHERE business_id = p_business_id

            UNION ALL

            SELECT
                customer_name AS name,
                customer_phone AS phone
            FROM public.credit_sales
            WHERE business_id = p_business_id

            UNION ALL

            SELECT
                name,
                phone
            FROM public.customers
            WHERE business_id = p_business_id
        ) AS combined
        WHERE name IS NOT NULL
          AND BTRIM(name) <> ''
          AND BTRIM(name) <> 'Tapez le nom du client'
        GROUP BY name
    ) AS subq;

    -- 3. Return an empty JSON array when no customers exist.
    RETURN COALESCE(v_customers, '[]'::jsonb);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_all_customers_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_all_storefronts_secure()
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'slug', b.slug,
            'name', b.name,
            'bio', COALESCE(b.bio, ''),
            'logo_url', COALESCE(b.logo_url, ''),
            'cover_url', COALESCE(b.cover_url, ''),
            'address', COALESCE(b.address, ''),
            'currency', COALESCE(b.currency, 'XAF'),
            'product_count', (
                SELECT COUNT(*) FROM public.stock s 
                WHERE s.business_id = b.id 
                  AND s.show_in_storefront = true 
                  AND s.quantity > 0
            ),
            'category_count', (
                SELECT COUNT(DISTINCT s.category) FROM public.stock s 
                WHERE s.business_id = b.id 
                  AND s.show_in_storefront = true 
                  AND s.quantity > 0
                  AND s.category IS NOT NULL 
                  AND s.category <> ''
            )
        )
        ORDER BY b.updated_at DESC NULLS LAST, b.created_at DESC
    ) INTO v_result
    FROM public.business_info b
    WHERE b.storefront_enabled = true
      AND b.slug IS NOT NULL;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_app_events_for_dashboard (
  p_start_date timestamp with time zone DEFAULT NULL::timestamp WITH time zone,
  p_end_date   timestamp with time zone DEFAULT NULL::timestamp WITH time zone,
  p_limit      integer                  DEFAULT 10000,
  p_offset     integer                  DEFAULT 0
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_rows  jsonb;
    v_total integer;
BEGIN
    SELECT count(*) INTO v_total
    FROM public.app_events
    WHERE (p_start_date IS NULL OR created_at >= p_start_date)
      AND (p_end_date   IS NULL OR created_at <= p_end_date);

    SELECT COALESCE(jsonb_agg(to_jsonb(e)), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT *
        FROM public.app_events
        WHERE (p_start_date IS NULL OR created_at >= p_start_date)
          AND (p_end_date   IS NULL OR created_at <= p_end_date)
        ORDER BY created_at DESC
        LIMIT p_limit
        OFFSET p_offset
    ) e;

    RETURN jsonb_build_object(
        'total', v_total,
        'rows',  v_rows
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_app_events_for_dashboard"(timestamp WITH time zone, timestamp WITH time zone, integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_available_usernames_secure (
  p_usernames text[]
)
  RETURNS SETOF text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    -- Return usernames from the input array that DO NOT exist in the users table
    RETURN QUERY 
    SELECT username FROM unnest(p_usernames) AS username
    EXCEPT
    SELECT username FROM public.users;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_available_usernames_secure"(text[]) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_business_info_by_id_secure (
  p_business_id uuid,
  p_id          uuid DEFAULT NULL::uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    -- 🔒 HARD REQUIRE — edge function always injects this from session
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    -- 🔒 p_id is IGNORED — the WHERE uses p_business_id only.
    --    A malicious client passing p_id=<other business> cannot
    --    read another tenant's data.

    SELECT jsonb_build_object(
        'name', name,
        'address', address,
        'phone', phone,
        'phone_number_two', phone_number_two,
        'email', email,
        'website', website,
        'social_media_handles', social_media_handles,
        'details', details,
        'logo_url', logo_url,
        'currency', currency,
        'language', language,
        'font_style', font_style,
        'warranty_duration', warranty_duration,
        'warranty_unit', warranty_unit,
        'warranty_text', warranty_text,
        'festive_badge_enabled', festive_badge_enabled,
        'current_badge_index', current_badge_index,
        'use_custom_badge', use_custom_badge,
        'custom_badge_text', custom_badge_text,
        'setup_completed', setup_completed,
        'description', description,
        'email_alerts_enabled', email_alerts_enabled,
        'dashboard_preferences', dashboard_preferences,
        'supermarket_settings', supermarket_settings,
        'license_plan', license_plan,
        'license_status', license_status,
        'license_expires_at', license_expires_at,
        'license_activated_at', license_activated_at,
        'max_devices', max_devices,
        'owner_name', owner_name
    ) INTO v_result
    FROM public.business_info
    WHERE id = p_business_id;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Business not found' USING ERRCODE = 'P0002';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_business_info_by_id_secure"(uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_business_info_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    -- 1. Reject a missing business ID
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    -- 2. Fetch only the requested business
    SELECT jsonb_build_object(
        'name', name,
        'email', email,
        'phone', phone,
        'address', address,
        'details', details,
        'website', website,
        'currency', currency,
        'language', language,
        'logo_url', logo_url,
        'font_style', font_style,
        'owner_name', owner_name,
        'description', description,
        'max_devices', max_devices,
        'license_plan', license_plan,
        'warranty_text', warranty_text,
        'warranty_unit', warranty_unit,
        'license_status', license_status,
        'setup_completed', setup_completed,
        'phone_number_two', phone_number_two,
        'use_custom_badge', use_custom_badge,
        'custom_badge_text', custom_badge_text,
        'warranty_duration', warranty_duration,
        'license_expires_at', license_expires_at,
        'current_badge_index', current_badge_index,
        'email_alerts_enabled', email_alerts_enabled,
        'license_activated_at', license_activated_at,
        'social_media_handles', social_media_handles,
        'supermarket_settings', supermarket_settings,
        'dashboard_preferences', dashboard_preferences,
        'festive_badge_enabled', festive_badge_enabled
    )
    INTO v_result
    FROM public.business_info
    WHERE id = p_business_id;

    -- 3. Return business information without business_id
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_business_info_secure"(uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_credit_sale_by_receipt_id_secure (
  p_receipt_id  text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_receipt_id IS NULL OR TRIM(p_receipt_id) = '' THEN
        RAISE EXCEPTION 'RECEIPT_ID_REQUIRED';
    END IF;

    SELECT to_jsonb(cs) - 'business_id'
    INTO v_result
    FROM public.credit_sales cs
    WHERE cs.receipt_id = p_receipt_id
      AND cs.business_id = p_business_id
    LIMIT 1;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_credit_sale_by_receipt_id_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_credit_sales_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(cs) - 'business_id' ORDER BY cs.created_at DESC),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.credit_sales cs
    WHERE cs.business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_credit_sales_secure"(uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_customer_receipt_secure (
  p_receipt_id  text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT (row_to_json(cr) - 'business_id') INTO v_result
    FROM public.customer_receipts cr
    WHERE cr.receipt_id = p_receipt_id
      AND cr.business_id = p_business_id
    LIMIT 1;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_customer_receipt_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_customer_receipts_list_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', cr.id,
                'receipt_id', cr.receipt_id,
                'date', cr.date,
                'customer_name', cr.customer_name,
                'amount_paid', cr.amount_paid,
                'public_token', cr.public_token,
                'items', cr.items,
                'payment_type_display', cr.payment_type_display
            )
            ORDER BY cr.date DESC
        ),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.customer_receipts cr
    WHERE cr.business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_customer_receipts_list_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_customer_transactions_secure (
  p_customer_name text,
  p_business_id   uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_sales jsonb;
    v_credits jsonb;
    v_receipt_count bigint;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_customer_name IS NULL OR TRIM(p_customer_name) = '' THEN
        RAISE EXCEPTION 'CUSTOMER_NAME_REQUIRED';
    END IF;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(s) - 'business_id' ORDER BY s.date_sold DESC),
        '[]'::jsonb
    )
    INTO v_sales
    FROM public.sales s
    WHERE s.business_id = p_business_id
      AND s.customer_name = p_customer_name;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(c) - 'business_id' ORDER BY c.created_at DESC),
        '[]'::jsonb
    )
    INTO v_credits
    FROM public.credit_sales c
    WHERE c.business_id = p_business_id
      AND c.customer_name = p_customer_name;

    SELECT COUNT(*)
    INTO v_receipt_count
    FROM public.customer_receipts cr
    WHERE cr.business_id = p_business_id
      AND cr.customer_name = p_customer_name;

    RETURN jsonb_build_object(
        'sales', v_sales,
        'credits', v_credits,
        'receipt_count', v_receipt_count
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_customer_transactions_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_dashboard_data_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_stock jsonb;
    v_sales jsonb;
BEGIN
    -- 1. Validate tenant ID
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required'
            USING ERRCODE = '22004';
    END IF;

    -- 2. Fetch tenant-scoped stock
    SELECT COALESCE(
        jsonb_agg(
            to_jsonb(s)
            ORDER BY s.name ASC
        ),
        '[]'::jsonb
    )
    INTO v_stock
    FROM (
        SELECT
            id,
            name,
            quantity,
            type,
            cost_price,
            price
        FROM public.stock
        WHERE business_id = p_business_id
    ) s;

    -- 3. Fetch tenant-scoped sales (last 30 days)
    SELECT COALESCE(
        jsonb_agg(
            to_jsonb(sl)
            ORDER BY sl.created_at DESC NULLS LAST
        ),
        '[]'::jsonb
    )
    INTO v_sales
    FROM (
        SELECT
            id,
            product_name,
            quantity,
            price,
            total_amount,
            payment_type,
            username,
            type,
            date_sold,
            receipt_id,
            product_id,
            created_at
        FROM public.sales
        WHERE business_id = p_business_id
          AND date_sold >= date_trunc('month', current_date - interval '1 month')::date
          AND date_sold < (current_date + 1)
    ) sl;

    -- 4. Preserve the frontend response structure
    RETURN jsonb_build_object(
        'stock', v_stock,
        'sales', v_sales
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_dashboard_data_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_exchange_products_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_rows jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'id',       s.id,
        'name',     s.name,
        'quantity', s.quantity,
        'price',    s.price,
        'type',     s.type,
        'category', s.category
    )), '[]'::jsonb)
    INTO v_rows
    FROM (
        SELECT id, name, quantity, price, type, category
        FROM public.stock
        WHERE business_id = p_business_id
          AND type = 'product'
          AND quantity > 0
        ORDER BY name ASC
    ) s;

    RETURN v_rows;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_exchange_products_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_expenses_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(e) - 'business_id' ORDER BY e.date DESC),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.expenses e
    WHERE e.business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_expenses_secure"(uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_filtered_combined_receipts_secure (
  p_business_id   uuid,
  p_receipt_id    text    DEFAULT NULL::text,
  p_customer_name text    DEFAULT NULL::text,
  p_date          date    DEFAULT NULL::date,
  p_status        text    DEFAULT NULL::text,
  p_limit         integer DEFAULT 30
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
DECLARE
  v_limit    int := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 60);
  v_rows     jsonb;
  v_total    int;
BEGIN
  -- ── Guards ────────────────────────────────────────────────────────
  IF p_business_id IS NULL THEN
    RAISE EXCEPTION 'BUSINESS_ID_REQUIRED' USING ERRCODE = '22004';
  END IF;

  -- ── Build the combined, deduped, normalized set once ──────────────
  WITH credit AS (
    SELECT
      'credit_sale'::text              AS type,
      COALESCE(cs.receipt_id,
               'CS-' || left(cs.id::text, 8)) AS "receiptId",
      COALESCE(cs.customer_name, '')   AS "customerName",
      COALESCE(cs.date_sold, cs.created_at::date) AS "date",
      COALESCE(cs.total_amount, 0)     AS "amount",
      COALESCE(cs.paid_amount, 0)      AS "paidAmount",
      COALESCE(cs.credit_balance, 0)   AS "balance",
      COALESCE(cs.status, 'pending')   AS "status",
      COALESCE(cs.payment_type, 'Credit') AS "paymentType",
      COALESCE(cs.username, '')        AS "cashier",
      jsonb_build_object(
        'product_name',    cs.product_name,
        'quantity',        cs.quantity,
        'price',           cs.price,
        'advance_payment', cs.advance_payment,
        'payments',        cs.payments
      )                                AS "details",
      'credit_sales'::text             AS "source",
      cs.created_at                    AS "created_at",
      cs.id                            AS sort_id
    FROM public.credit_sales cs
    WHERE cs.business_id = p_business_id
      AND (p_receipt_id   IS NULL OR cs.receipt_id    ILIKE '%' || p_receipt_id   || '%')
      AND (p_customer_name IS NULL OR cs.customer_name ILIKE '%' || p_customer_name || '%')
      AND (p_date         IS NULL OR cs.date_sold     = p_date)
      AND (p_status       IS NULL OR cs.status        = p_status)
  ),
  receipts AS (
    SELECT
      'customer_receipt'::text         AS type,
      cr.receipt_id                    AS "receiptId",
      COALESCE(cr.customer_name, '')   AS "customerName",
      COALESCE(cr.date, cr.created_at::date) AS "date",
      COALESCE(cr.amount_paid, 0) + COALESCE(cr.balance_due, 0) AS "amount",
      COALESCE(cr.amount_paid, 0)      AS "paidAmount",
      COALESCE(cr.balance_due, 0)      AS "balance",
      CASE
        WHEN COALESCE(cr.balance_due, 0) > 0 THEN 'partial'
        ELSE 'completed'
      END                              AS "status",
      COALESCE(cr.payment_type_display, 'Cash') AS "paymentType",
      COALESCE(cr.cashier, '')         AS "cashier",
      jsonb_build_object(
        'items',           COALESCE(cr.items, '[]'::jsonb),
        'item_count',
          CASE
            WHEN cr.items IS NULL OR jsonb_typeof(cr.items) <> 'array' THEN 0
            ELSE jsonb_array_length(cr.items)
          END,
        'advance_payment', COALESCE(cr.advance_payment_amount, 0)
      )                                AS "details",
      'customer_receipts'::text        AS "source",
      cr.created_at                    AS "created_at",
      cr.id                            AS sort_id
    FROM public.customer_receipts cr
    WHERE cr.business_id = p_business_id
      AND (p_receipt_id   IS NULL OR cr.receipt_id    ILIKE '%' || p_receipt_id   || '%')
      AND (p_customer_name IS NULL OR cr.customer_name ILIKE '%' || p_customer_name || '%')
      AND (p_date         IS NULL OR cr.date          = p_date)
      -- status filter only applies to credit sales; ignore for receipts
      AND p_status IS NULL
  ),
  combined AS (
    SELECT * FROM credit
    UNION ALL
    SELECT * FROM receipts
  ),
  -- Dedupe by receiptId — prefer credit_sale if both exist, else whichever
  -- came first by created_at (matches your JS `seenReceiptIds` behavior)
  deduped AS (
    SELECT DISTINCT ON ("receiptId") *
    FROM combined
    ORDER BY "receiptId", "created_at" DESC
  ),
  sorted AS (
    SELECT * FROM deduped
    ORDER BY "created_at" DESC
  )
  SELECT
    COUNT(*)::int,
    COALESCE(
      (SELECT jsonb_agg(to_jsonb(s) - 'sort_id')
       FROM (SELECT * FROM sorted LIMIT v_limit) s),
      '[]'::jsonb
    )
  INTO v_total, v_rows
  FROM sorted;

  -- ── Response ──────────────────────────────────────────────────────
  RETURN jsonb_build_object(
    'data',     v_rows,
    'total',    v_total,
    'limit',    v_limit,
    'hasMore',  v_total > v_limit,
    'message',  CASE
                  WHEN v_total > v_limit
                    THEN 'Showing first ' || v_limit || ' of ' || v_total ||
                         ' records. Please use the Date filter to narrow results.'
                  ELSE 'Showing all ' || v_total || ' records.'
                END
  );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_filtered_combined_receipts_secure"(uuid, text, text, date, text, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_filtered_credit_sales_secure (
  p_business_id   uuid,
  p_customer_name text    DEFAULT NULL::text,
  p_date          date    DEFAULT NULL::date,
  p_status        text    DEFAULT NULL::text,
  p_limit         integer DEFAULT 30
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
    v_total_count integer;
    v_limit integer;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    v_limit := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 30);

    WITH filtered AS (
        SELECT
            cs.id,
            cs.product_name,
            cs.quantity,
            cs.price,
            cs.total_amount,
            cs.customer_name,
            cs.customer_phone,
            cs.advance_payment,
            cs.advance_payment_date,
            cs.credit_balance,
            cs.status,
            cs.related_sale_id,
            cs.paid_amount,
            cs.date_paid,
            cs.username,
            cs.type,
            cs.date_sold,
            cs.payment_type,
            cs.created_at,
            cs.updated_at,
            cs.receipt_id,
            cs.payments,
            EXTRACT(DAY FROM (NOW() - cs.created_at)) AS days_open,
            CASE
                WHEN cs.total_amount > 0 THEN
                    ROUND((cs.paid_amount / cs.total_amount) * 100, 2)
                ELSE 0
            END AS payment_progress
        FROM public.credit_sales cs
        WHERE cs.business_id = p_business_id
          AND (
              p_customer_name IS NULL
              OR cs.customer_name ILIKE '%' || p_customer_name || '%'
          )
          AND (p_date IS NULL OR cs.date_sold = p_date)
          AND (p_status IS NULL OR cs.status = p_status)
    ),
    counted AS (
        SELECT COUNT(*)::integer AS total
        FROM filtered
    ),
    limited AS (
        SELECT *
        FROM filtered
        ORDER BY created_at DESC
        LIMIT v_limit
    )
    SELECT
        counted.total,
        jsonb_build_object(
            'data',
            COALESCE(
                (
                    SELECT jsonb_agg(to_jsonb(l))
                    FROM limited l
                ),
                '[]'::jsonb
            ),
            'total',
            counted.total,
            'limit',
            v_limit,
            'has_more',
            counted.total > v_limit,
            'message',
            CASE
                WHEN counted.total > v_limit THEN
                    'Showing ' || v_limit || ' of ' || counted.total ||
                    ' records. Please use date filters to narrow results.'
                ELSE
                    'Showing all ' || counted.total || ' records.'
            END
        )
    INTO v_total_count, v_result
    FROM counted;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_filtered_credit_sales_secure"(uuid, text, date, text, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_filtered_customer_receipts_secure (
  p_business_id   uuid,
  p_receipt_id    text    DEFAULT NULL::text,
  p_customer_name text    DEFAULT NULL::text,
  p_date          date    DEFAULT NULL::date,
  p_limit         integer DEFAULT 30
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_limit integer;
    v_total integer;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    v_limit := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 30);

    WITH matching AS (
        SELECT cr.*
        FROM public.customer_receipts cr
        WHERE cr.business_id = p_business_id
          AND (
              NULLIF(BTRIM(p_receipt_id), '') IS NULL
              OR cr.receipt_id ILIKE '%' || BTRIM(p_receipt_id) || '%'
          )
          AND (
              NULLIF(BTRIM(p_customer_name), '') IS NULL
              OR cr.customer_name ILIKE '%' || BTRIM(p_customer_name) || '%'
          )
          AND (p_date IS NULL OR cr.date = p_date)
    ),
    counted AS (
        SELECT COUNT(*)::integer AS total
        FROM matching
    ),
    limited AS (
        SELECT
            m.*,
            COALESCE((
                SELECT SUM((item->>'price')::numeric)
                FROM jsonb_array_elements(
                    CASE
                        WHEN jsonb_typeof(m.items) = 'array'
                        THEN m.items
                        ELSE '[]'::jsonb
                    END
                ) AS item
            ), 0) AS receipt_total,
            (
                SELECT COUNT(*)::integer
                FROM jsonb_array_elements(
                    CASE
                        WHEN jsonb_typeof(m.items) = 'array'
                        THEN m.items
                        ELSE '[]'::jsonb
                    END
                )
            ) AS item_count,
            EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    CASE
                        WHEN jsonb_typeof(m.items) = 'array'
                        THEN m.items
                        ELSE '[]'::jsonb
                    END
                ) AS item
                WHERE item->>'paymentType' = 'Refund'
                   OR item->>'type' = 'Refund'
            ) AS has_refund
        FROM matching m
        ORDER BY m.date DESC, m.created_at DESC
        LIMIT v_limit
    )
    SELECT
        counted.total,
        jsonb_build_object(
            'data',
            COALESCE(
                (
                    SELECT jsonb_agg(
                        to_jsonb(l) - 'business_id' - 'user_id'
                        ORDER BY l.date DESC, l.created_at DESC
                    )
                    FROM limited l
                ),
                '[]'::jsonb
            ),
            'total', counted.total,
            'limit', v_limit,
            'has_more', counted.total > v_limit,
            'message',
            CASE
                WHEN counted.total > v_limit THEN
                    'Showing ' || v_limit || ' of ' || counted.total ||
                    ' records. Please use date filters to narrow results.'
                ELSE
                    'Showing all ' || counted.total || ' records.'
            END
        )
    INTO v_total, v_result
    FROM counted;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_filtered_customer_receipts_secure"(uuid, text, text, date, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_filtered_sales_receipts_secure (
  p_business_id uuid,
  p_start_date  date    DEFAULT NULL::date,
  p_end_date    date    DEFAULT NULL::date,
  p_limit       integer DEFAULT 100,
  p_offset      integer DEFAULT 0
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    result_data jsonb;
    v_limit integer;
    v_offset integer;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_start_date IS NOT NULL
       AND p_end_date IS NOT NULL
       AND p_start_date > p_end_date THEN
        RAISE EXCEPTION 'Start date cannot be after end date'
            USING ERRCODE = '22007';
    END IF;

    IF p_limit IS NULL OR p_limit < 1 THEN
        RAISE EXCEPTION 'Limit must be at least 1'
            USING ERRCODE = '22023';
    END IF;

    IF p_offset IS NULL OR p_offset < 0 THEN
        RAISE EXCEPTION 'Offset cannot be negative'
            USING ERRCODE = '22023';
    END IF;

    v_limit := LEAST(p_limit, 500);
    v_offset := p_offset;

    WITH filtered_sales AS (
        SELECT
            s.id,
            s.receipt_id,
            s.product_name,
            s.quantity,
            s.price,
            s.total_amount,
            s.payment_type,
            s.customer_name,
            s.customer_phone,
            s.type,
            s.username,
            s.date_sold,
            s.created_at,
            s.updated_at,
            s.credit_balance,
            s.amount_paid,
            s.balance_due,
            s.advance_payment,
            s.advance_payment_date,
            s.notes,
            s.metadata,
            s.category,
            s.unit_price,
            s.total_price,
            s.subtotal,
            CASE
                WHEN s.price IS NOT NULL AND s.price > 0
                     AND s.cost_price IS NOT NULL
                THEN ROUND(
                    ((s.price - s.cost_price) / s.price) * 100,
                    2
                )
                ELSE NULL
            END AS profit_margin
        FROM public.sales s
        WHERE s.business_id = p_business_id
          AND (
              p_start_date IS NULL
              OR s.date_sold >= p_start_date
          )
          AND (
              p_end_date IS NULL
              OR s.date_sold < p_end_date + 1
          )
        ORDER BY s.date_sold DESC, s.created_at DESC
        LIMIT v_limit
        OFFSET v_offset
    ),
    total_count AS (
        SELECT COUNT(*) AS total
        FROM public.sales s
        WHERE s.business_id = p_business_id
          AND (
              p_start_date IS NULL
              OR s.date_sold >= p_start_date
          )
          AND (
              p_end_date IS NULL
              OR s.date_sold < p_end_date + 1
          )
    )
    SELECT jsonb_build_object(
        'data',
        COALESCE(
            (
                SELECT jsonb_agg(to_jsonb(fs))
                FROM filtered_sales fs
            ),
            '[]'::jsonb
        ),
        'total',
        (SELECT total FROM total_count),
        'limit',
        v_limit,
        'offset',
        v_offset
    )
    INTO result_data;

    RETURN result_data;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_filtered_sales_receipts_secure"(uuid, date, date, integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_grouped_subcategories (
  p_business_id uuid,
  p_year        integer
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result  jsonb;
    v_y0      date;
    v_y1      date;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;
    IF p_year IS NULL OR p_year < 2000 OR p_year > 2100 THEN
        RAISE EXCEPTION 'INVALID_YEAR';
    END IF;

    -- 🔒 REMOVED: PERFORM set_config('app.current_business_id', p_business_id::text, false);
    -- (was dead code — every query below already filters by p_business_id)

    v_y0 := make_date(p_year,     1, 1);
    v_y1 := make_date(p_year + 1, 1, 1);

    WITH
    sales_agg AS (
        SELECT LOWER(sa.product_name)         AS pname,
               COUNT(*)                       AS sales_count,
               COALESCE(SUM(sa.quantity), 0)  AS units_sold,
               COALESCE(SUM(sa.total_amount),0) AS revenue
          FROM public.sales sa
         WHERE sa.business_id   = p_business_id
           AND sa.date_sold::date >= v_y0
           AND sa.date_sold::date <  v_y1
         GROUP BY LOWER(sa.product_name)
    ),
    items AS (
        SELECT
            s.id,
            s.name,
            s.category,
            s.subcategory,
            s.quantity,
            s.price,
            s.cost_price,
            s.image_url,
            s.type,
            COALESCE(sa.units_sold,  0) AS units_sold,
            COALESCE(sa.revenue,     0) AS revenue,
            COALESCE(sa.sales_count, 0) AS sales_count
          FROM public.stock s
          LEFT JOIN sales_agg sa ON LOWER(s.name) = sa.pname
         WHERE s.business_id = p_business_id
    ),
    grouped AS (
        SELECT
            COALESCE(NULLIF(TRIM(subcategory), ''), '#') AS subcategory,
            jsonb_agg(
                jsonb_build_object(
                    'id',          id,
                    'name',        name,
                    'category',    category,
                    'quantity',    quantity,
                    'price',       price,
                    'cost_price',  cost_price,
                    'image_url',   image_url,
                    'type',        type,
                    'unitsSold',   units_sold,
                    'revenue',     revenue,
                    'salesCount',  sales_count
                )
                ORDER BY name
            ) AS items,
            COUNT(*)                              AS items_count,
            COALESCE(SUM(quantity), 0)            AS total_qty,
            COALESCE(SUM(price * quantity), 0)    AS total_stock_value,
            COALESCE(SUM(units_sold), 0)          AS total_units_sold,
            COALESCE(SUM(revenue), 0)             AS total_revenue
          FROM items
         GROUP BY COALESCE(NULLIF(TRIM(subcategory), ''), '#')
    ),
    payload AS (
        SELECT jsonb_agg(
            jsonb_build_object(
                'subcategory', subcategory,
                'totals', jsonb_build_object(
                    'itemsCount',      items_count,
                    'totalQty',        total_qty,
                    'totalStockValue', total_stock_value,
                    'totalUnitsSold',  total_units_sold,
                    'totalRevenue',    total_revenue
                ),
                'items', items
            )
            ORDER BY subcategory
        ) AS arr
          FROM grouped
    )
    SELECT jsonb_build_object(
        'year',         p_year,
        'subcategories', COALESCE(arr, '[]'::jsonb)
    )
    INTO v_result
    FROM payload;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_grouped_subcategories"(uuid, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_loan_by_id_secure (
  p_id          uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT (row_to_json(l) - 'business_id') INTO v_result
    FROM public.loans l
    WHERE l.id = p_id
      AND l.business_id = p_business_id
    LIMIT 1;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_loan_by_id_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_loans_json_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            to_jsonb(l) - 'business_id'
            ORDER BY l.created_at DESC
        ),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.loans l
    WHERE l.business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_loans_json_secure"(uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_loans_secure (
  p_business_id uuid
)
  RETURNS SETOF public.loans
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    RETURN QUERY
    SELECT l.*
    FROM public.loans l
    WHERE l.business_id = p_business_id
    ORDER BY l.created_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_loans_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_marketplace_categories_secure()
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_agg(cat) INTO v_result
    FROM (
        SELECT DISTINCT LOWER(TRIM(s.category)) AS cat
        FROM public.stock s
        JOIN public.business_info b ON b.id = s.business_id
        WHERE b.storefront_enabled = true
          AND b.slug IS NOT NULL
          AND s.show_in_storefront = true
          AND s.quantity > 0
          AND s.category IS NOT NULL
          AND TRIM(s.category) <> ''
        ORDER BY 1
    ) categories;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_marketplace_feed_secure (
  p_limit integer DEFAULT 50
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', s.id,
            'name', s.name,
            'description', COALESCE(s.description, ''),
            'price', s.price,
            'category', COALESCE(s.category, ''),
            'image_url', COALESCE(s.image_url, ''),
            'is_featured', COALESCE(s.is_featured, false),
            'stock_quantity', s.quantity,
            'business_slug', b.slug,
            'business_name', b.name,
            'business_logo', COALESCE(b.logo_url, ''),
            'whatsapp_number', COALESCE(b.whatsapp_number, b.phone, ''),
            'currency', COALESCE(b.currency, 'XAF'),
            'address', COALESCE(b.address, '')
        )
    ) INTO v_result
    FROM (
        SELECT s.*
        FROM public.stock s
        JOIN public.business_info b ON b.id = s.business_id
        WHERE b.storefront_enabled = true
          AND b.slug IS NOT NULL
          AND s.show_in_storefront = true
          AND s.quantity > 0
        ORDER BY COALESCE(s.is_featured, false) DESC, s.updated_at DESC NULLS LAST, s.created_at DESC
        LIMIT p_limit
    ) s
    JOIN public.business_info b ON b.id = s.business_id;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_marketplace_stats_secure()
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_build_object(
        'total_stores', (
            SELECT COUNT(*) FROM public.business_info 
            WHERE storefront_enabled = true AND slug IS NOT NULL
        ),
        'total_products', (
            SELECT COUNT(*) FROM public.stock s
            JOIN public.business_info b ON b.id = s.business_id
            WHERE b.storefront_enabled = true 
              AND s.show_in_storefront = true 
              AND s.quantity > 0
        ),
        'total_countries', (
            SELECT COUNT(DISTINCT country) FROM public.business_info 
            WHERE storefront_enabled = true 
              AND country IS NOT NULL 
              AND country <> ''
        )
    ) INTO v_result;

    RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_my_storefront_products_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context in session';
    END IF;

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', p.id,
            'stock_id', p.stock_id,
            'name', p.name,
            'price', p.price,
            'category', p.category,
            'image_url', p.image_url,
            'is_featured', p.is_featured,
            'is_available', p.is_available
        )
    ) INTO v_result
    FROM public.storefront_products p
    WHERE p.business_id = p_business_id;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_my_storefront_settings_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context in session';
    END IF;

    SELECT jsonb_build_object(
        'name', name,
        'email', email,
        'phone', phone,
        'logo_url', logo_url,
        'storefront_enabled', COALESCE(storefront_enabled, false),
        'bio', COALESCE(bio, ''),
        'cover_url', COALESCE(cover_url, ''),
        'whatsapp_number', COALESCE(whatsapp_number, ''),
        'slug', COALESCE(slug, ''),
        'social_links', COALESCE(social_links, '{}'::jsonb),
        'currency', COALESCE(currency, 'XAF'),
        'language', COALESCE(language, 'en'),
        'meta_feed_token', meta_feed_token,
        -- 🚨 NEW:
        'country', COALESCE(country, 'CI'),
        'shipping_price', COALESCE(shipping_price, '1500.00')
    ) INTO v_result
    FROM public.business_info
    WHERE id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_my_storefront_settings_secure"(uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_notes_secure (
  p_user_id uuid
)
  RETURNS SETOF public.notes
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'USER_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.users u
        WHERE u.id = p_user_id
    ) THEN
        RAISE EXCEPTION 'USER_NOT_FOUND'
            USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    SELECT n.*
    FROM public.notes n
    WHERE n.user_id = p_user_id
    ORDER BY n.updated_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_notes_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_notification_secure (
  p_notification_id uuid,
  p_business_id     uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_notification public.notifications;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT * INTO v_notification
    FROM public.notifications
    WHERE id = p_notification_id
      AND business_id = p_business_id
    LIMIT 1;

    RETURN (row_to_json(v_notification) - 'business_id');
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_notification_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_notifications_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    result JSONB;
    tasks_json JSONB;
    reminders_json JSONB;
    stock_json JSONB;
    notif_json JSONB;
BEGIN
    -- 1. Get tasks (pending and in-progress)
    SELECT COALESCE(jsonb_agg(t), '[]'::jsonb)
    INTO tasks_json
    FROM (
        SELECT 
            id,
            'task' as type,
            title,
            description as message,
            due_date as date,
            status,
            created_at,
            assigned_to,
            business_id,
            'task' as notification_type,
            jsonb_build_object(
                'title', title,
                'description', description,
                'assigned_to', assigned_to,
                'due_date', due_date,
                'status', status
            ) as data
        FROM tasks
        WHERE business_id = p_business_id
        AND status != 'completed'
        ORDER BY created_at DESC
        LIMIT 50
    ) t;

    -- 2. Get reminders (pending)
    SELECT COALESCE(jsonb_agg(r), '[]'::jsonb)
    INTO reminders_json
    FROM (
        SELECT 
            id,
            'reminder' as type,
            title,
            message,
            date,
            status,
            created_at,
            business_id,
            'reminder' as notification_type,
            jsonb_build_object(
                'title', title,
                'message', message,
                'date', date,
                'status', status
            ) as data
        FROM reminders
        WHERE business_id = p_business_id
        AND status != 'completed'
        ORDER BY created_at DESC
        LIMIT 50
    ) r;

    -- 3. Get low stock items
    SELECT COALESCE(jsonb_agg(s), '[]'::jsonb)
    INTO stock_json
    FROM (
        SELECT 
            id,
            'low_stock' as type,
            name,
            quantity,
            image_url,
            'low_stock' as notification_type,
            jsonb_build_object(
                'id', id,
                'name', name,
                'quantity', quantity,
                'image_url', image_url
            ) as data
        FROM stock
        WHERE business_id = p_business_id
        AND quantity <= 3
        AND hasbeensold = true
        ORDER BY quantity ASC
        LIMIT 20
    ) s;

    -- 🔥 4. GET NOTIFICATIONS FROM NOTIFICATIONS TABLE (THIS WAS MISSING!)
    SELECT COALESCE(jsonb_agg(n), '[]'::jsonb)
    INTO notif_json
    FROM (
        SELECT 
            id,
            type,
            event,
            title,
            message,
            created_at as date,
            is_read as status,
            username,
            recipient_username,
            business_id,
            type as notification_type,
            COALESCE(data, '{}'::jsonb) as data,
            promoter_name,
            user_id,
            updated_at
        FROM notifications
        WHERE business_id = p_business_id
        -- Include all important notification types
        AND type IN (
            'daily_combined_report',
            'manager_promoted', 
            'manager-promoted',
            'outstanding_balances_reminder',
            'credit_sale_reminder',
            'loan_reminder',
            'task_reminder',
            'stock_alert'
        )
        -- Only get notifications from the last 30 days
        AND created_at >= NOW() - INTERVAL '30 days'
        ORDER BY created_at DESC
        LIMIT 100
    ) n;

    -- Combine all into one result
    result = jsonb_build_object(
        'tasks', tasks_json,
        'reminders', reminders_json,
        'low_stock', stock_json,
        'notifications', notif_json  -- 🔥 NOW INCLUDED!
    );

    RETURN result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_notifications_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_payment_intent_by_reference_secure (
  p_reference   text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_row jsonb;
BEGIN
    -- 🔒 HARD REQUIRE
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;
    IF p_reference IS NULL OR TRIM(p_reference) = '' THEN
        RAISE EXCEPTION 'reference is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT jsonb_build_object(
        'id', id,
        'reference', reference,
        'plan', plan,
        'interval', interval,
        'amount', amount,
        'status', status,
        'created_at', created_at,
        'completed_at', completed_at
    ) INTO v_row
    FROM public.payment_intents
    WHERE reference = p_reference
      AND business_id = p_business_id;   -- 🔒 tenant scope

    IF v_row IS NULL THEN
        RAISE EXCEPTION 'Payment intent not found' USING ERRCODE = 'P0002';
    END IF;

    RETURN v_row;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_payment_intent_by_reference_secure"(text, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_personal_loans_secure (
  p_business_id uuid
)
  RETURNS SETOF public.loans
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    RETURN QUERY
    SELECT l.*
    FROM public.loans l
    WHERE l.business_id = p_business_id
      AND l.loan_type = 'personal'
    ORDER BY l.created_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_personal_loans_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_product_public_secure (
  p_product_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    SELECT jsonb_build_object(
        'id', s.id,
        'name', s.name,
        'description', COALESCE(s.description, ''),
        'price', s.price,
        'category', COALESCE(s.category, ''),
        'image_url', COALESCE(s.image_url, ''),
        'is_featured', COALESCE(s.is_featured, false),
        'stock_quantity', s.quantity,
        'business_slug', b.slug,
        'business_name', b.name,
        'business_logo', COALESCE(b.logo_url, ''),
        'whatsapp_number', COALESCE(b.whatsapp_number, b.phone, ''),
        'currency', COALESCE(b.currency, 'XAF'),
        'address', COALESCE(b.address, '')
    ) INTO v_result
    FROM public.stock s
    JOIN public.business_info b ON b.id = s.business_id
    WHERE s.id = p_product_id
      AND s.show_in_storefront = true
      AND b.storefront_enabled = true
      AND b.slug IS NOT NULL;

    RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_product_type (
  p_product_id   uuid,
  p_product_name text,
  p_business_id  uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_type TEXT;
BEGIN
    -- Try by product_id first
    IF p_product_id IS NOT NULL THEN
        SELECT type INTO v_type
        FROM public.stock
        WHERE id = p_product_id
        AND business_id = p_business_id;
    END IF;
    
    -- If not found, try by product_name
    IF v_type IS NULL AND p_product_name IS NOT NULL THEN
        SELECT type INTO v_type
        FROM public.stock
        WHERE name ILIKE p_product_name
        AND business_id = p_business_id
        LIMIT 1;
    END IF;
    
    -- Default to 'product'
    RETURN COALESCE(v_type, 'product');
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_product_type"(uuid, text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_refunds_list_secure (
  p_business_id uuid,
  p_start_date  date,
  p_end_date    date
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', id,
            'original_sale_id', original_sale_id,
            'original_sale_date', original_sale_date,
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

REVOKE ALL ON FUNCTION "public"."get_refunds_list_secure"(uuid, date, date) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_reminders_secure (
  p_business_id uuid
)
  RETURNS SETOF public.reminders
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    RETURN QUERY
    SELECT * FROM public.reminders
    WHERE business_id = p_business_id
    ORDER BY created_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_reminders_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_sale_by_id_secure (
  p_id          text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF NULLIF(BTRIM(p_id), '') IS NULL THEN
        RAISE EXCEPTION 'SALE_ID_REQUIRED';
    END IF;

    SELECT to_jsonb(s) - 'business_id'
    INTO v_result
    FROM public.sales s
    WHERE s.business_id = p_business_id
      AND (s.id::text = p_id OR s.receipt_id = p_id)
    LIMIT 1;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_sale_by_id_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_sales_by_date_range_secure (
  p_business_id uuid,
  p_start_date  text,
  p_end_date    text
)
  RETURNS SETOF public.sales
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_start_date date;
    v_end_date date;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF p_start_date IS NULL OR p_end_date IS NULL THEN
        RAISE EXCEPTION 'DATE_RANGE_REQUIRED';
    END IF;

    BEGIN
        v_start_date := p_start_date::date;
        v_end_date := p_end_date::date;
    EXCEPTION WHEN OTHERS THEN
        RAISE EXCEPTION 'INVALID_DATE_RANGE';
    END;

    IF v_start_date > v_end_date THEN
        RAISE EXCEPTION 'START_DATE_AFTER_END_DATE';
    END IF;

    RETURN QUERY
    SELECT s.*
    FROM public.sales s
    WHERE s.business_id = p_business_id
      AND s.date_sold >= v_start_date
      AND s.date_sold < (v_end_date + 1)
    ORDER BY s.date_sold DESC, s.created_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_sales_by_date_range_secure"(uuid, text, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_sales_by_receipt_id_secure (
  p_receipt_id  text,
  p_business_id uuid
)
  RETURNS SETOF public.sales
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF NULLIF(BTRIM(p_receipt_id), '') IS NULL THEN
        RAISE EXCEPTION 'RECEIPT_ID_REQUIRED';
    END IF;

    RETURN QUERY
    SELECT s.*
    FROM public.sales s
    WHERE s.business_id = p_business_id
      AND s.receipt_id = p_receipt_id
    ORDER BY s.created_at ASC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_sales_by_receipt_id_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_stock_for_business (
  p_business_id uuid
)
  RETURNS SETOF public.stock
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
  -- 🔒 HARD REQUIRE
  IF p_business_id IS NULL THEN
    RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
  END IF;

  -- 🔒 No set_config — the WHERE clause is the only scope
  RETURN QUERY
  SELECT s.*
  FROM public.stock s
  WHERE s.business_id = p_business_id
  ORDER BY s.name ASC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_stock_for_business"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_stock_history_secure (
  p_business_id uuid,
  p_start_date  text DEFAULT NULL::text,
  p_end_date    text DEFAULT NULL::text
)
  RETURNS SETOF public.stock_history
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_start timestamptz;
    v_end timestamptz;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF (p_start_date IS NULL) <> (p_end_date IS NULL) THEN
        RAISE EXCEPTION 'BOTH_DATE_RANGE_VALUES_REQUIRED';
    END IF;

    IF p_start_date IS NOT NULL THEN
        BEGIN
            v_start := p_start_date::timestamptz;
            v_end := p_end_date::timestamptz;
        EXCEPTION WHEN OTHERS THEN
            RAISE EXCEPTION 'INVALID_TIMESTAMP_RANGE';
        END;

        IF v_start > v_end THEN
            RAISE EXCEPTION 'START_TIMESTAMP_AFTER_END_TIMESTAMP';
        END IF;

        RETURN QUERY
        SELECT h.*
        FROM public.stock_history h
        WHERE h.business_id = p_business_id
          AND h.timestamp >= v_start
          AND h.timestamp <= v_end
        ORDER BY h.timestamp DESC;
    ELSE
        RETURN QUERY
        SELECT h.*
        FROM public.stock_history h
        WHERE h.business_id = p_business_id
        ORDER BY h.timestamp DESC;
    END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_stock_history_secure"(uuid, text, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_storefront_by_slug (
  p_slug text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_business jsonb;
    v_products jsonb;
    v_business_id uuid;
BEGIN
    SELECT id, jsonb_build_object(
        'slug', slug,
        'name', name,
        'bio', bio,
        'logo_url', logo_url,
        'cover_url', cover_url,
        'whatsapp_number', whatsapp_number,
        'phone', phone,
        'email', email,
        'address', address,
        'social_links', social_links,
        'currency', COALESCE(currency, 'XAF'),
        'language', COALESCE(language, 'en')
    ) INTO v_business_id, v_business
    FROM public.business_info
    WHERE slug = p_slug
      AND storefront_enabled = true;

    IF v_business IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', s.id,
            'name', s.name,
            'description', COALESCE(s.description, ''),
            'price', s.price,
            'category', COALESCE(s.category, ''),
            'image_url', COALESCE(s.image_url, ''),
            'is_featured', COALESCE(s.is_featured, false),
            'stock_quantity', s.quantity
        ) ORDER BY COALESCE(s.is_featured, false) DESC, s.name ASC
    ) INTO v_products
    FROM public.stock s
    WHERE s.business_id = v_business_id
      AND s.show_in_storefront = true
      AND s.quantity > 0;

    RETURN jsonb_build_object(
        'business', v_business,
        'products', COALESCE(v_products, '[]'::jsonb)
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_subcategory_analytics (
  p_business_id uuid,
  p_subcategory text,
  p_year        integer
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_items    jsonb;
    v_sales    jsonb;
    v_history  jsonb;
    v_summary  jsonb;
    v_result   jsonb;
    v_y0       date;
    v_y1       date;
    v_ts0      timestamptz;
    v_ts1      timestamptz;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;
    IF p_subcategory IS NULL OR TRIM(p_subcategory) = '' THEN
        RAISE EXCEPTION 'SUBCATEGORY_REQUIRED';
    END IF;
    IF p_year IS NULL OR p_year < 2000 OR p_year > 2100 THEN
        RAISE EXCEPTION 'INVALID_YEAR';
    END IF;

    -- 🔒 REMOVED: PERFORM set_config('app.current_business_id', p_business_id::text, false);

    v_y0  := make_date(p_year,     1, 1);
    v_y1  := make_date(p_year + 1, 1, 1);
    v_ts0 := make_timestamptz(p_year,     1, 1, 0, 0, 0);
    v_ts1 := make_timestamptz(p_year + 1, 1, 1, 0, 0, 0);

    SELECT COALESCE(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
      INTO v_items
      FROM public.stock s
     WHERE s.business_id  = p_business_id
       AND s.subcategory  = p_subcategory;

    SELECT COALESCE(jsonb_agg(to_jsonb(sa)), '[]'::jsonb)
      INTO v_sales
      FROM public.sales sa
     WHERE sa.business_id = p_business_id
       AND sa.date_sold::date >= v_y0
       AND sa.date_sold::date <  v_y1
       AND EXISTS (
           SELECT 1
             FROM public.stock st
            WHERE st.business_id = p_business_id
              AND st.subcategory = p_subcategory
              AND LOWER(st.name) = LOWER(sa.product_name)
       );

    SELECT COALESCE(jsonb_agg(to_jsonb(sh)), '[]'::jsonb)
      INTO v_history
      FROM public.stock_history sh
     WHERE sh.business_id = p_business_id
       AND sh.timestamp  >= v_ts0
       AND sh.timestamp  <  v_ts1
       AND EXISTS (
           SELECT 1
             FROM public.stock st
            WHERE st.business_id = p_business_id
              AND st.subcategory = p_subcategory
              AND st.name        = sh.item_name
       );

    WITH items AS (
        SELECT id, name, quantity, price, cost_price
          FROM public.stock
         WHERE business_id = p_business_id
           AND subcategory = p_subcategory
    ),
    sales_agg AS (
        SELECT LOWER(sa.product_name)   AS pname,
               COUNT(*)                 AS sales_count,
               COALESCE(SUM(sa.quantity), 0)     AS units_sold,
               COALESCE(SUM(sa.total_amount), 0) AS revenue
          FROM public.sales sa
         WHERE sa.business_id = p_business_id
           AND sa.date_sold::date >= v_y0
           AND sa.date_sold::date <  v_y1
         GROUP BY LOWER(sa.product_name)
    ),
    metrics AS (
        SELECT
            i.id,
            i.name,
            i.quantity,
            i.price,
            i.cost_price,
            COALESCE(s.sales_count, 0) AS sales_count,
            COALESCE(s.units_sold,  0) AS units_sold,
            COALESCE(s.revenue,     0) AS revenue,
            COALESCE(s.units_sold, 0) * COALESCE(i.cost_price, 0) AS cogs,
            COALESCE(i.price, 0)      * COALESCE(i.quantity, 0) AS stock_retail_value,
            COALESCE(i.cost_price, 0) * COALESCE(i.quantity, 0) AS stock_cost_value
          FROM items i
          LEFT JOIN sales_agg s ON LOWER(i.name) = s.pname
    )
    SELECT jsonb_build_object(
        'itemsCount',           COUNT(*),
        'totalStockQty',        COALESCE(SUM(quantity), 0),
        'totalStockRetailVal',  COALESCE(SUM(stock_retail_value), 0),
        'totalStockCostVal',    COALESCE(SUM(stock_cost_value), 0),
        'totalSalesCount',      COALESCE(SUM(sales_count), 0),
        'totalUnitsSold',       COALESCE(SUM(units_sold), 0),
        'totalRevenue',         COALESCE(SUM(revenue), 0),
        'totalCOGS',            COALESCE(SUM(cogs), 0),
        'grossProfit',          COALESCE(SUM(revenue), 0) - COALESCE(SUM(cogs), 0),
        'profitMargin',         CASE
                                    WHEN COALESCE(SUM(revenue), 0) > 0
                                    THEN ROUND(
                                        ( (COALESCE(SUM(revenue),0) - COALESCE(SUM(cogs),0))
                                          / COALESCE(SUM(revenue),1) ) * 100,
                                        2)
                                    ELSE 0
                                END,
        'lowStockCount',        COUNT(*) FILTER (WHERE quantity < 3 AND quantity > 0),
        'outOfStockCount',      COUNT(*) FILTER (WHERE quantity = 0),
        'itemsWithNoSales',     COALESCE(
                                    jsonb_agg(name) FILTER (WHERE units_sold = 0 AND name IS NOT NULL),
                                    '[]'::jsonb
                                ),
        'bestSeller',           (SELECT jsonb_build_object(
                                            'name',       name,
                                            'unitsSold',  units_sold,
                                            'revenue',    revenue
                                        )
                                   FROM metrics
                                  WHERE units_sold > 0
                                  ORDER BY units_sold DESC, revenue DESC
                                  LIMIT 1),
        'worstSeller',          (SELECT jsonb_build_object(
                                            'name',       name,
                                            'unitsSold',  units_sold,
                                            'revenue',    revenue
                                        )
                                   FROM metrics
                                  WHERE units_sold > 0
                                  ORDER BY units_sold ASC, revenue ASC
                                  LIMIT 1),
        'topRevenue',           (SELECT jsonb_build_object(
                                            'name',       name,
                                            'revenue',    revenue
                                        )
                                   FROM metrics
                                  WHERE revenue > 0
                                  ORDER BY revenue DESC
                                  LIMIT 1),
        'perItem',              (SELECT COALESCE(jsonb_agg(jsonb_build_object(
                                            'id',           id,
                                            'name',         name,
                                            'quantity',     quantity,
                                            'price',        price,
                                            'cost_price',   cost_price,
                                            'salesCount',   sales_count,
                                            'unitsSold',    units_sold,
                                            'revenue',      revenue,
                                            'cogs',         cogs,
                                            'profit',       revenue - cogs
                                        )), '[]'::jsonb)
                                   FROM metrics)
    )
    INTO v_summary
    FROM metrics;

    v_result := jsonb_build_object(
        'subcategory', p_subcategory,
        'year',        p_year,
        'items',       v_items,
        'sales',       v_sales,
        'history',     v_history,
        'summary',     v_summary
    );

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_subcategory_analytics"(uuid, text, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_tasks_secure (
  p_business_id uuid
)
  RETURNS SETOF public.tasks
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    RETURN QUERY
    SELECT t.*
    FROM public.tasks t
    WHERE t.business_id = p_business_id
    ORDER BY t.created_at DESC;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_tasks_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_transaction_detail_secure (
  p_id          text,
  p_type        text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
    v_type text;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF NULLIF(BTRIM(p_id), '') IS NULL THEN
        RAISE EXCEPTION 'TRANSACTION_ID_REQUIRED';
    END IF;

    v_type := LOWER(BTRIM(COALESCE(p_type, '')));

    IF v_type IN ('sale', 'receipt') THEN
        SELECT to_jsonb(s) - 'business_id'
        INTO v_result
        FROM public.sales s
        WHERE s.business_id = p_business_id
          AND s.receipt_id = p_id
        LIMIT 1;

    ELSIF v_type = 'credit' THEN
        SELECT to_jsonb(c) - 'business_id'
        INTO v_result
        FROM public.credit_sales c
        WHERE c.business_id = p_business_id
          AND c.id::text = p_id
        LIMIT 1;

    ELSE
        RAISE EXCEPTION 'INVALID_TRANSACTION_TYPE';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_transaction_detail_secure"(text, text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_by_email_secure (
  p_email text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    SELECT row_to_json(u) INTO v_result FROM public.users u WHERE u.email = p_email LIMIT 1;
    RETURN v_result;
END; $function$;

REVOKE ALL ON FUNCTION "public"."get_user_by_email_secure"(text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_by_id_secure (
  p_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    SELECT row_to_json(u) INTO v_result FROM public.users u WHERE u.id = p_id LIMIT 1;
    RETURN v_result;
END; $function$;

REVOKE ALL ON FUNCTION "public"."get_user_by_id_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_by_singlebyourytid_secure (
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    result jsonb;
    v_user record;
BEGIN
    -- 🔒 HARD REQUIRE
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    SELECT
        u.id,
        u.username,
        u.email,
        u.full_name,
        u.role,
        u.created_at,
        u.updated_at,
        u.photo_url,
        u.phone,
        b.name as business_name,
        b.language as business_language,
        b.currency as business_currency
    INTO v_user
    FROM users u
    LEFT JOIN business_info b ON u.business_id = b.id
    WHERE u.id = p_user_id
      AND u.business_id = p_business_id;   -- 🔒 tenant scope

    IF v_user IS NULL THEN
        RAISE EXCEPTION 'User not found' USING ERRCODE = 'P0002';
    END IF;

    result := jsonb_build_object(
        'success', true,
        'user', jsonb_build_object(
            'id', v_user.id,
            'username', v_user.username,
            'email', v_user.email,
            'full_name', v_user.full_name,
            'role', v_user.role,
            'created_at', v_user.created_at,
            'updated_at', v_user.updated_at,
            'photo_url', v_user.photo_url,
            'phone', v_user.phone,
            'business_name', v_user.business_name,
            'business_language', v_user.business_language,
            'business_currency', v_user.business_currency
        )
    );

    -- 🔒 Tenant-scoped UPDATE
    UPDATE users SET last_login = NOW()
    WHERE id = p_user_id
      AND business_id = p_business_id;

    RETURN result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_by_singlebyourytid_secure"(uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_by_username_secure (
  p_username text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    SELECT row_to_json(u) INTO v_result FROM public.users u WHERE u.username = p_username LIMIT 1;
    RETURN v_result;
END; $function$;

REVOKE ALL ON FUNCTION "public"."get_user_by_username_secure"(text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_feedback_for_dashboard (
  p_limit  integer DEFAULT 5000,
  p_offset integer DEFAULT 0
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_rows jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(to_jsonb(f)), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT *
        FROM public.user_feedback
        ORDER BY created_at DESC
        LIMIT p_limit
        OFFSET p_offset
    ) f;

    RETURN v_rows;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_feedback_for_dashboard"(integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_profile_secure (
  p_username    text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_user jsonb;
    v_sales_count integer;
    v_history_count integer;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_username IS NULL OR BTRIM(p_username) = '' THEN
        RAISE EXCEPTION 'Username is required'
            USING ERRCODE = '22023';
    END IF;

    SELECT jsonb_build_object(
        'id', u.id,
        'username', u.username,
        'full_name', u.full_name,
        'first_name', u.first_name,
        'surname', u.surname,
        'role', u.role,
        'email', u.email,
        'phone', u.phone,
        'address', u.address,
        'photo_url', u.photo_url,
        'created_at', u.created_at
    )
    INTO v_user
    FROM public.users u
    WHERE u.username = p_username
      AND u.business_id = p_business_id
      AND u.role IN ('sales', 'manager')
    LIMIT 1;

    IF v_user IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT COUNT(*)::integer
    INTO v_sales_count
    FROM public.sales s
    WHERE s.username = p_username
      AND s.business_id = p_business_id;

    SELECT COUNT(*)::integer
    INTO v_history_count
    FROM public.stock_history h
    WHERE h.username = p_username
      AND h.business_id = p_business_id;

    RETURN jsonb_build_object(
        'user', v_user,
        'sales_count', v_sales_count,
        'history_count', v_history_count
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_profile_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_profile_secure_v2 (
  p_session_token text,
  p_username      text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_business_id uuid;
    v_user public.users;
    v_sales_count int;
    v_history_count int;
BEGIN
    -- Resolve session → business_id (session must be valid + not revoked + not expired)
    SELECT business_id INTO v_business_id
    FROM public.user_sessions
    WHERE token = encode(digest(p_session_token, 'sha256'), 'hex')
      AND revoked_at IS NULL
      AND expires_at > now()
    LIMIT 1;

    IF v_business_id IS NULL THEN
        RAISE EXCEPTION 'Invalid or expired session' USING ERRCODE = '28000';
    END IF;

    -- Scope the lookup to THIS business (username may not be unique across businesses)
    SELECT * INTO v_user
    FROM public.users
    WHERE username = p_username
      AND business_id = v_business_id
      AND role IN ('sales', 'manager')
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    -- Stats scoped to the session's business (not the user's business — same thing,
    -- but explicit and uses the session-derived id so a user can't be looked up cross-tenant)
    SELECT COUNT(*) INTO v_sales_count
    FROM public.sales
    WHERE username = p_username
      AND business_id = v_business_id;

    SELECT COUNT(*) INTO v_history_count
    FROM public.stock_history
    WHERE username = p_username
      AND business_id = v_business_id;

    -- Scrub: only return display fields, never password / security_questions / google_sub
    RETURN jsonb_build_object(
        'user', jsonb_build_object(
            'id', v_user.id,
            'username', v_user.username,
            'role', v_user.role,
            'full_name', v_user.full_name,
            'photo_url', v_user.photo_url,
            'photo', v_user.photo,
            'is_owner', v_user.is_owner
        ),
        'sales_count', v_sales_count,
        'history_count', v_history_count
    );
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_profile_secure_v2"(text, text) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_secure (
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'User ID is required'
            USING ERRCODE = '22004';
    END IF;

    SELECT jsonb_build_object(
        'id', u.id,
        'username', u.username,
        'full_name', u.full_name,
        'first_name', u.first_name,
        'surname', u.surname,
        'role', u.role,
        'email', u.email,
        'phone', u.phone,
        'address', u.address,
        'is_owner', u.is_owner,
        'photo_url', u.photo_url,
        'permissions', u.permissions,
        'created_at', u.created_at
    )
    INTO v_result
    FROM public.users u
    WHERE u.id = p_user_id
      AND u.business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_setups_for_dashboard (
  p_limit  integer DEFAULT 5000,
  p_offset integer DEFAULT 0
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_rows jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(to_jsonb(s)), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT *
        FROM public.user_setups
        ORDER BY created_at DESC
        LIMIT p_limit
        OFFSET p_offset
    ) s;

    RETURN v_rows;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_setups_for_dashboard"(integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_user_updates_for_dashboard (
  p_limit  integer DEFAULT 5000,
  p_offset integer DEFAULT 0
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_rows jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(to_jsonb(u)), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT *
        FROM public.userupdate
        ORDER BY created_at DESC
        LIMIT p_limit
        OFFSET p_offset
    ) u;

    RETURN v_rows;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_user_updates_for_dashboard"(integer, integer) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_users_by_role_secure (
  p_business_id uuid,
  p_role        text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    -- 1. Reject missing business ID
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    -- 2. Return only users belonging to the specified business
    IF p_role = 'all_admins' THEN

        SELECT jsonb_agg(
            jsonb_build_object(
                'id', id,
                'username', username,
                'full_name', full_name,
                'first_name', first_name,
                'surname', surname,
                'role', role,
                'email', email,
                'phone', phone,
                'is_owner', is_owner,
                'photo_url', photo_url,
                'permissions', permissions,
                'created_at', created_at
            )
            ORDER BY username ASC
        )
        INTO v_result
        FROM public.users
        WHERE role = 'administrator'
          AND business_id = p_business_id;

    ELSIF p_role = 'sales_managers' THEN

        SELECT jsonb_agg(
            jsonb_build_object(
                'id', id,
                'username', username,
                'full_name', full_name,
                'first_name', first_name,
                'surname', surname,
                'role', role,
                'email', email,
                'phone', phone,
                'is_owner', is_owner,
                'photo_url', photo_url,
                'permissions', permissions,
                'created_at', created_at
            )
            ORDER BY username ASC
        )
        INTO v_result
        FROM public.users
        WHERE role IN ('sales', 'manager')
          AND business_id = p_business_id;

    ELSE

        SELECT jsonb_agg(
            jsonb_build_object(
                'id', id,
                'username', username,
                'full_name', full_name,
                'first_name', first_name,
                'surname', surname,
                'role', role,
                'email', email,
                'phone', phone,
                'is_owner', is_owner,
                'photo_url', photo_url,
                'permissions', permissions,
                'created_at', created_at
            )
            ORDER BY username ASC
        )
        INTO v_result
        FROM public.users
        WHERE role = p_role
          AND business_id = p_business_id;

    END IF;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_users_by_role_secure"(uuid, text) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.get_users_for_business_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', id,
                'username', username,
                'full_name', full_name,
                'first_name', first_name,
                'surname', surname,
                'role', role,
                'email', email,
                'phone', phone,
                'address', address,
                'is_owner', is_owner,
                'photo_url', photo_url,
                'permissions', permissions,
                'created_at', created_at
            )
            ORDER BY username ASC
        ),
        '[]'::jsonb
    )
    INTO v_result
    FROM public.users
    WHERE business_id = p_business_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."get_users_for_business_secure"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_business_info_secure (
  p_record      jsonb DEFAULT '{}'::jsonb,
  p_business_id uuid  DEFAULT NULL::uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_new_id uuid;
    v_result jsonb;
BEGIN
    -- Create the business (id auto-generated, client can't inject)
    INSERT INTO public.business_info (
        name, address, phone, email, currency, language,
        setup_completed, license_status
    ) VALUES (
        p_record->>'name',
        p_record->>'address',
        p_record->>'phone',
        p_record->>'email',
        COALESCE(p_record->>'currency', 'XAF'),
        COALESCE(p_record->>'language', 'en'),
        COALESCE((p_record->>'setup_completed')::boolean, false),
        COALESCE(p_record->>'license_status', 'trial')
    )
    RETURNING id INTO v_new_id;

    -- Return safe columns only (no id)
    SELECT jsonb_build_object(
        'name', name,
        'address', address,
        'phone', phone,
        'email', email,
        'currency', currency,
        'language', language,
        'setup_completed', setup_completed,
        'license_status', license_status
        -- ❌ NO 'id'
    ) INTO v_result
    FROM public.business_info
    WHERE id = v_new_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_business_info_secure"(jsonb, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_credit_sale_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_token  text;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    v_token := substr(md5(random()::text || clock_timestamp()::text), 1, 16);

    INSERT INTO public.credit_sales (
        product_name, type, quantity, price, total_amount, payment_type,
        date_sold, customer_name, receipt_id, credit_balance, advance_payment,
        user_id, business_id, username, public_token, created_at
    ) VALUES (
        p_record->>'product_name', COALESCE(p_record->>'type', 'product'),
        COALESCE((p_record->>'quantity')::numeric, 1), COALESCE((p_record->>'price')::numeric, 0),
        COALESCE((p_record->>'total_amount')::numeric, 0), COALESCE(p_record->>'payment_type', 'Credit'),
        COALESCE((p_record->>'date_sold')::date, CURRENT_DATE), p_record->>'customer_name',
        p_record->>'receipt_id', COALESCE((p_record->>'credit_balance')::numeric, 0),
        COALESCE((p_record->>'advance_payment')::numeric, 0),
        p_user_id, p_business_id, COALESCE(p_record->>'username', 'Unknown'),
        v_token,
        NOW()
    ) RETURNING row_to_json(public.credit_sales.*) INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_credit_sale_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_customer_receipt_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_token  text;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    v_token := substr(md5(random()::text || clock_timestamp()::text), 1, 16);

    INSERT INTO public.customer_receipts (
        receipt_id, date, customer_name, cashier, customer_phone, items,
        amount_paid, balance_due, advance_payment_amount, advance_payment_date,
        payment_type_display, source, user_id, business_id, public_token, created_at
    ) VALUES (
        p_record->>'receipt_id', COALESCE((p_record->>'date')::date, CURRENT_DATE),
        p_record->>'customer_name', p_record->>'cashier', p_record->>'customer_phone',
        COALESCE((p_record->'items')::jsonb, '[]'::jsonb),
        COALESCE((p_record->>'amount_paid')::numeric, 0), COALESCE((p_record->>'balance_due')::numeric, 0),
        COALESCE((p_record->>'advance_payment_amount')::numeric, 0), (p_record->>'advance_payment_date')::date,
        COALESCE(p_record->>'payment_type_display', 'Cash'), COALESCE(p_record->>'source', 'custom'),
        p_user_id, p_business_id,
        v_token,
        NOW()
    ) RETURNING row_to_json(public.customer_receipts.*) INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_customer_receipt_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_expense_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    INSERT INTO public.expenses (description, amount, date, category, notes, type, loan_id, user_id, business_id, username, created_at)
    VALUES (
        p_record->>'description', COALESCE((p_record->>'amount')::numeric, 0),
        COALESCE((p_record->>'date')::date, CURRENT_DATE), COALESCE(p_record->>'category', 'general'),
        p_record->>'notes', p_record->>'type', (p_record->>'loan_id')::uuid,
        p_user_id, p_business_id, COALESCE(p_record->>'username', 'Unknown'), NOW()
    ) RETURNING row_to_json(public.expenses.*) INTO v_result;
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_expense_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_loan_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    INSERT INTO public.loans (borrower, borrower_contact, loan_type, amount, interest_rate, issue_date, due_date, purpose, status, repayments, user_id, business_id, created_by, created_at)
    VALUES (
        p_record->>'borrower', p_record->>'borrower_contact', COALESCE(p_record->>'loan_type', 'personal'),
        COALESCE((p_record->>'amount')::numeric, 0), COALESCE((p_record->>'interest_rate')::numeric, 0),
        COALESCE((p_record->>'issue_date')::date, CURRENT_DATE), (p_record->>'due_date')::date,
        p_record->>'purpose', COALESCE(p_record->>'status', 'Active'), COALESCE((p_record->>'repayments')::jsonb, '[]'::jsonb),
        p_user_id, p_business_id, COALESCE(p_record->>'created_by', 'Unknown'), NOW()
    ) RETURNING row_to_json(public.loans.*) INTO v_result;
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_loan_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_notification_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    INSERT INTO public.notifications (
        type, event, username, promoter_name, message, recipient_username,
        is_read, user_id, business_id, created_at
    ) VALUES (
        p_record->>'type', p_record->>'event', p_record->>'username',
        p_record->>'promoter_name', p_record->>'message',
        COALESCE(p_record->>'recipient_username', 'all'),
        COALESCE((p_record->>'is_read')::boolean, false),
        p_user_id, p_business_id, NOW()
    ) RETURNING row_to_json(public.notifications.*) INTO v_result;
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_notification_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_refund_secure (
  p_record      jsonb,
  p_user_id     uuid,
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

    -- DEBUG LOGS
    RAISE NOTICE 'Step 1: p_record = %', p_record;
    RAISE NOTICE 'Step 2: p_user_id = %, p_business_id = %', p_user_id, p_business_id;

    v_original_sale_id := NULLIF(p_record->>'original_sale_id', '')::uuid;
    v_qty := COALESCE((p_record->>'quantity')::numeric, 0);
    v_price := COALESCE((p_record->>'price')::numeric, 0);
    v_reason := p_record->>'refund_reason';
    v_product_name := p_record->>'product_name';
    v_is_exchange := COALESCE((p_record->>'payment_type') = 'Exchange', false);

    RAISE NOTICE 'Step 3: original_sale_id = %, qty = %, price = %', v_original_sale_id, v_qty, v_price;

    IF v_original_sale_id IS NULL THEN
        RAISE EXCEPTION 'original_sale_id is required (got: %)', p_record->>'original_sale_id';
    END IF;

    SELECT * INTO v_orig_sale FROM public.sales
    WHERE id = v_original_sale_id
      AND business_id = p_business_id;

    IF v_orig_sale.id IS NULL THEN
        RAISE EXCEPTION 'Original sale not found: id = %, business_id = %', v_original_sale_id, p_business_id;
    END IF;

    RAISE NOTICE 'Step 4: Found sale: product = %, qty = %', v_orig_sale.product_name, v_orig_sale.quantity;

    SELECT COALESCE(SUM(quantity), 0) INTO v_total_refunded
    FROM public.refunds
    WHERE original_sale_id = v_original_sale_id;

    RAISE NOTICE 'Step 5: Total refunded so far = %', v_total_refunded;

    IF v_total_refunded + v_qty > v_orig_sale.quantity THEN
        RAISE EXCEPTION 'Total refunded (%) exceeds sold (%)',
            v_total_refunded + v_qty, v_orig_sale.quantity;
    END IF;

    v_sale_date := v_orig_sale.date_sold;
    v_token := substr(md5(random()::text || clock_timestamp()::text), 1, 16);
    v_refund_id := gen_random_uuid();

    RAISE NOTICE 'Step 6: Inserting into refunds...';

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

    RAISE NOTICE 'Step 7: Updating original sale...';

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

    RAISE NOTICE 'Step 8: Success! Refund ID = %', v_refund_id;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_refund_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_reminder_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    INSERT INTO public.reminders (title, message, type, date, time, status, is_active, username, created_by, user_id, business_id, created_at)
    VALUES (
        p_record->>'title', p_record->>'message', COALESCE(p_record->>'type', 'once'),
        (p_record->>'date')::date, COALESCE(p_record->>'time', '09:00'), COALESCE(p_record->>'status', 'active'),
        COALESCE((p_record->>'is_active')::boolean, true), COALESCE(p_record->>'username', 'Unknown'),
        COALESCE(p_record->>'created_by', 'Unknown'), p_user_id, p_business_id, NOW()
    ) RETURNING row_to_json(public.reminders.*) INTO v_result;
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_reminder_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_sale_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_id     uuid;
    v_token  text;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id',     p_user_id::text,     false);

    v_id := COALESCE(NULLIF(p_record->>'id', '')::uuid, gen_random_uuid());

    v_token := substr(md5(random()::text || clock_timestamp()::text), 1, 16);

    INSERT INTO public.sales (
        id, product_name, type, quantity, price, tax_rate, tax_amount,
        total_amount, amount_paid, credit_balance, payment_type, date_sold,
        customer_name, customer_phone, mobile_money_type, hybrid_breakdown,
        advance_payment, advance_payment_date, credit_status, receipt_id,
        product_id, username, user_id, business_id, public_token, created_at
    ) VALUES (
        v_id, p_record->>'product_name', COALESCE(NULLIF(p_record->>'type', ''), 'product'),
        COALESCE(ROUND((p_record->>'quantity')::numeric), 1)::integer,
        COALESCE((p_record->>'price')::numeric, 0), COALESCE((p_record->>'tax_rate')::numeric, 0),
        COALESCE((p_record->>'tax_amount')::numeric, 0), COALESCE((p_record->>'total_amount')::numeric, 0),
        COALESCE((p_record->>'amount_paid')::numeric, 0), COALESCE((p_record->>'credit_balance')::numeric, 0),
        COALESCE(NULLIF(p_record->>'payment_type', ''), 'Cash'),
        COALESCE(NULLIF(p_record->>'date_sold', '')::date, CURRENT_DATE),
        COALESCE(p_record->>'customer_name', ''), COALESCE(p_record->>'customer_phone', ''),
        COALESCE(p_record->>'mobile_money_type', ''), COALESCE(p_record->'hybrid_breakdown', '{}'::jsonb),
        COALESCE((p_record->>'advance_payment')::numeric, 0),
        NULLIF(p_record->>'advance_payment_date', '')::date,
        NULLIF(p_record->>'credit_status', ''),
        p_record->>'receipt_id', NULLIF(p_record->>'product_id', '')::uuid,
        COALESCE(p_record->>'username', ''), p_user_id, p_business_id,
        v_token,
        COALESCE(NULLIF(p_record->>'created_at', '')::timestamptz, NOW())
    )
    RETURNING row_to_json(public.sales.*) INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_sale_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_sales_bulk_secure (
  p_records     jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    WITH forced_data AS (
        SELECT
            r->>'product_name' AS product_name,
            COALESCE(r->>'type', 'product') AS type,
            COALESCE((r->>'quantity')::numeric, 1) AS quantity,
            COALESCE((r->>'price')::numeric, 0) AS price,
            COALESCE((r->>'total_amount')::numeric, 0) AS total_amount,
            COALESCE(r->>'payment_type', 'Cash') AS payment_type,
            COALESCE((r->>'date_sold')::date, CURRENT_DATE) AS date_sold,
            r->>'customer_name' AS customer_name,
            r->>'receipt_id' AS receipt_id,
            p_user_id AS user_id,
            p_business_id AS business_id,
            substr(md5(random()::text || clock_timestamp()::text), 1, 16) AS public_token
        FROM jsonb_array_elements(p_records) r
    )
    INSERT INTO public.sales (
        product_name, type, quantity, price, total_amount, payment_type,
        date_sold, customer_name, receipt_id, user_id, business_id, public_token, created_at
    )
    SELECT *, NOW() FROM forced_data
    RETURNING jsonb_agg(row_to_json(public.sales.*)) INTO v_result;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_sales_bulk_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_stock_history_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result         jsonb;
    v_qty_raw        text;
    v_quantity_change numeric := 0;
BEGIN
    -- Guards
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    -- Session context (RLS / triggers)
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id',     p_user_id::text,     false);

    -- Safe numeric parse
    -- Accepts: "+3", "-2", "3.5", "3"
    -- Defaults to 0 for: NULL, "", "N/A", "abc", anything non-numeric
    v_qty_raw := NULLIF(TRIM(COALESCE(p_record->>'quantity_change', '')), '');

    IF v_qty_raw IS NOT NULL AND v_qty_raw ~ '^[+-]?[0-9]+(\.[0-9]+)?$' THEN
        v_quantity_change := v_qty_raw::numeric;
    ELSE
        v_quantity_change := 0;
    END IF;

    -- Atomic insert
    WITH inserted AS (
        INSERT INTO public.stock_history (
            item_name,
            action,
            quantity_change,
            username,
            user_id,
            business_id,
            timestamp
        )
        VALUES (
            COALESCE(p_record->>'item_name', 'Unknown'),
            COALESCE(p_record->>'action',    'No action'),
            v_quantity_change,
            COALESCE(p_record->>'username',  'Unknown'),
            p_user_id,
            p_business_id,
            COALESCE(NULLIF(p_record->>'timestamp','')::timestamptz, NOW())
        )
        RETURNING *
    )
    SELECT to_jsonb(inserted) INTO v_result FROM inserted;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_stock_history_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_stock_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result        jsonb;
    v_barcode       text;
    v_existing_name text;
BEGIN
    -- Session context
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id',     p_user_id::text,     false);

    -- Guard: never proceed without a business
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    -- Normalise barcode: '' or whitespace -> NULL
    v_barcode := NULLIF(TRIM(COALESCE(p_record->>'barcode', '')), '');

    ------------------------------------------------------------------
    -- BARCODE DUPLICATE CHECK — SCOPED TO p_business_id ONLY.
    -- Different businesses may share the same barcode.
    ------------------------------------------------------------------
    IF v_barcode IS NOT NULL THEN
        SELECT s.name
          INTO v_existing_name
          FROM public.stock AS s
         WHERE s.business_id = p_business_id           -- SAME BUSINESS ONLY
           AND s.barcode IS NOT NULL
           AND TRIM(s.barcode) <> ''
           AND (
                TRIM(s.barcode) = v_barcode
                OR (
                    TRIM(LEADING '0' FROM s.barcode) = TRIM(LEADING '0' FROM v_barcode)
                    AND TRIM(LEADING '0' FROM v_barcode) <> ''
                )
           )
         LIMIT 1;

        IF v_existing_name IS NOT NULL THEN
            RAISE EXCEPTION 'BARCODE_EXISTS_DB:%', v_existing_name;
        END IF;
    END IF;

    -- Atomic insert
    WITH inserted AS (
        INSERT INTO public.stock (
            id, name, type, quantity, price, cost_price,
            barcode, image_url, category, subcategory, tax_rate,
            hasbeensold, username, date_added,
            user_id, business_id, created_at, updated_at
        )
        VALUES (
            COALESCE(NULLIF(p_record->>'id', '')::uuid, gen_random_uuid()),
            p_record->>'name',
            COALESCE(NULLIF(p_record->>'type', ''), 'product'),
            COALESCE(NULLIF(p_record->>'quantity',   '')::numeric, 0),
            NULLIF(p_record->>'price',      '')::numeric,
            NULLIF(p_record->>'cost_price', '')::numeric,
            v_barcode,
            NULLIF(p_record->>'image_url',   ''),
            NULLIF(p_record->>'category',    ''),
            NULLIF(p_record->>'subcategory', ''),
            COALESCE(NULLIF(p_record->>'tax_rate', '')::numeric, 0),
            COALESCE(NULLIF(p_record->>'hasbeensold', '')::boolean, false),
            NULLIF(p_record->>'username', ''),
            COALESCE(NULLIF(p_record->>'date_added', '')::timestamptz, NOW()),
            p_user_id,
            p_business_id,
            COALESCE(NULLIF(p_record->>'created_at', '')::timestamptz, NOW()),
            COALESCE(NULLIF(p_record->>'updated_at', '')::timestamptz, NOW())
        )
        RETURNING *
    )
    SELECT to_jsonb(inserted) INTO v_result FROM inserted;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_stock_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.insert_task_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE v_result jsonb;
BEGIN
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
    PERFORM set_config('app.current_user_id', p_user_id::text, false);

    INSERT INTO public.tasks (title, description, assigned_to, created_by, due_date, status, is_announcement, is_active, user_id, business_id, created_at)
    VALUES (
        p_record->>'title', p_record->>'description', COALESCE(p_record->>'assigned_to', 'all'),
        COALESCE(p_record->>'created_by', 'Unknown'), (p_record->>'due_date')::date,
        COALESCE(p_record->>'status', 'pending'), COALESCE((p_record->>'is_announcement')::boolean, false),
        COALESCE((p_record->>'is_active')::boolean, true), p_user_id, p_business_id, NOW()
    ) RETURNING row_to_json(public.tasks.*) INTO v_result;
    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."insert_task_secure"(jsonb, uuid, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.log_session_revoke()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
  v_app   text;
  v_addr  inet;
  v_user  text;
BEGIN
  -- Best-effort caller context. pg_stat_activity may not have a row for
  -- this backend under some poolers; do not let that break the revoke.
  SELECT application_name, client_addr, usename
    INTO v_app, v_addr, v_user
    FROM pg_stat_activity
   WHERE pid = pg_backend_pid();

  INSERT INTO public.session_revoke_log (
    session_id, user_id, business_id, revoked_at,
    db_user, application_name, client_addr, backend_pid, txid
  ) VALUES (
    -- user_sessions PK is `token` (text hash). Log only a short prefix so
    -- the log cannot be replayed as a bearer credential.
    left(NEW.token, 12),
    NEW.user_id,
    NEW.business_id,
    NEW.revoked_at,
    v_user,
    v_app,
    v_addr,
    pg_backend_pid(),
    txid_current()
  );

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."log_session_revoke"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.logout_all_sessions_secure (
  p_token       text,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    PERFORM public.assert_session(p_token, p_business_id);
    DELETE FROM public.sessions WHERE business_id = p_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."logout_all_sessions_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.mark_notification_read_secure (
  p_notification_id uuid,
  p_business_id     uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_notification_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'Notification ID and business ID are required';
    END IF;

    UPDATE public.notifications
    SET
        is_read = true,
        updated_at = NOW()
    WHERE id = p_notification_id
      AND business_id = p_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."mark_notification_read_secure"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.process_supermarket_checkout (
  p_sales           jsonb,
  p_stock_updates   jsonb,
  p_history_inserts jsonb,
  p_business_id     uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_sale jsonb;
BEGIN
    -- 🔒 HARD REQUIRE
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
    END IF;

    -- 1. Loop sales, force business_id + token onto every row
    IF p_sales IS NOT NULL AND jsonb_array_length(p_sales) > 0 THEN
        FOR v_sale IN SELECT * FROM jsonb_array_elements(p_sales)
        LOOP
            v_sale := jsonb_set(v_sale, '{public_token}',
                to_jsonb(substr(md5(random()::text || clock_timestamp()::text), 1, 16)));
            v_sale := jsonb_set(v_sale, '{business_id}', to_jsonb(p_business_id));

            INSERT INTO public.sales
            SELECT * FROM jsonb_populate_record(null::public.sales, v_sale);
        END LOOP;
    END IF;

    -- 2. Batch update stock — 🔒 TENANT-SCOPED now
    IF p_stock_updates IS NOT NULL AND jsonb_array_length(p_stock_updates) > 0 THEN
        UPDATE public.stock AS s
        SET
            quantity = u.quantity,
            hasbeensold = u.hasbeensold,
            updated_at = u.updated_at
        FROM jsonb_to_recordset(p_stock_updates) AS u(
            id uuid,
            quantity numeric,
            hasbeensold boolean,
            updated_at timestamp
        )
        WHERE s.id = u.id
          AND s.business_id = p_business_id;   -- 🔒 tenant scope
    END IF;

    -- 3. Batch insert history — force business_id onto every row
    IF p_history_inserts IS NOT NULL AND jsonb_array_length(p_history_inserts) > 0 THEN
        INSERT INTO public.stock_history
        SELECT *
        FROM jsonb_populate_recordset(
            null::public.stock_history,
            (
                SELECT jsonb_agg(
                    jsonb_set(elem, '{business_id}', to_jsonb(p_business_id))
                )
                FROM jsonb_array_elements(p_history_inserts) AS elem
            )
        );
    END IF;

    RETURN jsonb_build_object('success', true, 'message', 'Checkout processed successfully');
END;
$function$;

REVOKE ALL ON FUNCTION "public"."process_supermarket_checkout"(jsonb, jsonb, jsonb, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.regenerate_meta_feed_token_secure (
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_new_token text;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context in session';
    END IF;

    -- 🚨 Use md5() + random() — no pgcrypto needed
    -- Produces a 32-char lowercase hex string
    v_new_token := md5(
        random()::text || 
        clock_timestamp()::text || 
        p_business_id::text ||
        now()::text
    );

    UPDATE public.business_info
    SET meta_feed_token = v_new_token,
        updated_at = NOW()
    WHERE id = p_business_id
    RETURNING jsonb_build_object(
        'meta_feed_token', meta_feed_token,
        'business_slug', slug
    ) INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Business not found';
    END IF;

    RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.rls_auto_enable()
  RETURNS event_trigger
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog'
  AS $function$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."rls_auto_enable"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.search_customer_suggestions_secure (
  p_search_term text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$DECLARE
    v_suggestions jsonb;
BEGIN
    -- Required tenant identifier
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required';
    END IF;

    -- Validate search input
    IF p_search_term IS NULL OR LENGTH(TRIM(p_search_term)) = 0 THEN
        RETURN '[]'::jsonb;
    END IF;

    IF LENGTH(p_search_term) > 100 THEN
        RAISE EXCEPTION 'Search term is too long';
    END IF;


    -- Collect suggestions from the three existing sources
    SELECT COALESCE(
        jsonb_agg(to_jsonb(subq)),
        '[]'::jsonb
    )
    INTO v_suggestions
    FROM (
        SELECT
            combined.name,
            MAX(combined.phone) AS phone
        FROM (
            SELECT
                s.customer_name AS name,
                s.customer_phone AS phone
            FROM public.sales AS s
            WHERE s.business_id = p_business_id
              AND s.customer_name ILIKE p_search_term

            UNION ALL

            SELECT
                cs.customer_name AS name,
                cs.customer_phone AS phone
            FROM public.credit_sales AS cs
            WHERE cs.business_id = p_business_id
              AND cs.customer_name ILIKE p_search_term

            UNION ALL

            SELECT
                c.name,
                c.phone
            FROM public.customers AS c
            WHERE c.business_id = p_business_id
              AND c.name ILIKE p_search_term
        ) AS combined

        WHERE combined.name IS NOT NULL
          AND TRIM(combined.name) <> ''
          AND TRIM(combined.name) <> 'Tapez le nom du client'

        GROUP BY combined.name
        ORDER BY combined.name ASC
        LIMIT 10
    ) AS subq;

    RETURN v_suggestions;
END;$function$;

REVOKE ALL ON FUNCTION "public"."search_customer_suggestions_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.search_customers_secure (
  p_search_term text,
  p_business_id uuid
)
  RETURNS SETOF public.customers
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$BEGIN
    -- Required tenant identifier
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required';
    END IF;

    -- Validate search input
    IF p_search_term IS NULL OR LENGTH(TRIM(p_search_term)) = 0 THEN
        RETURN;
    END IF;

    IF LENGTH(p_search_term) > 100 THEN
        RAISE EXCEPTION 'Search term is too long';
    END IF;

   

    -- Explicit tenant filtering
    RETURN QUERY
    SELECT c.*
    FROM public.customers AS c
    WHERE c.business_id = p_business_id
      AND (
          c.name ILIKE p_search_term
          OR c.phone ILIKE p_search_term
      )
    ORDER BY c.name ASC
    LIMIT 50;

END;$function$;

REVOKE ALL ON FUNCTION "public"."search_customers_secure"(text, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.search_marketplace_products_secure (
  p_query    text    DEFAULT ''::text,
  p_category text    DEFAULT ''::text,
  p_limit    integer DEFAULT 50
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_query text;
    v_category text;
BEGIN
    v_query := '%' || LOWER(TRIM(COALESCE(p_query, ''))) || '%';
    v_category := NULLIF(LOWER(TRIM(COALESCE(p_category, ''))), '');

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', s.id,
            'name', s.name,
            'description', COALESCE(s.description, ''),
            'price', s.price,
            'category', COALESCE(s.category, ''),
            'image_url', COALESCE(s.image_url, ''),
            'is_featured', COALESCE(s.is_featured, false),
            'stock_quantity', s.quantity,
            'business_slug', b.slug,
            'business_name', b.name,
            'business_logo', COALESCE(b.logo_url, ''),
            'whatsapp_number', COALESCE(b.whatsapp_number, b.phone, ''),
            'currency', COALESCE(b.currency, 'XAF'),
            'address', COALESCE(b.address, '')
        )
    ) INTO v_result
    FROM (
        SELECT s.*
        FROM public.stock s
        JOIN public.business_info b ON b.id = s.business_id
        WHERE b.storefront_enabled = true
          AND b.slug IS NOT NULL
          AND s.show_in_storefront = true
          AND s.quantity > 0
          AND (
            v_query = '%%'
            OR LOWER(s.name) LIKE v_query
            OR LOWER(COALESCE(s.category, '')) LIKE v_query
            OR LOWER(COALESCE(s.description, '')) LIKE v_query
          )
          AND (v_category IS NULL OR LOWER(COALESCE(s.category, '')) = v_category)
        ORDER BY COALESCE(s.is_featured, false) DESC, s.updated_at DESC NULLS LAST, s.created_at DESC
        LIMIT p_limit
    ) s
    JOIN public.business_info b ON b.id = s.business_id;

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.search_storefronts_secure (
  p_query text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_query text;
BEGIN
    v_query := '%' || LOWER(TRIM(COALESCE(p_query, ''))) || '%';

    SELECT jsonb_agg(
        jsonb_build_object(
            'slug', b.slug,
            'name', b.name,
            'bio', COALESCE(b.bio, ''),
            'logo_url', COALESCE(b.logo_url, ''),
            'cover_url', COALESCE(b.cover_url, ''),
            'address', COALESCE(b.address, ''),
            'currency', COALESCE(b.currency, 'XAF'),
            'product_count', (
                SELECT COUNT(*) FROM public.stock s 
                WHERE s.business_id = b.id 
                  AND s.show_in_storefront = true 
                  AND s.quantity > 0
            )
        )
        ORDER BY b.name ASC
    ) INTO v_result
    FROM public.business_info b
    WHERE b.storefront_enabled = true
      AND b.slug IS NOT NULL
      AND (
        LOWER(b.name) LIKE v_query
        OR LOWER(COALESCE(b.bio, '')) LIKE v_query
        OR LOWER(COALESCE(b.address, '')) LIKE v_query
      );

    RETURN COALESCE(v_result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.set_business_created_by()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    IF NEW.created_by IS NULL THEN
        NEW.created_by = current_setting('app.current_user_id', TRUE)::UUID;
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."set_business_created_by"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.set_created_by_on_insert()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    -- If created_by is NULL, set it from current setting
    IF NEW.created_by IS NULL THEN
        NEW.created_by = current_setting('app.current_user_id', TRUE)::UUID;
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."set_created_by_on_insert"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.set_current_context (
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
BEGIN
    PERFORM set_config('app.current_user_id', p_user_id::text, false);
    PERFORM set_config('app.current_business_id', p_business_id::text, false);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."set_current_context"(uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.set_current_user (
  user_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    PERFORM set_config('app.current_user_id', user_id::text, FALSE);
END;
$function$;

REVOKE ALL ON FUNCTION "public"."set_current_user"(uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.set_user_id_on_insert()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    -- If user_id is NULL, set it from current setting
    IF NEW.user_id IS NULL THEN
        NEW.user_id = current_setting('app.current_user_id', TRUE)::UUID;
    END IF;
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."set_user_id_on_insert"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.toggle_stock_featured_secure (
  p_stock_id    uuid,
  p_featured    boolean,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context';
    END IF;

    UPDATE public.stock
    SET is_featured = COALESCE(p_featured, false),
        updated_at = NOW()
    WHERE id = p_stock_id
      AND business_id = p_business_id
    RETURNING jsonb_build_object(
        'id', id,
        'name', name,
        'is_featured', is_featured
    ) INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Stock item not found';
    END IF;

    RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.toggle_storefront_product_secure (
  p_stock_id    uuid,
  p_enabled     boolean,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_stock record;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context in session';
    END IF;

    -- Fetch stock item — scoped to business
    SELECT * INTO v_stock
    FROM public.stock
    WHERE id = p_stock_id
      AND business_id = p_business_id;

    IF v_stock.id IS NULL THEN
        RAISE EXCEPTION 'Stock item not found';
    END IF;

    -- 🚨 SIMPLE: Just flip the boolean on stock
    UPDATE public.stock
    SET show_in_storefront = p_enabled,
        updated_at = NOW()
    WHERE id = p_stock_id
      AND business_id = p_business_id;

    RETURN jsonb_build_object(
        'stock_id', p_stock_id,
        'name', v_stock.name,
        'show_in_storefront', p_enabled
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_business_info_secure (
  p_id          uuid  DEFAULT NULL::uuid,
  p_record      jsonb DEFAULT '{}'::jsonb,
  p_business_id uuid  DEFAULT NULL::uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
    v_key text;
    v_text text;
BEGIN
    -- 1. Require the trusted business UUID supplied by the gateway.
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'business_id is required'
            USING ERRCODE = 'P0001';
    END IF;

    -- 2. Only accept a JSON object.
    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'Invalid business record'
            USING ERRCODE = 'P0001';
    END IF;

    -- 3. Validate integer fields before casting.
    FOREACH v_key IN ARRAY ARRAY[
        'warranty_duration',
        'current_badge_index'
    ]
    LOOP
        v_text := NULLIF(btrim(p_record->>v_key), '');

        IF v_text IS NOT NULL THEN
            IF v_text !~ '^-?[0-9]+$'
               OR length(v_text) > 11
               OR v_text::numeric NOT BETWEEN
                    -2147483648 AND 2147483647
            THEN
                RAISE EXCEPTION 'Invalid integer value: %', v_key
                    USING ERRCODE = 'P0001';
            END IF;
        END IF;
    END LOOP;

    -- 4. Validate boolean fields before casting.
    FOREACH v_key IN ARRAY ARRAY[
        'festive_badge_enabled',
        'use_custom_badge',
        'setup_completed',
        'email_alerts_enabled'
    ]
    LOOP
        v_text := NULLIF(lower(btrim(p_record->>v_key)), '');

        IF v_text IS NOT NULL AND v_text NOT IN ('true', 'false') THEN
            RAISE EXCEPTION 'Invalid boolean value: %', v_key
                USING ERRCODE = 'P0001';
        END IF;
    END LOOP;

    -- 5. Update only explicitly permitted columns.
    -- p_id is intentionally ignored.
    -- The business row is selected exclusively by the session UUID.

    UPDATE public.business_info
    SET
        name                  = COALESCE(p_record->>'name', name),
        address               = COALESCE(p_record->>'address', address),
        phone                 = COALESCE(p_record->>'phone', phone),
        phone_number_two      = COALESCE(p_record->>'phone_number_two', phone_number_two),
        email                 = COALESCE(p_record->>'email', email),
        website               = COALESCE(p_record->>'website', website),
        social_media_handles  = COALESCE(p_record->>'social_media_handles', social_media_handles),
        details               = COALESCE(p_record->>'details', details),
        logo_url              = COALESCE(p_record->>'logo_url', logo_url),
        currency              = COALESCE(p_record->>'currency', currency),
        language              = COALESCE(p_record->>'language', language),
        font_style            = COALESCE(p_record->>'font_style', font_style),

        warranty_duration     = COALESCE(
            NULLIF(btrim(p_record->>'warranty_duration'), '')::integer,
            warranty_duration
        ),

        warranty_unit         = COALESCE(p_record->>'warranty_unit', warranty_unit),
        warranty_text         = COALESCE(p_record->>'warranty_text', warranty_text),

        festive_badge_enabled = COALESCE(
            NULLIF(btrim(p_record->>'festive_badge_enabled'), '')::boolean,
            festive_badge_enabled
        ),

        current_badge_index   = COALESCE(
            NULLIF(btrim(p_record->>'current_badge_index'), '')::integer,
            current_badge_index
        ),

        use_custom_badge      = COALESCE(
            NULLIF(btrim(p_record->>'use_custom_badge'), '')::boolean,
            use_custom_badge
        ),

        custom_badge_text     = COALESCE(p_record->>'custom_badge_text', custom_badge_text),

        setup_completed       = COALESCE(
            NULLIF(btrim(p_record->>'setup_completed'), '')::boolean,
            setup_completed
        ),

        description           = COALESCE(p_record->>'description', description),

        email_alerts_enabled  = COALESCE(
            NULLIF(btrim(p_record->>'email_alerts_enabled'), '')::boolean,
            email_alerts_enabled
        ),

        dashboard_preferences = COALESCE(
            p_record->'dashboard_preferences',
            dashboard_preferences
        ),

        supermarket_settings  = COALESCE(
            p_record->'supermarket_settings',
            supermarket_settings
        ),

        updated_at = NOW()

    WHERE id = p_business_id

    RETURNING jsonb_build_object(
        'name', name,
        'address', address,
        'phone', phone,
        'email', email,
        'logo_url', logo_url,
        'currency', currency,
        'language', language,
        'updated_at', updated_at
    )
    INTO v_result;

    -- 6. Ensure that a matching business exists.
    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Business not found'
            USING ERRCODE = 'P0002';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_business_info_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_credit_sale_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$DECLARE
    v_result jsonb;
    v_payments jsonb;
    v_status text;
    v_credit_balance numeric;
    v_date_paid date;
    v_paid_amount numeric;
BEGIN
    -- Required identifiers
    IF p_id IS NULL THEN
        RAISE EXCEPTION 'Credit sale ID is required';
    END IF;

    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'A valid credit sale record is required';
    END IF;


    -- Extract and validate status
    v_status := COALESCE(
        NULLIF(TRIM(p_record->>'status'), ''),
        'pending'
    );

    IF LENGTH(v_status) > 50 THEN
        RAISE EXCEPTION 'Invalid credit sale status';
    END IF;

    -- Extract and validate credit balance
    BEGIN
        v_credit_balance := COALESCE(
            NULLIF(p_record->>'credit_balance', '')::numeric,
            0
        );
    EXCEPTION
        WHEN invalid_text_representation OR numeric_value_out_of_range THEN
            RAISE EXCEPTION 'Invalid credit balance';
    END;

    IF v_credit_balance < 0 THEN
        RAISE EXCEPTION 'Credit balance cannot be negative';
    END IF;

    -- Extract and validate paid amount
    BEGIN
        v_paid_amount := COALESCE(
            NULLIF(p_record->>'paid_amount', '')::numeric,
            0
        );
    EXCEPTION
        WHEN invalid_text_representation OR numeric_value_out_of_range THEN
            RAISE EXCEPTION 'Invalid paid amount';
    END;

    IF v_paid_amount < 0 THEN
        RAISE EXCEPTION 'Paid amount cannot be negative';
    END IF;

    -- Extract and validate payment date
    IF p_record ? 'date_paid'
       AND p_record->>'date_paid' IS NOT NULL
       AND p_record->>'date_paid' <> '' THEN

        BEGIN
            v_date_paid := (p_record->>'date_paid')::date;
        EXCEPTION
            WHEN invalid_datetime_format OR datetime_field_overflow THEN
                RAISE EXCEPTION 'Invalid payment date';
        END;
    ELSE
        v_date_paid := NULL;
    END IF;

    -- Validate payments JSON
    v_payments := p_record->'payments';

    IF v_payments IS NOT NULL
       AND jsonb_typeof(v_payments) <> 'array' THEN
        RAISE EXCEPTION 'Payments must be a JSON array';
    END IF;

    -- Update only the credit sale belonging to this business
    UPDATE public.credit_sales AS cs
    SET
        status = v_status,
        credit_balance = v_credit_balance,
        date_paid = v_date_paid,
        paid_amount = v_paid_amount,

        -- Preserve existing behavior:
        -- Replace payments only when a non-empty array is supplied.
        payments = CASE
            WHEN v_payments IS NOT NULL
                 AND jsonb_array_length(v_payments) > 0
            THEN v_payments
            ELSE COALESCE(cs.payments, '[]'::jsonb)
        END,

        updated_at = NOW()

    WHERE cs.id = p_id
      AND cs.business_id = p_business_id

    RETURNING to_jsonb(cs) INTO v_result;

    -- Preserve existing contract: JSON null if no matching row.
    RETURN v_result;
END;$function$;

REVOKE ALL ON FUNCTION "public"."update_credit_sale_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_customer_receipt_secure (
  p_receipt_id  text,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_receipt public.customer_receipts;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_receipt_id IS NULL OR TRIM(p_receipt_id) = '' THEN
        RAISE EXCEPTION 'RECEIPT_ID_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_RECEIPT_DATA';
    END IF;

    SELECT *
    INTO v_receipt
    FROM public.customer_receipts
    WHERE receipt_id = p_receipt_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'RECEIPT_NOT_FOUND';
    END IF;

    v_receipt := jsonb_populate_record(v_receipt, p_record);
    v_receipt.updated_at := NOW();

    UPDATE public.customer_receipts AS cr
    SET date = v_receipt.date,
        customer_name = v_receipt.customer_name,
        cashier = v_receipt.cashier,
        customer_phone = v_receipt.customer_phone,
        items = v_receipt.items,
        amount_paid = v_receipt.amount_paid,
        balance_due = v_receipt.balance_due,
        advance_payment_amount = v_receipt.advance_payment_amount,
        advance_payment_date = v_receipt.advance_payment_date,
        payment_type_display = v_receipt.payment_type_display,
        source = v_receipt.source,
        updated_at = v_receipt.updated_at
    WHERE cr.receipt_id = p_receipt_id
      AND cr.business_id = p_business_id
    RETURNING to_jsonb(cr) - 'business_id'
    INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_customer_receipt_secure"(text, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_loan_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_loan public.loans;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_id IS NULL THEN
        RAISE EXCEPTION 'LOAN_ID_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_LOAN_DATA';
    END IF;

    SELECT *
    INTO v_loan
    FROM public.loans
    WHERE id = p_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'LOAN_NOT_FOUND';
    END IF;

    v_loan := jsonb_populate_record(v_loan, p_record);
    v_loan.updated_at := NOW();

    UPDATE public.loans AS l
    SET borrower = v_loan.borrower,
        borrower_contact = v_loan.borrower_contact,
        loan_type = v_loan.loan_type,
        amount = v_loan.amount,
        interest_rate = v_loan.interest_rate,
        issue_date = v_loan.issue_date,
        due_date = v_loan.due_date,
        purpose = v_loan.purpose,
        status = v_loan.status,
        repayments = v_loan.repayments,
        paid_date = v_loan.paid_date,
        updated_at = v_loan.updated_at
    WHERE l.id = p_id
      AND l.business_id = p_business_id
    RETURNING to_jsonb(l) - 'business_id'
    INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_loan_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_reminder_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_reminder public.reminders;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_id IS NULL THEN
        RAISE EXCEPTION 'REMINDER_ID_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_REMINDER_DATA';
    END IF;

    SELECT *
    INTO v_reminder
    FROM public.reminders
    WHERE id = p_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'REMINDER_NOT_FOUND';
    END IF;

    v_reminder := jsonb_populate_record(v_reminder, p_record);
    v_reminder.updated_at := NOW();

    UPDATE public.reminders AS r
    SET title = v_reminder.title,
        message = v_reminder.message,
        date = v_reminder.date,
        time = v_reminder.time,
        type = v_reminder.type,
        status = v_reminder.status,
        is_active = v_reminder.is_active,
        completed_at = v_reminder.completed_at,
        updated_at = v_reminder.updated_at
    WHERE r.id = p_id
      AND r.business_id = p_business_id
    RETURNING to_jsonb(r) - 'business_id'
    INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_reminder_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_sales_by_receipt_id_secure (
  p_receipt_id      text,
  p_advance_payment numeric,
  p_amount_paid     numeric,
  p_balance_due     numeric,
  p_business_id     uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_receipt_id IS NULL OR TRIM(p_receipt_id) = '' THEN
        RAISE EXCEPTION 'RECEIPT_ID_REQUIRED';
    END IF;

    UPDATE public.sales
    SET advance_payment = p_advance_payment,
        amount_paid = p_amount_paid,
        balance_due = p_balance_due,
        updated_at = NOW()
    WHERE receipt_id = p_receipt_id
      AND business_id = p_business_id;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_sales_by_receipt_id_secure"(text, numeric, numeric, numeric, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_stock_description_secure (
  p_stock_id    uuid,
  p_description text,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context';
    END IF;

    UPDATE public.stock
    SET description = COALESCE(p_description, ''),
        updated_at = NOW()
    WHERE id = p_stock_id
      AND business_id = p_business_id
    RETURNING jsonb_build_object(
        'id', id,
        'name', name,
        'description', description
    ) INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Stock item not found';
    END IF;

    RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_stock_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_stock public.stock;
    v_result jsonb;
    v_new_barcode text;
    v_existing_name text;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_id IS NULL THEN
        RAISE EXCEPTION 'STOCK_ITEM_ID_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_STOCK_DATA';
    END IF;

    SELECT *
    INTO v_stock
    FROM public.stock
    WHERE id = p_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'STOCK_ITEM_NOT_FOUND';
    END IF;

    v_stock := jsonb_populate_record(v_stock, p_record);
    v_stock.updated_at := NOW();

    v_new_barcode := NULLIF(TRIM(COALESCE(v_stock.barcode, '')), '');

    IF v_new_barcode IS NOT NULL THEN
        SELECT s.name
        INTO v_existing_name
        FROM public.stock AS s
        WHERE s.business_id = p_business_id
          AND s.id <> p_id
          AND NULLIF(TRIM(s.barcode), '') IS NOT NULL
          AND (
              TRIM(s.barcode) = v_new_barcode
              OR (
                  TRIM(LEADING '0' FROM s.barcode) =
                  TRIM(LEADING '0' FROM v_new_barcode)
                  AND TRIM(LEADING '0' FROM v_new_barcode) <> ''
              )
          )
        LIMIT 1;

        IF v_existing_name IS NOT NULL THEN
            RAISE EXCEPTION 'BARCODE_EXISTS_DB:%', v_existing_name;
        END IF;
    END IF;

    UPDATE public.stock AS s
    SET name = v_stock.name,
        quantity = v_stock.quantity,
        price = v_stock.price,
        cost_price = v_stock.cost_price,
        barcode = v_new_barcode,
        image_url = v_stock.image_url,
        category = v_stock.category,
        subcategory = v_stock.subcategory,
        tax_rate = v_stock.tax_rate,
        description = COALESCE(v_stock.description, ''),
        is_featured = COALESCE(v_stock.is_featured, false),
        show_in_storefront = COALESCE(v_stock.show_in_storefront, false),
        updated_at = v_stock.updated_at
    WHERE s.id = p_id
      AND s.business_id = p_business_id
    RETURNING to_jsonb(s) - 'business_id'
    INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'STOCK_ITEM_NOT_FOUND';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_stock_secure"(uuid, jsonb, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_storefront_settings_secure (
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_result jsonb;
    v_new_slug text;
    v_slug_exists boolean;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'No business context in session';
    END IF;

    v_new_slug := NULLIF(LOWER(TRIM(p_record->>'slug')), '');
    IF v_new_slug IS NOT NULL THEN
        IF v_new_slug !~ '^[a-z0-9][a-z0-9-]{2,29}$' THEN
            RAISE EXCEPTION 'Invalid slug format. Use 3-30 chars: lowercase letters, numbers, hyphens.';
        END IF;

        SELECT EXISTS(
            SELECT 1 FROM public.business_info
            WHERE slug = v_new_slug AND id != p_business_id
        ) INTO v_slug_exists;

        IF v_slug_exists THEN
            RAISE EXCEPTION 'This slug is already taken. Please try another one.';
        END IF;
    END IF;

    UPDATE public.business_info
    SET
        storefront_enabled = COALESCE((p_record->>'storefront_enabled')::boolean, storefront_enabled),
        bio = COALESCE(p_record->>'bio', bio),
        cover_url = COALESCE(p_record->>'cover_url', cover_url),
        whatsapp_number = COALESCE(p_record->>'whatsapp_number', whatsapp_number),
        slug = COALESCE(v_new_slug, slug),
        social_links = COALESCE(p_record->'social_links', social_links),
        -- 🚨 NEW: country, shipping, currency
        country = COALESCE(p_record->>'country', country),
        shipping_price = COALESCE(p_record->>'shipping_price', shipping_price),
        currency = COALESCE(p_record->>'currency', currency),
        updated_at = NOW()
    WHERE id = p_business_id
    RETURNING jsonb_build_object(
        'storefront_enabled', storefront_enabled,
        'bio', bio,
        'cover_url', cover_url,
        'whatsapp_number', whatsapp_number,
        'slug', slug,
        'social_links', social_links,
        'country', country,
        'shipping_price', shipping_price,
        'currency', currency,
        'updated_at', updated_at
    ) INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'Business not found for id %', p_business_id;
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_storefront_settings_secure"(jsonb, uuid) FROM "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_task_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_task public.tasks;
    v_result jsonb;
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_id IS NULL THEN
        RAISE EXCEPTION 'TASK_ID_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_TASK_DATA';
    END IF;

    SELECT *
    INTO v_task
    FROM public.tasks
    WHERE id = p_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'TASK_NOT_FOUND';
    END IF;

    v_task := jsonb_populate_record(v_task, p_record);
    v_task.updated_at := NOW();

    UPDATE public.tasks AS t
    SET title = v_task.title,
        description = v_task.description,
        assigned_to = v_task.assigned_to,
        created_by = v_task.created_by,
        due_date = v_task.due_date,
        status = v_task.status,
        is_announcement = v_task.is_announcement,
        is_active = v_task.is_active,
        completed_at = v_task.completed_at,
        completed_by = v_task.completed_by,
        updated_at = v_task.updated_at
    WHERE t.id = p_id
      AND t.business_id = p_business_id
    RETURNING to_jsonb(t) - 'business_id'
    INTO v_result;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_task_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO 'public'
  AS $function$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_updated_at_column"() FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_user_profile_secure (
  p_username    text,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_user          public.users;
    v_result        jsonb;
    v_new_email     text;
    v_current_email text;
    v_token         text;
    v_token_hash    text;
    v_verif_row     public.verified_emails;
    v_new_role      text;
    v_target_id     uuid;
BEGIN
    -- 1. Validate required parameters
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_username IS NULL OR btrim(p_username) = '' THEN
        RAISE EXCEPTION 'Username is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_record IS NULL
       OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'A valid user profile object is required'
            USING ERRCODE = '22023';
    END IF;

    -- 2. Fetch and lock the user within the specified business
    SELECT *
    INTO v_user
    FROM public.users
    WHERE username = p_username
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found'
            USING ERRCODE = 'P0002';
    END IF;

    v_target_id := v_user.id;

    -- 3. Email-change verification
    v_new_email := NULLIF(btrim(p_record->>'email'), '');
    v_current_email := v_user.email;

    IF p_record ? 'email'
       AND lower(coalesce(v_new_email, ''))
           IS DISTINCT FROM lower(coalesce(v_current_email, ''))
    THEN

        -- Do not allow unverified email removal here
        IF v_new_email IS NULL THEN
            RAISE EXCEPTION 'Email cannot be cleared through profile update'
                USING ERRCODE = 'check_violation';
        END IF;

        v_token := NULLIF(p_record->>'verification_token', '');

        IF v_token IS NULL THEN
            RAISE EXCEPTION 'Email change requires verification_token'
                USING ERRCODE = 'check_violation';
        END IF;

        v_token_hash := encode(
            digest(v_token, 'sha256'),
            'hex'
        );

        -- Lock the matching verification record
        SELECT *
        INTO v_verif_row
        FROM public.verified_emails
        WHERE lower(email) = lower(v_new_email)
          AND purpose = 'profile_change'
          AND token_hash = v_token_hash
          AND consumed_at IS NULL
          AND expires_at > now()
        LIMIT 1
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Invalid or expired verification_token'
                USING ERRCODE = 'check_violation';
        END IF;

        -- Consume token exactly once
        UPDATE public.verified_emails
        SET consumed_at = now()
        WHERE id = v_verif_row.id
          AND consumed_at IS NULL
          AND expires_at > now()
        RETURNING * INTO v_verif_row;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Verification token has already been consumed or expired'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    -- 4. Validate role changes
    v_new_role := lower(
        coalesce(
            NULLIF(p_record->>'role', ''),
            v_user.role
        )
    );

    IF v_new_role NOT IN ('sales', 'manager', 'administrator') THEN
        RAISE EXCEPTION 'Invalid role: %', v_new_role
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_new_role = 'administrator'
       AND v_user.role IS DISTINCT FROM 'administrator' THEN
        RAISE EXCEPTION 'Cannot promote user to administrator via profile update'
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_user.role = 'administrator'
       AND v_new_role <> 'administrator' THEN
        RAISE EXCEPTION 'Cannot demote administrator via profile update'
            USING ERRCODE = 'check_violation';
    END IF;

    -- 5. Populate only permitted profile data.
    -- Never accept password or verification_token as user fields.
    v_user := jsonb_populate_record(
        v_user,
        p_record - 'password' - 'verification_token'
    );

    v_user.updated_at := now();

    -- 6. Update only the intended user in the same business
    UPDATE public.users
    SET
        first_name = v_user.first_name,
        surname    = v_user.surname,
        photo_url  = v_user.photo_url,
        full_name  = v_user.full_name,
        role       = v_user.role,
        email      = v_user.email,
        phone      = v_user.phone,
        address    = v_user.address,
        updated_at = v_user.updated_at
    WHERE id = v_target_id
      AND business_id = p_business_id
    RETURNING jsonb_build_object(
        'id', id,
        'username', username,
        'full_name', full_name,
        'email', email,
        'role', role,
        'phone', phone,
        'address', address,
        'updated_at', updated_at
    )
    INTO v_result;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User update failed or business access changed'
            USING ERRCODE = 'P0002';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_user_profile_secure"(text, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_user_role_secure (
  p_username    text,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
    v_user       public.users;
    v_result     jsonb;
    v_new_role   text;
BEGIN
    -- 1. Validate parameters
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'Business ID is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_username IS NULL OR btrim(p_username) = '' THEN
        RAISE EXCEPTION 'Username is required'
            USING ERRCODE = '22004';
    END IF;

    IF p_record IS NULL
       OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'A valid role update object is required'
            USING ERRCODE = '22023';
    END IF;

    IF NOT (p_record ? 'role') THEN
        RAISE EXCEPTION 'A new role is required'
            USING ERRCODE = '22023';
    END IF;

    -- 2. Lock target user within the business
    SELECT *
    INTO v_user
    FROM public.users
    WHERE username = p_username
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found in this business'
            USING ERRCODE = 'P0002';
    END IF;

    -- 3. Validate requested role
    v_new_role := lower(btrim(p_record->>'role'));

    IF v_new_role NOT IN ('sales', 'manager', 'administrator') THEN
        RAISE EXCEPTION 'Invalid role'
            USING ERRCODE = 'check_violation';
    END IF;

    -- 4. Protect administrator accounts
    IF v_user.role = 'administrator'
       AND v_new_role <> 'administrator' THEN
        RAISE EXCEPTION 'Administrator role cannot be changed through this function'
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_user.role <> 'administrator'
       AND v_new_role = 'administrator' THEN
        RAISE EXCEPTION 'Promotion to administrator is not allowed through this function'
            USING ERRCODE = 'check_violation';
    END IF;

    -- 5. Update only explicitly permitted role fields
    UPDATE public.users
    SET
        role = v_new_role,
        promoted_at = CASE
            WHEN v_user.role <> 'manager'
                 AND v_new_role = 'manager'
            THEN NOW()
            ELSE promoted_at
        END,
        demoted_at = CASE
            WHEN v_user.role = 'manager'
                 AND v_new_role = 'sales'
            THEN NOW()
            ELSE demoted_at
        END,
        updated_at = NOW()
    WHERE id = v_user.id
      AND business_id = p_business_id
    RETURNING jsonb_build_object(
        'id', id,
        'username', username,
        'full_name', full_name,
        'email', email,
        'role', role,
        'promoted_at', promoted_at,
        'demoted_at', demoted_at,
        'updated_at', updated_at
    )
    INTO v_result;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Role update failed'
            USING ERRCODE = 'P0002';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_user_role_secure"(text, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.update_user_secure (
  p_id          uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
DECLARE
  v_row jsonb;
BEGIN
  -- 🔒 HARD REQUIRE
  IF p_business_id IS NULL THEN
    RAISE EXCEPTION 'business_id is required' USING ERRCODE = 'P0001';
  END IF;

  -- 🔒 Force business_id from the FORCED param (never from p_record)
  p_record := p_record || jsonb_build_object('business_id', p_business_id);

  -- 🔒 Tenant-scoped UPDATE
  UPDATE public.users
  SET
    username           = COALESCE(p_record->>'username', username),
    full_name          = COALESCE(p_record->>'full_name', full_name),
    first_name         = COALESCE(p_record->>'first_name', first_name),
    surname            = COALESCE(p_record->>'surname', surname),
    email              = COALESCE(p_record->>'email', email),
    phone              = COALESCE(p_record->>'phone', phone),
    address            = COALESCE(p_record->>'address', address),
    role               = COALESCE(p_record->>'role', role),
    photo_url          = COALESCE(p_record->>'photo_url', photo_url),
    photo              = COALESCE(p_record->>'photo', photo),
    is_owner           = COALESCE((p_record->>'is_owner')::boolean, is_owner),
    permissions        = COALESCE((p_record->'permissions')::jsonb, permissions),
    security_questions = COALESCE((p_record->'security_questions')::jsonb, security_questions),
    google_sub         = COALESCE(p_record->>'google_sub', google_sub),
    business_id        = p_business_id,        -- 🔒 always this
    password           = COALESCE(p_record->>'password', password),
    bigmouse           = COALESCE((p_record->>'bigmouse')::boolean, bigmouse),
    updated_at         = now()
  WHERE id = p_id
    AND business_id = p_business_id            -- 🔒 tenant scope
  RETURNING (to_jsonb(users) - 'business_id' - 'password' - 'security_questions') INTO v_row;

  IF v_row IS NULL THEN
    RAISE EXCEPTION 'User not found' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_row;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."update_user_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.upsert_active_device_secure (
  p_business_id        uuid,
  p_device_fingerprint text,
  p_device_name        text,
  p_last_active        timestamp with time zone
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL THEN
        RAISE EXCEPTION 'BUSINESS_ID_REQUIRED';
    END IF;

    IF p_device_fingerprint IS NULL
       OR TRIM(p_device_fingerprint) = '' THEN
        RAISE EXCEPTION 'DEVICE_FINGERPRINT_REQUIRED';
    END IF;

    INSERT INTO public.active_devices (
        business_id,
        device_fingerprint,
        device_name,
        last_active
    )
    VALUES (
        p_business_id,
        p_device_fingerprint,
        p_device_name,
        COALESCE(p_last_active, NOW())
    )
    ON CONFLICT (business_id, device_fingerprint)
    DO UPDATE SET
        device_name = EXCLUDED.device_name,
        last_active = EXCLUDED.last_active;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."upsert_active_device_secure"(uuid, text, text, timestamp WITH time zone) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.upsert_note_secure (
  p_record      jsonb,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
    v_note_id uuid;
BEGIN
    IF p_user_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'USER_AND_BUSINESS_REQUIRED';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_NOTE_DATA';
    END IF;

    BEGIN
        v_note_id := NULLIF(p_record->>'id', '')::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'INVALID_NOTE_ID';
    END;

    IF v_note_id IS NULL THEN
        RAISE EXCEPTION 'NOTE_ID_REQUIRED';
    END IF;

    IF NULLIF(TRIM(p_record->>'title'), '') IS NULL THEN
        RAISE EXCEPTION 'NOTE_TITLE_REQUIRED';
    END IF;

    INSERT INTO public.notes (
        id,
        title,
        content,
        user_id,
        business_id,
        updated_at
    )
    VALUES (
        v_note_id,
        p_record->>'title',
        p_record->>'content',
        p_user_id,
        p_business_id,
        NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
        title = EXCLUDED.title,
        content = EXCLUDED.content,
        updated_at = NOW()
    WHERE public.notes.user_id = EXCLUDED.user_id
      AND public.notes.business_id = EXCLUDED.business_id
    RETURNING to_jsonb(notes) - 'business_id'
    INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'NOTE_NOT_FOUND_OR_ACCESS_DENIED'
            USING ERRCODE = '42501';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."upsert_note_secure"(jsonb, uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.upsert_push_subscription_secure (
  p_endpoint    text,
  p_p256dh      text,
  p_auth        text,
  p_user_agent  text,
  p_user_id     uuid,
  p_business_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
BEGIN
    IF p_business_id IS NULL OR p_user_id IS NULL THEN
        RAISE EXCEPTION 'USER_AND_BUSINESS_REQUIRED';
    END IF;

    IF p_endpoint IS NULL OR TRIM(p_endpoint) = ''
       OR p_p256dh IS NULL OR TRIM(p_p256dh) = ''
       OR p_auth IS NULL OR TRIM(p_auth) = '' THEN
        RAISE EXCEPTION 'INVALID_PUSH_SUBSCRIPTION';
    END IF;

    INSERT INTO public.push_subscriptions (
        endpoint,
        p256dh,
        auth,
        user_agent,
        user_id,
        business_id,
        created_at,
        updated_at
    )
    VALUES (
        p_endpoint,
        p_p256dh,
        p_auth,
        p_user_agent,
        p_user_id,
        p_business_id,
        NOW(),
        NOW()
    )
    ON CONFLICT (endpoint) DO UPDATE SET
        p256dh = EXCLUDED.p256dh,
        auth = EXCLUDED.auth,
        user_agent = EXCLUDED.user_agent,
        updated_at = NOW()
    WHERE public.push_subscriptions.user_id = EXCLUDED.user_id
      AND public.push_subscriptions.business_id = EXCLUDED.business_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'PUSH_ENDPOINT_BELONGS_TO_ANOTHER_ACCOUNT'
            USING ERRCODE = '42501';
    END IF;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."upsert_push_subscription_secure"(text, text, text, text, uuid, uuid) FROM PUBLIC, "anon", "authenticated";

CREATE OR REPLACE FUNCTION public.upsert_user_backup_secure (
  p_user_id     uuid,
  p_record      jsonb,
  p_business_id uuid
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'public', 'pg_temp'
  AS $function$
DECLARE
    v_result jsonb;
    v_user_exists boolean;
BEGIN
    IF p_user_id IS NULL OR p_business_id IS NULL THEN
        RAISE EXCEPTION 'USER_AND_BUSINESS_REQUIRED'
            USING ERRCODE = '22004';
    END IF;

    IF p_record IS NULL OR jsonb_typeof(p_record) <> 'object' THEN
        RAISE EXCEPTION 'INVALID_BACKUP_DATA';
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.users u
        WHERE u.id = p_user_id
          AND u.business_id = p_business_id
    )
    INTO v_user_exists;

    IF NOT v_user_exists THEN
        RAISE EXCEPTION 'USER_BUSINESS_MISMATCH'
            USING ERRCODE = '42501';
    END IF;

    INSERT INTO public.user_backups (
        user_id,
        business_id,
        username,
        data,
        device_info,
        created_at,
        updated_at
    )
    VALUES (
        p_user_id,
        p_business_id,
        NULLIF(p_record->>'username', ''),
        COALESCE(NULLIF(p_record->'data', 'null'::jsonb), '{}'::jsonb),
        COALESCE(NULLIF(p_record->'device_info', 'null'::jsonb), '{}'::jsonb),
        NOW(),
        NOW()
    )
    ON CONFLICT (user_id) DO UPDATE
    SET
        business_id = EXCLUDED.business_id,
        username = EXCLUDED.username,
        data = EXCLUDED.data,
        device_info = EXCLUDED.device_info,
        updated_at = NOW()
    WHERE user_backups.business_id = EXCLUDED.business_id
       OR user_backups.business_id IS NULL
    RETURNING jsonb_build_object(
        'id', user_backups.id,
        'user_id', user_backups.user_id,
        'username', user_backups.username,
        'data', user_backups.data,
        'device_info', user_backups.device_info,
        'created_at', user_backups.created_at,
        'updated_at', user_backups.updated_at
    )
    INTO v_result;

    IF v_result IS NULL THEN
        RAISE EXCEPTION 'BACKUP_ACCESS_DENIED_OR_BUSINESS_MISMATCH'
            USING ERRCODE = '42501';
    END IF;

    RETURN v_result;
END;
$function$;

REVOKE ALL ON FUNCTION "public"."upsert_user_backup_secure"(uuid, jsonb, uuid) FROM PUBLIC, "anon", "authenticated";

ALTER TABLE "public"."active_devices"
  ADD CONSTRAINT "active_devices_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id) ON DELETE CASCADE;

ALTER TABLE "public"."notes"
  ADD CONSTRAINT "notes_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id);

ALTER TABLE "public"."payment_intents"
  ADD CONSTRAINT "payment_intents_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id) ON DELETE CASCADE;

ALTER TABLE "public"."refunds"
  ADD CONSTRAINT "refunds_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id);

ALTER TABLE "public"."refunds"
  ADD CONSTRAINT "refunds_original_sale_id_fkey" FOREIGN KEY (original_sale_id) REFERENCES public.sales(id);

ALTER TABLE "public"."storefront_products"
  ADD CONSTRAINT "storefront_products_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id) ON DELETE CASCADE;

ALTER TABLE "public"."storefront_products"
  ADD CONSTRAINT "storefront_products_stock_id_fkey" FOREIGN KEY (stock_id) REFERENCES public.stock(id) ON DELETE CASCADE;

ALTER TABLE "public"."transactions"
  ADD CONSTRAINT "transactions_business_id_fkey" FOREIGN KEY (business_id) REFERENCES public.business_info(id) ON DELETE CASCADE;

ALTER TABLE "public"."active_devices"
  ADD CONSTRAINT "active_devices_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."app_events"
  ADD CONSTRAINT "app_events_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."business_info"
  ADD CONSTRAINT "business_info_created_by_fkey" FOREIGN KEY (created_by) REFERENCES public.users(id);

ALTER TABLE "public"."credit_sales"
  ADD CONSTRAINT "credit_sales_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."customer_receipts"
  ADD CONSTRAINT "customer_receipts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."customers"
  ADD CONSTRAINT "customers_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."expenses"
  ADD CONSTRAINT "expenses_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."loans"
  ADD CONSTRAINT "loans_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."notes"
  ADD CONSTRAINT "notes_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."notifications"
  ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."password_reset_attempts"
  ADD CONSTRAINT "password_reset_attempts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."password_reset_codes"
  ADD CONSTRAINT "password_reset_codes_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."password_reset_tokens"
  ADD CONSTRAINT "password_reset_tokens_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."payment_intents"
  ADD CONSTRAINT "payment_intents_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."refunds"
  ADD CONSTRAINT "refunds_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."reminders"
  ADD CONSTRAINT "reminders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."sales"
  ADD CONSTRAINT "sales_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."stock"
  ADD CONSTRAINT "stock_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."tasks"
  ADD CONSTRAINT "tasks_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."transactions"
  ADD CONSTRAINT "transactions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."user_device_visits"
  ADD CONSTRAINT "user_device_visits_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."user_feedback"
  ADD CONSTRAINT "user_feedback_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."user_sessions"
  ADD CONSTRAINT "user_sessions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."user_setups"
  ADD CONSTRAINT "user_setups_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."users"
  ADD CONSTRAINT "users_created_by_fkey" FOREIGN KEY (created_by) REFERENCES public.users(id);

ALTER TABLE "public"."userupdate"
  ADD CONSTRAINT "userupdate_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE "public"."visits"
  ADD CONSTRAINT "visits_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.users(id);

CREATE VIEW "public"."public_storefront_products" WITH (security_invoker=on) AS  SELECT p.id,
    p.name,
    p.description,
    p.price,
    p.category,
    p.image_url,
    p.images,
    p.is_featured,
    b.slug AS business_slug
   FROM (public.storefront_products p
     JOIN public.business_info b ON ((b.id = p.business_id)))
  WHERE ((b.storefront_enabled = true) AND (p.is_available = true));

CREATE VIEW "public"."public_storefronts" WITH (security_invoker=on) AS  SELECT slug,
    name,
    bio,
    logo_url,
    cover_url,
    whatsapp_number,
    phone,
    email,
    address,
    social_links,
    currency,
    language,
    storefront_enabled
   FROM public.business_info
  WHERE (storefront_enabled = true);

CREATE INDEX idx_app_events_device_date ON public.app_events USING btree (device_id, created_at);

CREATE INDEX idx_app_events_type ON public.app_events USING btree (event_type);

CREATE INDEX idx_business_events_created ON public.business_events USING btree (created_at);

CREATE INDEX idx_business_events_lookup ON public.business_events USING btree (business_id, created_at DESC);

CREATE INDEX idx_business_info_meta_token ON public.business_info USING btree (meta_feed_token)
  WHERE (meta_feed_token IS NOT NULL);

CREATE INDEX idx_business_info_slug ON public.business_info USING btree (slug);

CREATE INDEX idx_device_clear_biz_user ON public.device_clear_challenges USING btree (business_id, user_id, expires_at DESC);

CREATE INDEX idx_email_verif_email ON public.email_verifications USING btree (lower(email), purpose, created_at DESC);

CREATE INDEX idx_feedback_created_at ON public.user_feedback USING btree (created_at DESC);

CREATE INDEX idx_feedback_sentiment ON public.user_feedback USING btree (sentiment);

CREATE INDEX idx_feedback_status ON public.user_feedback USING btree (status);

CREATE INDEX idx_notes_business_id ON public.notes USING btree (business_id);

CREATE INDEX idx_notes_user_id ON public.notes USING btree (user_id);

CREATE INDEX idx_payment_intents_reference ON public.payment_intents USING btree (reference);

CREATE INDEX idx_payment_intents_status ON public.payment_intents USING btree (status);

CREATE INDEX idx_prc_user ON public.password_reset_codes USING btree (user_id, expires_at DESC);

CREATE INDEX idx_push_subs_business ON public.push_subscriptions USING btree (business_id);

CREATE INDEX idx_push_subs_created ON public.push_subscriptions USING btree (created_at);

CREATE INDEX idx_push_subs_endpoint ON public.push_subscriptions USING btree (endpoint);

CREATE INDEX idx_reminders_due ON public.reminders USING btree (date, "time", is_active, notified_at);

CREATE INDEX idx_sessions_device ON public.user_sessions USING btree (device_fingerprint);

CREATE INDEX idx_sessions_expires ON public.user_sessions USING btree (expires_at);

CREATE INDEX idx_sessions_user ON public.user_sessions USING btree (user_id);

CREATE INDEX idx_stock_featured ON public.stock USING btree (is_featured)
  WHERE (is_featured = true);

CREATE INDEX idx_storefront_products_business ON public.storefront_products USING btree (business_id);

CREATE INDEX idx_transactions_business_id ON public.transactions USING btree (business_id);

CREATE INDEX idx_transactions_reference ON public.transactions USING btree (reference);

CREATE INDEX idx_transactions_status ON public.transactions USING btree (status);

CREATE INDEX idx_transactions_user_id ON public.transactions USING btree (user_id);

CREATE INDEX idx_user_device_visits_user ON public.user_device_visits USING btree (user_id);

CREATE INDEX idx_user_setups_country ON public.user_setups USING btree (country);

CREATE INDEX idx_user_setups_created_at ON public.user_setups USING btree (created_at);

CREATE INDEX idx_user_setups_email ON public.user_setups USING btree (email);

CREATE INDEX idx_user_setups_username ON public.user_setups USING btree (username);

CREATE INDEX idx_userupdate_country ON public.userupdate USING btree (country);

CREATE INDEX idx_userupdate_created_at ON public.userupdate USING btree (created_at);

CREATE INDEX idx_userupdate_email ON public.userupdate USING btree (email);

CREATE INDEX idx_userupdate_username ON public.userupdate USING btree (username);

CREATE INDEX idx_verified_emails_email ON public.verified_emails USING btree (lower(email), purpose, created_at DESC);

CREATE INDEX idx_visits_visited_at ON public.visits USING btree (visited_at);

CREATE INDEX idx_visits_visitor_id ON public.visits USING btree (visitor_id);

CREATE UNIQUE INDEX platform_broadcasts_one_active ON public.platform_broadcasts USING btree (is_active)
  WHERE (is_active = true);

CREATE UNIQUE INDEX users_username_business_idx ON public.users USING btree (username, COALESCE(business_id, '00000000-0000-0000-0000-000000000000'::uuid));

CREATE TRIGGER set_active_devices_user_id
  BEFORE INSERT ON public.active_devices
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_active_devices_updated_at
  BEFORE UPDATE ON public.active_devices
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_app_events_user_id
  BEFORE INSERT ON public.app_events
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_app_events_updated_at
  BEFORE UPDATE ON public.app_events
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_business_info_created_by
  BEFORE INSERT ON public.business_info
  FOR EACH ROW
  EXECUTE FUNCTION public.set_business_created_by();

CREATE TRIGGER trg_emit_dashboard_prefs_change
  AFTER UPDATE ON public.business_info
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_dashboard_prefs_change();

CREATE TRIGGER trg_emit_supermarket_settings_change
  AFTER UPDATE ON public.business_info
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_supermarket_settings_change();

CREATE TRIGGER set_credit_sales_user_id
  BEFORE INSERT ON public.credit_sales
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER trg_emit_credit
  AFTER INSERT ON public.credit_sales
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_business_event();

CREATE TRIGGER set_customer_receipts_user_id
  BEFORE INSERT ON public.customer_receipts
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER trg_emit_receipt
  AFTER INSERT ON public.customer_receipts
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_business_event();

CREATE TRIGGER set_customers_user_id
  BEFORE INSERT ON public.customers
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_customers_updated_at
  BEFORE UPDATE ON public.customers
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_expenses_user_id
  BEFORE INSERT ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_expenses_updated_at
  BEFORE UPDATE ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_loans_user_id
  BEFORE INSERT ON public.loans
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER set_notifications_user_id
  BEFORE INSERT ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER set_reminders_user_id
  BEFORE INSERT ON public.reminders
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER set_sales_user_id
  BEFORE INSERT ON public.sales
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER trg_emit_sale
  AFTER INSERT ON public.sales
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_business_event();

CREATE TRIGGER update_sales_updated_at
  BEFORE UPDATE ON public.sales
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_stock_user_id
  BEFORE INSERT ON public.stock
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER trg_emit_stock
  AFTER UPDATE ON public.stock
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_business_event();

CREATE TRIGGER update_stock_history_updated_at
  BEFORE UPDATE ON public.stock_history
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_tasks_user_id
  BEFORE INSERT ON public.tasks
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER trg_emit_task
  AFTER INSERT ON public.tasks
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_business_event();

CREATE TRIGGER set_user_feedback_user_id
  BEFORE INSERT ON public.user_feedback
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_user_feedback_updated_at
  BEFORE UPDATE ON public.user_feedback
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_log_session_revoke
  AFTER UPDATE ON public.user_sessions
  FOR EACH ROW
  WHEN (((old.revoked_at IS NULL) AND (new.revoked_at IS NOT NULL)))
  EXECUTE FUNCTION public.log_session_revoke();

CREATE TRIGGER set_user_setups_user_id
  BEFORE INSERT ON public.user_setups
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_user_setups_updated_at
  BEFORE UPDATE ON public.user_setups
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_users_created_by
  BEFORE INSERT ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION public.set_created_by_on_insert();

CREATE TRIGGER trg_emit_user_role_change
  AFTER UPDATE ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION public.emit_user_role_change();

CREATE TRIGGER set_userupdate_user_id
  BEFORE INSERT ON public.userupdate
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_userupdate_updated_at
  BEFORE UPDATE ON public.userupdate
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER set_visits_user_id
  BEFORE INSERT ON public.visits
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_id_on_insert();

CREATE TRIGGER update_visits_updated_at
  BEFORE UPDATE ON public.visits
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY "Block direct delete on active_devices" ON "public"."active_devices"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on active_devices" ON "public"."active_devices"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on active_devices" ON "public"."active_devices"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on active_devices" ON "public"."active_devices"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "active_devices_delete_blocked" ON "public"."active_devices"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "active_devices_delete" ON "public"."active_devices"
  FOR DELETE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "active_devices_insert" ON "public"."active_devices"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "active_devices_select" ON "public"."active_devices"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "active_devices_update" ON "public"."active_devices"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Allow anon select" ON "public"."app_events"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "Deny anon deletes" ON "public"."app_events"
  FOR DELETE
  TO "anon"
  USING (false);

CREATE POLICY "Deny anon inserts" ON "public"."app_events"
  FOR INSERT
  TO "anon"
  WITH CHECK (false);

CREATE POLICY "Deny anon reads" ON "public"."app_events"
  FOR SELECT
  TO "anon"
  USING (false);

CREATE POLICY "Deny anon updates" ON "public"."app_events"
  FOR UPDATE
  TO "anon"
  USING (false);

CREATE POLICY "Service role can do anything" ON "public"."app_events"
  FOR ALL
  TO "service_role"
  USING (true)
  WITH CHECK (true);

CREATE POLICY "service_role_only_business_events" ON "public"."business_events"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Block direct delete on business_info" ON "public"."business_info"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on business_info" ON "public"."business_info"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on business_info" ON "public"."business_info"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on business_info" ON "public"."business_info"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "business_info_delete_blocked" ON "public"."business_info"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "business_info_insert" ON "public"."business_info"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "business_info_select" ON "public"."business_info"
  FOR SELECT
  TO PUBLIC
  USING (((id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "business_info_update" ON "public"."business_info"
  FOR UPDATE
  TO PUBLIC
  USING (((id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on credit_sales" ON "public"."credit_sales"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on credit_sales" ON "public"."credit_sales"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on credit_sales" ON "public"."credit_sales"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on credit_sales" ON "public"."credit_sales"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "credit_sales_delete_blocked" ON "public"."credit_sales"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "credit_sales_insert" ON "public"."credit_sales"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "credit_sales_select" ON "public"."credit_sales"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "credit_sales_update" ON "public"."credit_sales"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on customer_receipts" ON "public"."customer_receipts"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on customer_receipts" ON "public"."customer_receipts"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on customer_receipts" ON "public"."customer_receipts"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on customer_receipts" ON "public"."customer_receipts"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "customer_receipts_delete_blocked" ON "public"."customer_receipts"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "customer_receipts_insert" ON "public"."customer_receipts"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "customer_receipts_select" ON "public"."customer_receipts"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "customer_receipts_update" ON "public"."customer_receipts"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on customers" ON "public"."customers"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on customers" ON "public"."customers"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on customers" ON "public"."customers"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on customers" ON "public"."customers"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "customers_delete_blocked" ON "public"."customers"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "customers_delete" ON "public"."customers"
  FOR DELETE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "customers_insert" ON "public"."customers"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "customers_select" ON "public"."customers"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "customers_update" ON "public"."customers"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."device_clear_challenges"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "service_role_only" ON "public"."email_verifications"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Block direct delete on expenses" ON "public"."expenses"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on expenses" ON "public"."expenses"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on expenses" ON "public"."expenses"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on expenses" ON "public"."expenses"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "expenses_delete_blocked" ON "public"."expenses"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "expenses_insert" ON "public"."expenses"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "expenses_select" ON "public"."expenses"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "expenses_update" ON "public"."expenses"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on loans" ON "public"."loans"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on loans" ON "public"."loans"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on loans" ON "public"."loans"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on loans" ON "public"."loans"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "loans_delete_blocked" ON "public"."loans"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "loans_insert" ON "public"."loans"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "loans_select" ON "public"."loans"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "loans_update" ON "public"."loans"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on notes" ON "public"."notes"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on notes" ON "public"."notes"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on notes" ON "public"."notes"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on notes" ON "public"."notes"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "notes_delete_blocked" ON "public"."notes"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "notes_delete" ON "public"."notes"
  FOR DELETE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "notes_insert" ON "public"."notes"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "notes_select" ON "public"."notes"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "notes_update" ON "public"."notes"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on notifications" ON "public"."notifications"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on notifications" ON "public"."notifications"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on notifications" ON "public"."notifications"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on notifications" ON "public"."notifications"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "notifications_delete_blocked" ON "public"."notifications"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "notifications_insert" ON "public"."notifications"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "notifications_select" ON "public"."notifications"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "notifications_update" ON "public"."notifications"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."password_reset_attempts"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "service_role_only" ON "public"."password_reset_codes"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "service_role_only" ON "public"."password_reset_tokens"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "service_role_only" ON "public"."platform_broadcasts"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Block direct delete on push_subscriptions" ON "public"."push_subscriptions"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on push_subscriptions" ON "public"."push_subscriptions"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on push_subscriptions" ON "public"."push_subscriptions"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on push_subscriptions" ON "public"."push_subscriptions"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "push_subscriptions_delete" ON "public"."push_subscriptions"
  FOR DELETE
  TO PUBLIC
  USING ((user_id = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "push_subscriptions_insert" ON "public"."push_subscriptions"
  FOR INSERT
  TO PUBLIC
  WITH CHECK ((user_id = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "push_subscriptions_select" ON "public"."push_subscriptions"
  FOR SELECT
  TO PUBLIC
  USING ((user_id = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "push_subscriptions_update" ON "public"."push_subscriptions"
  FOR UPDATE
  TO PUBLIC
  USING ((user_id = current_setting('app.current_user_id'::text, true)))
  WITH CHECK ((user_id = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."rate_limits"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Block direct delete on reminders" ON "public"."reminders"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on reminders" ON "public"."reminders"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on reminders" ON "public"."reminders"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on reminders" ON "public"."reminders"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "reminders_delete_blocked" ON "public"."reminders"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "reminders_delete" ON "public"."reminders"
  FOR DELETE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "reminders_insert" ON "public"."reminders"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "reminders_select" ON "public"."reminders"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "reminders_update" ON "public"."reminders"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on sales" ON "public"."sales"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on sales" ON "public"."sales"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on sales" ON "public"."sales"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on sales" ON "public"."sales"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "sales_delete_blocked" ON "public"."sales"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "sales_insert" ON "public"."sales"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "sales_select" ON "public"."sales"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "sales_update" ON "public"."sales"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."session_revoke_log"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Block direct delete on stock" ON "public"."stock"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on stock" ON "public"."stock"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on stock" ON "public"."stock"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on stock" ON "public"."stock"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "stock_delete_blocked" ON "public"."stock"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "stock_insert" ON "public"."stock"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "stock_select" ON "public"."stock"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "stock_update" ON "public"."stock"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on stock_history" ON "public"."stock_history"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on stock_history" ON "public"."stock_history"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on stock_history" ON "public"."stock_history"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on stock_history" ON "public"."stock_history"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "stock_history_delete_blocked" ON "public"."stock_history"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "stock_history_insert" ON "public"."stock_history"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "stock_history_select" ON "public"."stock_history"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "stock_history_update_blocked" ON "public"."stock_history"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "stock_history_update" ON "public"."stock_history"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on tasks" ON "public"."tasks"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on tasks" ON "public"."tasks"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on tasks" ON "public"."tasks"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on tasks" ON "public"."tasks"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "tasks_delete_blocked" ON "public"."tasks"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "tasks_delete" ON "public"."tasks"
  FOR DELETE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "tasks_insert" ON "public"."tasks"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "tasks_select" ON "public"."tasks"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "tasks_update" ON "public"."tasks"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "transactions_insert" ON "public"."transactions"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((user_id)::text = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "transactions_select" ON "public"."transactions"
  FOR SELECT
  TO PUBLIC
  USING (((user_id)::text = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "Block direct delete on user_backups" ON "public"."user_backups"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on user_backups" ON "public"."user_backups"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on user_backups" ON "public"."user_backups"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on user_backups" ON "public"."user_backups"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "user_backups_insert" ON "public"."user_backups"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((user_id)::text = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "user_backups_select" ON "public"."user_backups"
  FOR SELECT
  TO PUBLIC
  USING (((user_id)::text = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "user_backups_update" ON "public"."user_backups"
  FOR UPDATE
  TO PUBLIC
  USING (((user_id)::text = current_setting('app.current_user_id'::text, true)))
  WITH CHECK (((user_id)::text = current_setting('app.current_user_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."user_device_visits"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Allow public read feedback" ON "public"."user_feedback"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "service_role_only_user_sessions" ON "public"."user_sessions"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "us_select" ON "public"."user_setups"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "user_setups_insert" ON "public"."user_setups"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "user_setups_select" ON "public"."user_setups"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "user_setups_update" ON "public"."user_setups"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "Block direct delete on users" ON "public"."users"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct insert on users" ON "public"."users"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "Block direct select on users" ON "public"."users"
  FOR SELECT
  TO PUBLIC
  USING (false);

CREATE POLICY "Block direct update on users" ON "public"."users"
  FOR UPDATE
  TO PUBLIC
  USING (false)
  WITH CHECK (false);

CREATE POLICY "users_delete_blocked" ON "public"."users"
  FOR DELETE
  TO PUBLIC
  USING (false);

CREATE POLICY "users_insert_blocked" ON "public"."users"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (false);

CREATE POLICY "users_insert" ON "public"."users"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "users_select" ON "public"."users"
  FOR SELECT
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "users_update" ON "public"."users"
  FOR UPDATE
  TO PUBLIC
  USING (((business_id)::text = current_setting('app.current_business_id'::text, true)))
  WITH CHECK (((business_id)::text = current_setting('app.current_business_id'::text, true)));

CREATE POLICY "service_role_only" ON "public"."userupdate"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "service_role_only" ON "public"."verified_emails"
  FOR ALL
  TO "anon", "authenticated"
  USING (false)
  WITH CHECK (false);

CREATE POLICY "Allow anonymous select" ON "public"."visits"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "logos_allow_delete_all" ON "storage"."objects"
  FOR DELETE
  TO PUBLIC
  USING ((bucket_id = 'logos'::text));

CREATE EVENT TRIGGER "ensure_rls"
  ON ddl_command_end
  WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
  EXECUTE FUNCTION "public"."rls_auto_enable"();

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."notifications";

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."sales";

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."stock";

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."tasks";

COMMENT ON EXTENSION "http" IS 'HTTP client for PostgreSQL, allows web page retrieval inside the database.';

COMMENT ON EXTENSION "pg_cron" IS 'Job scheduler for PostgreSQL';

COMMENT ON EXTENSION "pg_net" IS 'Async HTTP';

REVOKE ALL ON FUNCTION "public"."activate_license_secure"(uuid, uuid, text, text, text, text, text, text, text, text, numeric, text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."activate_license_secure"(uuid, uuid, text, text, text, text, text, text, text, text, numeric, text, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."activate_license_secure"(uuid, uuid, text, text, text, text, text, text, text, text, numeric, text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."assert_session"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."assert_session"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."assert_session"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."assert_session_user"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."assert_session_user"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."assert_session_user"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."check_and_record_device_visit"(uuid, uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_and_record_device_visit"(uuid, uuid, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_and_record_device_visit"(uuid, uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."check_and_record_device_visit_secure"(uuid, uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_and_record_device_visit_secure"(uuid, uuid, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_and_record_device_visit_secure"(uuid, uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."check_email_exists_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_email_exists_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_email_exists_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."check_rate_limit"(text, integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_rate_limit"(text, integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_rate_limit"(text, integer, integer) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."check_slug_available_secure"(text) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."check_slug_available_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_slug_available_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_slug_available_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."check_username_exists_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_username_exists_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."check_username_exists_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."cleanup_ephemeral_tables"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_ephemeral_tables"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_ephemeral_tables"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."cleanup_old_notifications"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_old_notifications"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_old_notifications"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."cleanup_old_sessions"(integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_old_sessions"(integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."cleanup_old_sessions"(integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."clear_active_devices_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."clear_active_devices_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."clear_active_devices_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."clear_completed_tasks_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."clear_completed_tasks_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."clear_completed_tasks_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."create_payment_intent_secure"(text, text, numeric, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."create_payment_intent_secure"(text, text, numeric, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_payment_intent_secure"(text, text, numeric, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_payment_intent_secure"(text, text, numeric, uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."create_push_subscription_secure"(text, text, text, text, uuid, uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_push_subscription_secure"(text, text, text, text, uuid, uuid, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_push_subscription_secure"(text, text, text, text, uuid, uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."delete_active_device_secure"(uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_active_device_secure"(uuid, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_active_device_secure"(uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."delete_note_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_note_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_note_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."delete_reminder_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_reminder_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_reminder_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."delete_stock_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_stock_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_stock_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."delete_task_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_task_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_task_secure"(uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."delete_user_secure"(text, uuid, text, text, text) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."delete_user_secure"(text, uuid, text, text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_user_secure"(text, uuid, text, text, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."delete_user_secure"(text, uuid, text, text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."emit_business_event"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_business_event"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_business_event"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."emit_dashboard_prefs_change"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_dashboard_prefs_change"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_dashboard_prefs_change"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."emit_supermarket_settings_change"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_supermarket_settings_change"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_supermarket_settings_change"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."emit_user_role_change"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_user_role_change"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."emit_user_role_change"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."fix_business_rls"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."fix_business_rls"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."fix_business_rls"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_active_devices_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_active_devices_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_active_devices_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_admin_profile_secure"(text, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_admin_profile_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_admin_profile_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_admin_profile_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_all_customers_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_all_customers_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_all_customers_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_all_storefronts_secure"() TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_all_storefronts_secure"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_all_storefronts_secure"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_all_storefronts_secure"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_app_events_for_dashboard"(timestamp WITH time zone, timestamp WITH time zone, integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_app_events_for_dashboard"(timestamp WITH time zone, timestamp WITH time zone, integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_app_events_for_dashboard"(timestamp WITH time zone, timestamp WITH time zone, integer, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_available_usernames_secure"(text[]) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_available_usernames_secure"(text[]) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_available_usernames_secure"(text[]) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_by_id_secure"(uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_business_info_by_id_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_by_id_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_by_id_secure"(uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_secure"(uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_business_info_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_business_info_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_credit_sale_by_receipt_id_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_credit_sale_by_receipt_id_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_credit_sale_by_receipt_id_secure"(text, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_credit_sales_secure"(uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_credit_sales_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_credit_sales_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_credit_sales_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_customer_receipt_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_receipt_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_receipt_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_customer_receipts_list_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_receipts_list_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_receipts_list_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_customer_transactions_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_transactions_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_customer_transactions_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_dashboard_data_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_dashboard_data_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_dashboard_data_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_exchange_products_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_exchange_products_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_exchange_products_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_expenses_secure"(uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_expenses_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_expenses_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_expenses_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_filtered_combined_receipts_secure"(uuid, text, text, date, text, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_combined_receipts_secure"(uuid, text, text, date, text, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_combined_receipts_secure"(uuid, text, text, date, text, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_filtered_credit_sales_secure"(uuid, text, date, text, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_credit_sales_secure"(uuid, text, date, text, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_credit_sales_secure"(uuid, text, date, text, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_filtered_customer_receipts_secure"(uuid, text, text, date, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_customer_receipts_secure"(uuid, text, text, date, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_customer_receipts_secure"(uuid, text, text, date, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_filtered_sales_receipts_secure"(uuid, date, date, integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_sales_receipts_secure"(uuid, date, date, integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_filtered_sales_receipts_secure"(uuid, date, date, integer, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_grouped_subcategories"(uuid, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_grouped_subcategories"(uuid, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_grouped_subcategories"(uuid, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_loan_by_id_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loan_by_id_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loan_by_id_secure"(uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_loans_json_secure"(uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_loans_json_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loans_json_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loans_json_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_loans_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loans_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_loans_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_categories_secure"() TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_marketplace_categories_secure"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_categories_secure"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_categories_secure"() TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_feed_secure"(integer) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_marketplace_feed_secure"(integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_feed_secure"(integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_feed_secure"(integer) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_stats_secure"() TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_marketplace_stats_secure"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_stats_secure"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_marketplace_stats_secure"() TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_products_secure"(uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_my_storefront_products_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_products_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_products_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_settings_secure"(uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_my_storefront_settings_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_settings_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_my_storefront_settings_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_notes_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notes_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notes_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_notification_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notification_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notification_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_notifications_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notifications_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_notifications_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_payment_intent_by_reference_secure"(text, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_payment_intent_by_reference_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_payment_intent_by_reference_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_payment_intent_by_reference_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_personal_loans_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_personal_loans_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_personal_loans_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_product_public_secure"(uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_product_public_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_product_public_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_product_public_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_product_type"(uuid, text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_product_type"(uuid, text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_product_type"(uuid, text, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_refunds_list_secure"(uuid, date, date) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_refunds_list_secure"(uuid, date, date) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_refunds_list_secure"(uuid, date, date) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_refunds_list_secure"(uuid, date, date) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_reminders_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_reminders_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_reminders_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_sale_by_id_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sale_by_id_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sale_by_id_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_sales_by_date_range_secure"(uuid, text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sales_by_date_range_secure"(uuid, text, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sales_by_date_range_secure"(uuid, text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_sales_by_receipt_id_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sales_by_receipt_id_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_sales_by_receipt_id_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_stock_for_business"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_stock_for_business"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_stock_for_business"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_stock_history_secure"(uuid, text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_stock_history_secure"(uuid, text, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_stock_history_secure"(uuid, text, text) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_storefront_by_slug"(text) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."get_storefront_by_slug"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_storefront_by_slug"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_storefront_by_slug"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_subcategory_analytics"(uuid, text, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_subcategory_analytics"(uuid, text, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_subcategory_analytics"(uuid, text, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_tasks_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_tasks_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_tasks_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_transaction_detail_secure"(text, text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_transaction_detail_secure"(text, text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_transaction_detail_secure"(text, text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_by_email_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_email_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_email_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_by_id_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_id_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_id_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_singlebyourytid_secure"(uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_user_by_singlebyourytid_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_singlebyourytid_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_singlebyourytid_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_by_username_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_username_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_by_username_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_feedback_for_dashboard"(integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_feedback_for_dashboard"(integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_feedback_for_dashboard"(integer, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_profile_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_profile_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_profile_secure"(text, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."get_user_profile_secure_v2"(text, text) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."get_user_profile_secure_v2"(text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_profile_secure_v2"(text, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_profile_secure_v2"(text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_secure"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_setups_for_dashboard"(integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_setups_for_dashboard"(integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_setups_for_dashboard"(integer, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_user_updates_for_dashboard"(integer, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_updates_for_dashboard"(integer, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_user_updates_for_dashboard"(integer, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_users_by_role_secure"(uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_users_by_role_secure"(uuid, text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_users_by_role_secure"(uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."get_users_for_business_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_users_for_business_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."get_users_for_business_secure"(uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_business_info_secure"(jsonb, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_business_info_secure"(jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_business_info_secure"(jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_business_info_secure"(jsonb, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_credit_sale_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_credit_sale_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_credit_sale_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_credit_sale_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_customer_receipt_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_customer_receipt_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_customer_receipt_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_customer_receipt_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_expense_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_expense_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_expense_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_expense_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_loan_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_loan_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_loan_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_loan_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_notification_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_notification_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_notification_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_notification_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_refund_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_refund_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_refund_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_refund_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_reminder_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_reminder_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_reminder_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_reminder_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_sale_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_sale_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_sale_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_sale_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_sales_bulk_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_sales_bulk_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_sales_bulk_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_sales_bulk_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_history_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_stock_history_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_history_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_history_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_stock_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_stock_secure"(jsonb, uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."insert_task_secure"(jsonb, uuid, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."insert_task_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_task_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."insert_task_secure"(jsonb, uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."log_session_revoke"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."log_session_revoke"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."log_session_revoke"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."logout_all_sessions_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."logout_all_sessions_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."logout_all_sessions_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."mark_notification_read_secure"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."mark_notification_read_secure"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."mark_notification_read_secure"(uuid, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."process_supermarket_checkout"(jsonb, jsonb, jsonb, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."process_supermarket_checkout"(jsonb, jsonb, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."process_supermarket_checkout"(jsonb, jsonb, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."process_supermarket_checkout"(jsonb, jsonb, jsonb, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."regenerate_meta_feed_token_secure"(uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."regenerate_meta_feed_token_secure"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."regenerate_meta_feed_token_secure"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."regenerate_meta_feed_token_secure"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."rls_auto_enable"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."rls_auto_enable"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."rls_auto_enable"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."search_customer_suggestions_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_customer_suggestions_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_customer_suggestions_secure"(text, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."search_customers_secure"(text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_customers_secure"(text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_customers_secure"(text, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."search_marketplace_products_secure"(text, text, integer) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."search_marketplace_products_secure"(text, text, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_marketplace_products_secure"(text, text, integer) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_marketplace_products_secure"(text, text, integer) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."search_storefronts_secure"(text) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."search_storefronts_secure"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_storefronts_secure"(text) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_storefronts_secure"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_business_created_by"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_business_created_by"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_business_created_by"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_created_by_on_insert"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_created_by_on_insert"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_created_by_on_insert"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_current_context"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_current_context"(uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_current_context"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_current_user"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_current_user"(uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_current_user"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_user_id_on_insert"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_user_id_on_insert"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_user_id_on_insert"() TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."toggle_stock_featured_secure"(uuid, boolean, uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."toggle_stock_featured_secure"(uuid, boolean, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."toggle_stock_featured_secure"(uuid, boolean, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."toggle_stock_featured_secure"(uuid, boolean, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."toggle_storefront_product_secure"(uuid, boolean, uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."toggle_storefront_product_secure"(uuid, boolean, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."toggle_storefront_product_secure"(uuid, boolean, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."toggle_storefront_product_secure"(uuid, boolean, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_business_info_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_business_info_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_business_info_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_credit_sale_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_credit_sale_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_credit_sale_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_customer_receipt_secure"(text, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_customer_receipt_secure"(text, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_customer_receipt_secure"(text, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_loan_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_loan_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_loan_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_reminder_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_reminder_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_reminder_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_sales_by_receipt_id_secure"(text, numeric, numeric, numeric, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_sales_by_receipt_id_secure"(text, numeric, numeric, numeric, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_sales_by_receipt_id_secure"(text, numeric, numeric, numeric, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."update_stock_description_secure"(uuid, text, uuid) TO PUBLIC, "anon", "authenticated";

REVOKE ALL ON FUNCTION "public"."update_stock_description_secure"(uuid, text, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_stock_description_secure"(uuid, text, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_stock_description_secure"(uuid, text, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."update_stock_secure"(uuid, jsonb, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."update_stock_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_stock_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_stock_secure"(uuid, jsonb, uuid) TO "service_role";

GRANT EXECUTE ON FUNCTION "public"."update_storefront_settings_secure"(jsonb, uuid) TO PUBLIC;

REVOKE ALL ON FUNCTION "public"."update_storefront_settings_secure"(jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_storefront_settings_secure"(jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_storefront_settings_secure"(jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_task_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_task_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_task_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_updated_at_column"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_updated_at_column"() TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_updated_at_column"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_user_profile_secure"(text, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_profile_secure"(text, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_profile_secure"(text, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_user_role_secure"(text, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_role_secure"(text, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_role_secure"(text, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_user_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_user_secure"(uuid, jsonb, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."upsert_active_device_secure"(uuid, text, text, timestamp WITH time zone) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_active_device_secure"(uuid, text, text, timestamp WITH time zone) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_active_device_secure"(uuid, text, text, timestamp WITH time zone) TO "service_role";

REVOKE ALL ON FUNCTION "public"."upsert_note_secure"(jsonb, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_note_secure"(jsonb, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_note_secure"(jsonb, uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."upsert_push_subscription_secure"(text, text, text, text, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_push_subscription_secure"(text, text, text, text, uuid, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_push_subscription_secure"(text, text, text, text, uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."upsert_user_backup_secure"(uuid, jsonb, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_user_backup_secure"(uuid, jsonb, uuid) TO "postgres";

GRANT EXECUTE ON FUNCTION "public"."upsert_user_backup_secure"(uuid, jsonb, uuid) TO "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."app_events_id_seq" TO "anon", "authenticated";

REVOKE ALL ON SEQUENCE "public"."app_events_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."app_events_id_seq" TO "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."app_events_id_seq" TO "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."business_events_id_seq" TO "anon", "authenticated";

REVOKE ALL ON SEQUENCE "public"."business_events_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."business_events_id_seq" TO "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."business_events_id_seq" TO "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."session_revoke_log_id_seq" TO "anon", "authenticated";

REVOKE ALL ON SEQUENCE "public"."session_revoke_log_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."session_revoke_log_id_seq" TO "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."session_revoke_log_id_seq" TO "service_role";

REVOKE ALL ON SEQUENCE "public"."user_feedback_id_seq" FROM "anon";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_feedback_id_seq" TO "anon";

REVOKE ALL ON SEQUENCE "public"."user_feedback_id_seq" FROM "authenticated";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_feedback_id_seq" TO "authenticated";

REVOKE ALL ON SEQUENCE "public"."user_feedback_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_feedback_id_seq" TO "postgres";

REVOKE ALL ON SEQUENCE "public"."user_feedback_id_seq" FROM "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_feedback_id_seq" TO "service_role";

REVOKE ALL ON SEQUENCE "public"."user_setups_id_seq" FROM "anon";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_setups_id_seq" TO "anon";

REVOKE ALL ON SEQUENCE "public"."user_setups_id_seq" FROM "authenticated";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_setups_id_seq" TO "authenticated";

REVOKE ALL ON SEQUENCE "public"."user_setups_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_setups_id_seq" TO "postgres";

REVOKE ALL ON SEQUENCE "public"."user_setups_id_seq" FROM "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."user_setups_id_seq" TO "service_role";

REVOKE ALL ON SEQUENCE "public"."userupdate_id_seq" FROM "anon";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."userupdate_id_seq" TO "anon";

REVOKE ALL ON SEQUENCE "public"."userupdate_id_seq" FROM "authenticated";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."userupdate_id_seq" TO "authenticated";

REVOKE ALL ON SEQUENCE "public"."userupdate_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."userupdate_id_seq" TO "postgres";

REVOKE ALL ON SEQUENCE "public"."userupdate_id_seq" FROM "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."userupdate_id_seq" TO "service_role";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."visits_id_seq" TO "anon", "authenticated";

REVOKE ALL ON SEQUENCE "public"."visits_id_seq" FROM "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."visits_id_seq" TO "postgres";

GRANT SELECT, UPDATE, USAGE ON SEQUENCE "public"."visits_id_seq" TO "service_role";

REVOKE ALL ON TABLE "public"."active_devices" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."active_devices" TO "anon";

REVOKE ALL ON TABLE "public"."active_devices" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."active_devices" TO "authenticated";

REVOKE ALL ON TABLE "public"."active_devices" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."active_devices" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."active_devices" TO "service_role";

REVOKE ALL ON TABLE "public"."app_events" FROM "anon";

GRANT INSERT, MAINTAIN ON TABLE "public"."app_events" TO "anon";

REVOKE ALL ON TABLE "public"."app_events" FROM "authenticated";

GRANT INSERT, MAINTAIN ON TABLE "public"."app_events" TO "authenticated";

REVOKE ALL ON TABLE "public"."app_events" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_events" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."app_events" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."business_events" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."business_events" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."business_events" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."business_events" TO "service_role";

REVOKE ALL ON TABLE "public"."business_info" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."business_info" TO "anon";

REVOKE ALL ON TABLE "public"."business_info" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."business_info" TO "authenticated";

REVOKE ALL ON TABLE "public"."business_info" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."business_info" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."business_info" TO "service_role";

REVOKE ALL ON TABLE "public"."credit_sales" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."credit_sales" TO "anon";

REVOKE ALL ON TABLE "public"."credit_sales" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."credit_sales" TO "authenticated";

REVOKE ALL ON TABLE "public"."credit_sales" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."credit_sales" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."credit_sales" TO "service_role";

REVOKE ALL ON TABLE "public"."customer_receipts" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."customer_receipts" TO "anon";

REVOKE ALL ON TABLE "public"."customer_receipts" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."customer_receipts" TO "authenticated";

REVOKE ALL ON TABLE "public"."customer_receipts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."customer_receipts" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."customer_receipts" TO "service_role";

REVOKE ALL ON TABLE "public"."customers" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."customers" TO "anon";

REVOKE ALL ON TABLE "public"."customers" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."customers" TO "authenticated";

REVOKE ALL ON TABLE "public"."customers" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."customers" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."customers" TO "service_role";

REVOKE ALL ON TABLE "public"."device_clear_challenges" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."device_clear_challenges" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."device_clear_challenges" TO "service_role";

REVOKE ALL ON TABLE "public"."email_verifications" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."email_verifications" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."email_verifications" TO "service_role";

REVOKE ALL ON TABLE "public"."expenses" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."expenses" TO "anon";

REVOKE ALL ON TABLE "public"."expenses" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."expenses" TO "authenticated";

REVOKE ALL ON TABLE "public"."expenses" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."expenses" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."expenses" TO "service_role";

REVOKE ALL ON TABLE "public"."loans" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."loans" TO "anon";

REVOKE ALL ON TABLE "public"."loans" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."loans" TO "authenticated";

REVOKE ALL ON TABLE "public"."loans" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."loans" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."loans" TO "service_role";

REVOKE ALL ON TABLE "public"."notes" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."notes" TO "anon";

REVOKE ALL ON TABLE "public"."notes" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."notes" TO "authenticated";

REVOKE ALL ON TABLE "public"."notes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."notes" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."notes" TO "service_role";

REVOKE ALL ON TABLE "public"."notifications" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."notifications" TO "anon";

REVOKE ALL ON TABLE "public"."notifications" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."notifications" TO "authenticated";

REVOKE ALL ON TABLE "public"."notifications" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."notifications" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."notifications" TO "service_role";

REVOKE ALL ON TABLE "public"."password_reset_attempts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_attempts" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_attempts" TO "service_role";

REVOKE ALL ON TABLE "public"."password_reset_codes" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_codes" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_codes" TO "service_role";

REVOKE ALL ON TABLE "public"."password_reset_tokens" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_tokens" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."password_reset_tokens" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."payment_intents" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."payment_intents" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."payment_intents" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."payment_intents" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."platform_broadcasts" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."platform_broadcasts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."platform_broadcasts" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."platform_broadcasts" TO "service_role";

REVOKE ALL ON TABLE "public"."push_subscriptions" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."push_subscriptions" TO "anon";

REVOKE ALL ON TABLE "public"."push_subscriptions" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."push_subscriptions" TO "authenticated";

REVOKE ALL ON TABLE "public"."push_subscriptions" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."push_subscriptions" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."push_subscriptions" TO "service_role";

REVOKE ALL ON TABLE "public"."rate_limits" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."rate_limits" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."rate_limits" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."refunds" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."refunds" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."refunds" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."refunds" TO "service_role";

REVOKE ALL ON TABLE "public"."reminders" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."reminders" TO "anon";

REVOKE ALL ON TABLE "public"."reminders" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."reminders" TO "authenticated";

REVOKE ALL ON TABLE "public"."reminders" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."reminders" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."reminders" TO "service_role";

REVOKE ALL ON TABLE "public"."sales" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."sales" TO "anon";

REVOKE ALL ON TABLE "public"."sales" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."sales" TO "authenticated";

REVOKE ALL ON TABLE "public"."sales" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."sales" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."sales" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."session_revoke_log" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."session_revoke_log" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."session_revoke_log" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."session_revoke_log" TO "service_role";

REVOKE ALL ON TABLE "public"."stock" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."stock" TO "anon";

REVOKE ALL ON TABLE "public"."stock" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."stock" TO "authenticated";

REVOKE ALL ON TABLE "public"."stock" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."stock" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."stock" TO "service_role";

REVOKE ALL ON TABLE "public"."stock_history" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."stock_history" TO "anon";

REVOKE ALL ON TABLE "public"."stock_history" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."stock_history" TO "authenticated";

REVOKE ALL ON TABLE "public"."stock_history" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."stock_history" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."stock_history" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."storefront_products" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."storefront_products" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."storefront_products" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."storefront_products" TO "service_role";

REVOKE ALL ON TABLE "public"."tasks" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."tasks" TO "anon";

REVOKE ALL ON TABLE "public"."tasks" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."tasks" TO "authenticated";

REVOKE ALL ON TABLE "public"."tasks" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."tasks" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."tasks" TO "service_role";

REVOKE ALL ON TABLE "public"."transactions" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."transactions" TO "anon";

REVOKE ALL ON TABLE "public"."transactions" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."transactions" TO "authenticated";

REVOKE ALL ON TABLE "public"."transactions" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."transactions" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."transactions" TO "service_role";

REVOKE ALL ON TABLE "public"."user_backups" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."user_backups" TO "anon";

REVOKE ALL ON TABLE "public"."user_backups" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."user_backups" TO "authenticated";

REVOKE ALL ON TABLE "public"."user_backups" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_backups" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_backups" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_device_visits" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."user_device_visits" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_device_visits" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_device_visits" TO "service_role";

REVOKE ALL ON TABLE "public"."user_feedback" FROM "anon";

GRANT INSERT, MAINTAIN ON TABLE "public"."user_feedback" TO "anon";

REVOKE ALL ON TABLE "public"."user_feedback" FROM "authenticated";

GRANT INSERT, MAINTAIN ON TABLE "public"."user_feedback" TO "authenticated";

REVOKE ALL ON TABLE "public"."user_feedback" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_feedback" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_feedback" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_sessions" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."user_sessions" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_sessions" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_sessions" TO "service_role";

REVOKE ALL ON TABLE "public"."user_setups" FROM "anon";

GRANT INSERT, MAINTAIN ON TABLE "public"."user_setups" TO "anon";

REVOKE ALL ON TABLE "public"."user_setups" FROM "authenticated";

GRANT INSERT, MAINTAIN ON TABLE "public"."user_setups" TO "authenticated";

REVOKE ALL ON TABLE "public"."user_setups" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_setups" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_setups" TO "service_role";

REVOKE ALL ON TABLE "public"."users" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."users" TO "anon";

REVOKE ALL ON TABLE "public"."users" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."users" TO "authenticated";

REVOKE ALL ON TABLE "public"."users" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."users" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."users" TO "service_role";

REVOKE ALL ON TABLE "public"."userupdate" FROM "anon";

GRANT MAINTAIN ON TABLE "public"."userupdate" TO "anon";

REVOKE ALL ON TABLE "public"."userupdate" FROM "authenticated";

GRANT MAINTAIN ON TABLE "public"."userupdate" TO "authenticated";

REVOKE ALL ON TABLE "public"."userupdate" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."userupdate" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."userupdate" TO "service_role";

REVOKE ALL ON TABLE "public"."verified_emails" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."verified_emails" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."verified_emails" TO "service_role";

REVOKE ALL ON TABLE "public"."visits" FROM "anon";

GRANT INSERT, MAINTAIN ON TABLE "public"."visits" TO "anon";

REVOKE ALL ON TABLE "public"."visits" FROM "authenticated";

GRANT INSERT, MAINTAIN ON TABLE "public"."visits" TO "authenticated";

REVOKE ALL ON TABLE "public"."visits" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."visits" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."visits" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefront_products" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."public_storefront_products" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefront_products" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefront_products" TO "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefronts" TO "anon", "authenticated";

REVOKE ALL ON TABLE "public"."public_storefronts" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefronts" TO "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."public_storefronts" TO "service_role";

SELECT cron.schedule_in_database('StockApp Weekly Report', '0 8 * * 1', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/weekly-report'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cridte slae remdier', '30,0 9,13,16 * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/credit-sales-reminder'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('daily slae remiber', '0 18 * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/daily-notifications'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('exprie lince pls', '0 0 * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/expire-licenses'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('lynce sync', '0 0 * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/license-sync'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('Monthly', '0 9 1 * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/monthly-report'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('advanced-inventory-alert-system-', '30 13 * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/auto-restock-suggestions'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cleanup-business-events', '0 3 * * *', '
  DELETE FROM public.business_events
  WHERE created_at < NOW() - INTERVAL ''24 hours'';
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cleanup-ephemeral-tables', '15 3 * * *', ' SELECT public.cleanup_ephemeral_tables(); ', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cleanup-notifications', '30 3 * * *', '
  DELETE FROM public.notifications
  WHERE created_at < NOW() - INTERVAL ''30 days'';
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cleanup-old-notifications', '0 0 * * *', '
  SELECT public.cleanup_old_notifications();
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('cleanup-old-sessions-daily', '0 3 * * *', '
  SELECT public.cleanup_old_sessions(24);
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('reminder-cron-every-minute', '* * * * *', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/reminder-cron'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

SELECT cron.schedule_in_database('uto-restock-suggestions', '0 12 * * 5', '
  SELECT net.http_post(
    url := ''https://TARGET_REF.supabase.co/functions/v1/auto-restock-suggestions'',
    headers := ''{}''::jsonb,
    timeout_milliseconds := 1000
  );
', 'postgres', NULL, true);

