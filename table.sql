-- Extracted CREATE TABLE IF NOT EXISTS and ALTER TABLE statements from BIG.SQL

CREATE TABLE IF NOT EXISTS "public"."active_devices" (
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

CREATE TABLE IF NOT EXISTS "public"."app_events" (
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

CREATE TABLE IF NOT EXISTS "public"."business_events" (
  "id"          bigint                   NOT NULL DEFAULT nextval('public.business_events_id_seq'::regclass),
  "business_id" uuid                     NOT NULL,
  "event_type"  text                     NOT NULL,
  "payload"     jsonb                    NOT NULL DEFAULT '{}'::jsonb,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "business_events_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."business_events"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."business_info"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS "public"."credit_sales" (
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

CREATE TABLE IF NOT EXISTS "public"."customer_receipts" (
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

CREATE TABLE IF NOT EXISTS "public"."customers" (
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

CREATE TABLE IF NOT EXISTS "public"."device_clear_challenges" (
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

CREATE TABLE IF NOT EXISTS "public"."email_verifications" (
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

CREATE TABLE IF NOT EXISTS "public"."expenses" (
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

CREATE TABLE IF NOT EXISTS "public"."loans" (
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

CREATE TABLE IF NOT EXISTS "public"."notes" (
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

CREATE TABLE IF NOT EXISTS "public"."notifications" (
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

CREATE TABLE IF NOT EXISTS "public"."password_reset_attempts" (
  "user_id"         uuid                     NOT NULL,
  "failed_attempts" integer                  NOT NULL DEFAULT 0,
  "locked_until"    timestamp with time zone,
  CONSTRAINT "password_reset_attempts_pkey" PRIMARY KEY (user_id)
);

ALTER TABLE "public"."password_reset_attempts"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS "public"."password_reset_codes" (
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

CREATE TABLE IF NOT EXISTS "public"."password_reset_tokens" (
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

CREATE TABLE IF NOT EXISTS "public"."payment_intents" (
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

CREATE TABLE IF NOT EXISTS "public"."platform_broadcasts" (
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

CREATE TABLE IF NOT EXISTS "public"."push_subscriptions" (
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

CREATE TABLE IF NOT EXISTS "public"."rate_limits" (
  "key"      text                     NOT NULL,
  "count"    integer                  NOT NULL DEFAULT 0,
  "reset_at" timestamp with time zone NOT NULL,
  CONSTRAINT "rate_limits_pkey" PRIMARY KEY (key)
);

ALTER TABLE "public"."rate_limits"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS "public"."refunds" (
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

CREATE TABLE IF NOT EXISTS "public"."reminders" (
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

CREATE TABLE IF NOT EXISTS "public"."sales" (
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

CREATE TABLE IF NOT EXISTS "public"."session_revoke_log" (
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

CREATE TABLE IF NOT EXISTS "public"."stock_history" (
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

ALTER TABLE "public"."stock"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS "public"."tasks" (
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

CREATE TABLE IF NOT EXISTS "public"."transactions" (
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

CREATE TABLE IF NOT EXISTS "public"."user_backups" (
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

CREATE TABLE IF NOT EXISTS "public"."user_device_visits" (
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

CREATE TABLE IF NOT EXISTS "public"."user_feedback" (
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

CREATE TABLE IF NOT EXISTS "public"."user_sessions" (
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

CREATE TABLE IF NOT EXISTS "public"."user_setups" (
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

CREATE TABLE IF NOT EXISTS "public"."users" (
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

CREATE TABLE IF NOT EXISTS "public"."userupdate" (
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

CREATE TABLE IF NOT EXISTS "public"."verified_emails" (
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

CREATE TABLE IF NOT EXISTS "public"."visits" (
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
