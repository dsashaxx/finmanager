-- Лад v0.2 | PostgreSQL 16 | новая база
BEGIN;
SET LOCAL search_path = public, pg_catalog;

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL UNIQUE,
  password_hash text NOT NULL,
  display_name text NOT NULL,
  role text NOT NULL DEFAULT 'user' CHECK (role IN ('user','admin')),
  is_active boolean NOT NULL DEFAULT true,
  avatar_url text,
  email_verified_at timestamptz,
  last_login_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE user_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE,
  region_id uuid,
  default_mode_id uuid,
  monthly_goal numeric(12,2) CHECK (monthly_goal <> 'NaN'::numeric),
  custom_cut_pct numeric(9,4) CHECK (custom_cut_pct <> 'NaN'::numeric),
  timezone text NOT NULL DEFAULT 'Europe/Moscow',
  income_type text CHECK (income_type IN ('fixed','variable','multiple','none')),
  salary_day smallint CHECK (salary_day BETWEEN 1 AND 31),
  primary_goal text,
  onboarding_status text NOT NULL DEFAULT 'pending' CHECK (onboarding_status IN ('pending','skipped','completed')),
  notifications_enabled boolean NOT NULL DEFAULT false,
  CHECK (monthly_goal >= 0 AND custom_cut_pct BETWEEN 0 AND 100)
);

CREATE TABLE refresh_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  token_hash text NOT NULL UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL,
  revoked_at timestamptz,
  CHECK (expires_at > created_at)
);

CREATE TABLE banks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  name text NOT NULL,
  logo_url text,
  is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE accounts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  bank_id uuid NOT NULL,
  name text NOT NULL,
  account_type text NOT NULL CHECK (account_type IN ('debit','savings','deposit')),
  last_four_digits text CHECK (last_four_digits ~ '^[0-9]{4}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  currency char(3) NOT NULL DEFAULT 'RUB',
  initial_balance numeric(12,2) CHECK (initial_balance <> 'NaN'::numeric) NOT NULL DEFAULT 0,
  balance_date date NOT NULL,
  archived_at timestamptz,
  CHECK (currency = 'RUB')
);

CREATE TABLE statement_imports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id uuid NOT NULL,
  file_name text NOT NULL,
  file_hash text NOT NULL,
  file_format text NOT NULL DEFAULT 'pdf' CHECK (file_format='pdf'),
  period_start date,
  period_end date CHECK (period_end >= period_start),
  rows_imported integer NOT NULL DEFAULT 0 CHECK (rows_imported >= 0),
  rows_skipped integer NOT NULL DEFAULT 0 CHECK (rows_skipped >= 0),
  error_message text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','completed','partial','failed','cancelled')),
  rows_total integer NOT NULL DEFAULT 0,
  imported_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (account_id, file_hash),
  CHECK (rows_total >= rows_imported + rows_skipped)
);

CREATE TABLE transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id uuid NOT NULL,
  import_id uuid,
  category_id uuid,
  booked_at timestamptz NOT NULL,
  amount numeric(12,2) CHECK (amount <> 'NaN'::numeric) NOT NULL,
  merchant text,
  description text NOT NULL,
  bank_operation_id text,
  is_manual boolean NOT NULL DEFAULT true,
  merchant_id uuid,
  mcc_code char(4) CHECK (mcc_code ~ '^[0-9]{4}$'),
  category_source text NOT NULL DEFAULT 'unknown' CHECK (category_source IN ('manual','rule','mcc','ml','bank','unknown','merchant','split')),
  confidence_score numeric(5,4) CHECK (confidence_score <> 'NaN'::numeric) CHECK (confidence_score BETWEEN 0 AND 1),
  comment text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK ((category_id IS NULL) = (category_source IN ('unknown','split'))),
  UNIQUE (account_id, bank_operation_id),
  CHECK (amount <> 0 AND is_manual = (import_id IS NULL))
);

CREATE TABLE transfers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  debit_id uuid NOT NULL UNIQUE,
  credit_id uuid NOT NULL UNIQUE,
  match_type text NOT NULL DEFAULT 'manual' CHECK (match_type IN ('manual','auto')),
  matched_at timestamptz NOT NULL DEFAULT now(),
  CHECK (debit_id <> credit_id)
);

CREATE TABLE categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid,
  parent_id uuid,
  name text NOT NULL,
  kind text NOT NULL,
  color text CHECK (color ~ '^#[0-9a-fA-F]{6}$'),
  icon text,
  UNIQUE NULLS NOT DISTINCT(user_id,parent_id,kind,name),
  CHECK (parent_id IS DISTINCT FROM id AND kind IN ('income','expense'))
);

CREATE TABLE category_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  category_id uuid NOT NULL,
  pattern text NOT NULL,
  priority integer NOT NULL DEFAULT 0,
  enabled boolean NOT NULL DEFAULT true
);

CREATE TABLE category_corrections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id uuid NOT NULL,
  old_category_id uuid,
  new_category_id uuid,
  model_id uuid,
  corrected_at timestamptz NOT NULL DEFAULT now(),
  CHECK (old_category_id IS DISTINCT FROM new_category_id)
);

CREATE TABLE planning_modes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  name text NOT NULL,
  default_cut_pct numeric(9,4) CHECK (default_cut_pct <> 'NaN'::numeric),
  max_cut_pct numeric(9,4) CHECK (max_cut_pct <> 'NaN'::numeric) NOT NULL,
  CHECK (max_cut_pct BETWEEN 0 AND 100 AND default_cut_pct BETWEEN 0 AND max_cut_pct)
);

CREATE TABLE budgets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  mode_id uuid NOT NULL,
  period_month date NOT NULL,
  planned_income numeric(12,2) CHECK (planned_income <> 'NaN'::numeric) NOT NULL,
  target_savings numeric(12,2) CHECK (target_savings <> 'NaN'::numeric) NOT NULL,
  cut_pct numeric(9,4) CHECK (cut_pct <> 'NaN'::numeric) NOT NULL,
  status text NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','approved','closed')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, period_month),
  CHECK (planned_income >= 0 AND target_savings >= 0 AND cut_pct BETWEEN 0 AND 100),
  CHECK (extract(day from period_month) = 1)
);

CREATE TABLE budget_limits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  budget_id uuid NOT NULL,
  category_id uuid NOT NULL,
  recommended_amount numeric(12,2) CHECK (recommended_amount <> 'NaN'::numeric) NOT NULL,
  limit_amount numeric(12,2) CHECK (limit_amount <> 'NaN'::numeric) NOT NULL,
  is_locked boolean NOT NULL,
  price_change_pct numeric(9,4) CHECK (price_change_pct <> 'NaN'::numeric),
  UNIQUE (budget_id, category_id),
  CHECK (limit_amount >= 0 AND recommended_amount >= 0 AND price_change_pct >= -100)
);

CREATE TABLE category_preferences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  category_id uuid NOT NULL,
  color text CHECK (color ~ '^#[0-9a-fA-F]{6}$'),
  icon text,
  is_hidden boolean NOT NULL DEFAULT false,
  min_amount numeric(12,2) CHECK (min_amount <> 'NaN'::numeric) NOT NULL DEFAULT 0,
  is_protected boolean NOT NULL DEFAULT false,
  UNIQUE (user_id, category_id),
  CHECK (min_amount >= 0)
);

CREATE TABLE recurring_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id uuid NOT NULL,
  category_id uuid,
  name text NOT NULL,
  amount numeric(12,2) CHECK (amount <> 'NaN'::numeric) NOT NULL,
  frequency text NOT NULL,
  next_due date NOT NULL,
  enabled boolean NOT NULL,
  CHECK (amount > 0)
);

CREATE TABLE goals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  target_amount numeric(12,2) CHECK (target_amount <> 'NaN'::numeric) NOT NULL,
  initial_saved numeric(12,2) CHECK (initial_saved <> 'NaN'::numeric) NOT NULL,
  deadline date,
  priority integer NOT NULL,
  status text NOT NULL,
  CHECK (target_amount > 0 AND initial_saved >= 0)
);

CREATE TABLE goal_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  goal_id uuid NOT NULL,
  transaction_id uuid,
  amount numeric(12,2) CHECK (amount <> 'NaN'::numeric) NOT NULL,
  contributed_at timestamptz NOT NULL DEFAULT now(),
  CHECK (amount <> 0)
);

CREATE TABLE goal_allocations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  goal_id uuid NOT NULL,
  budget_id uuid NOT NULL,
  planned_amount numeric(12,2) CHECK (planned_amount <> 'NaN'::numeric) NOT NULL,
  UNIQUE (goal_id, budget_id),
  CHECK (planned_amount >= 0)
);

CREATE TABLE regions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE,
  name text NOT NULL
);

CREATE TABLE economic_data_sources (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  url text NOT NULL UNIQUE,
  fetched_at timestamptz
);

CREATE TABLE price_indices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id uuid NOT NULL,
  region_id uuid NOT NULL,
  category_id uuid NOT NULL,
  period_month date NOT NULL,
  index_value numeric(16,6) CHECK (index_value <> 'NaN'::numeric) NOT NULL,
  UNIQUE (source_id, region_id, category_id, period_month),
  CHECK (index_value > 0),
  CHECK (extract(day from period_month) = 1)
);

CREATE TABLE service_tariffs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id uuid NOT NULL,
  region_id uuid NOT NULL,
  category_id uuid NOT NULL,
  service_name text NOT NULL,
  unit text NOT NULL,
  unit_price numeric(16,6) CHECK (unit_price <> 'NaN'::numeric) NOT NULL,
  valid_from date NOT NULL,
  valid_to date,
  UNIQUE (source_id, region_id, category_id, service_name, valid_from),
  CHECK (unit_price >= 0 AND valid_to >= valid_from)
);

CREATE TABLE inflation_rates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id uuid NOT NULL,
  region_id uuid NOT NULL,
  period_month date NOT NULL,
  rate_pct numeric(9,4) CHECK (rate_pct <> 'NaN'::numeric) NOT NULL,
  UNIQUE (source_id, region_id, period_month),
  CHECK (extract(day from period_month) = 1)
);

CREATE TABLE ml_models (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  task text NOT NULL,
  version text NOT NULL,
  artifact_uri text NOT NULL,
  metrics jsonb,
  trained_at timestamptz NOT NULL,
  UNIQUE (task, version)
);

CREATE TABLE expense_forecasts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  category_id uuid NOT NULL,
  model_id uuid,
  period_month date NOT NULL,
  predicted_amount numeric(12,2) CHECK (predicted_amount <> 'NaN'::numeric) NOT NULL,
  method text NOT NULL,
  generated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (predicted_amount >= 0),
  CHECK (extract(day from period_month) = 1)
);

CREATE TABLE recommendations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  budget_id uuid NOT NULL,
  forecast_id uuid,
  category_id uuid,
  explanation text NOT NULL,
  suggested_amount numeric(12,2) CHECK (suggested_amount <> 'NaN'::numeric),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE recommendation_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recommendation_id uuid NOT NULL UNIQUE,
  decision text NOT NULL,
  comment text,
  submitted_at timestamptz NOT NULL DEFAULT now()
);


CREATE TABLE verification_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  token_hash text NOT NULL UNIQUE,
  purpose text NOT NULL CHECK (purpose IN ('verify_email','reset_password')),
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL CHECK (expires_at > created_at),
  used_at timestamptz
);

CREATE TABLE transaction_splits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id uuid NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  category_id uuid NOT NULL REFERENCES categories(id),
  amount numeric(12,2) CHECK (amount <> 'NaN'::numeric) NOT NULL CHECK (amount <> 0),
  comment text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE merchants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  category_id uuid REFERENCES categories(id)
);

CREATE TABLE mcc_codes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code char(4) NOT NULL UNIQUE CHECK (code ~ '^[0-9]{4}$'),
  name text NOT NULL,
  category_id uuid REFERENCES categories(id)
);

ALTER TABLE transactions ADD FOREIGN KEY (merchant_id) REFERENCES merchants(id);
CREATE INDEX splits_tx ON transaction_splits(transaction_id);
CREATE INDEX splits_category ON transaction_splits(category_id);
CREATE INDEX account_owner ON accounts(user_id);
CREATE INDEX rules_priority ON category_rules(user_id,priority DESC) WHERE enabled;
CREATE UNIQUE INDEX users_normalized_email ON users(lower(btrim(email)));
ALTER TABLE user_settings ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE user_settings ADD FOREIGN KEY (region_id) REFERENCES regions(id);
ALTER TABLE user_settings ADD FOREIGN KEY (default_mode_id) REFERENCES planning_modes(id);
ALTER TABLE refresh_tokens ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE accounts ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE accounts ADD FOREIGN KEY (bank_id) REFERENCES banks(id);
ALTER TABLE statement_imports ADD FOREIGN KEY (account_id) REFERENCES accounts(id);
ALTER TABLE transactions ADD FOREIGN KEY (account_id) REFERENCES accounts(id);
ALTER TABLE transactions ADD FOREIGN KEY (import_id) REFERENCES statement_imports(id);
ALTER TABLE transactions ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE transfers ADD FOREIGN KEY (debit_id) REFERENCES transactions(id);
ALTER TABLE transfers ADD FOREIGN KEY (credit_id) REFERENCES transactions(id);
ALTER TABLE categories ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE categories ADD FOREIGN KEY (parent_id) REFERENCES categories(id);
ALTER TABLE category_rules ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE category_rules ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE category_corrections ADD FOREIGN KEY (transaction_id) REFERENCES transactions(id);
ALTER TABLE category_corrections ADD FOREIGN KEY (old_category_id) REFERENCES categories(id);
ALTER TABLE category_corrections ADD FOREIGN KEY (new_category_id) REFERENCES categories(id);
ALTER TABLE category_corrections ADD FOREIGN KEY (model_id) REFERENCES ml_models(id);
ALTER TABLE budgets ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE budgets ADD FOREIGN KEY (mode_id) REFERENCES planning_modes(id);
ALTER TABLE budget_limits ADD FOREIGN KEY (budget_id) REFERENCES budgets(id);
ALTER TABLE budget_limits ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE category_preferences ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE category_preferences ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE recurring_payments ADD FOREIGN KEY (account_id) REFERENCES accounts(id);
ALTER TABLE recurring_payments ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE goals ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE goal_contributions ADD FOREIGN KEY (goal_id) REFERENCES goals(id);
ALTER TABLE goal_contributions ADD FOREIGN KEY (transaction_id) REFERENCES transactions(id);
ALTER TABLE goal_allocations ADD FOREIGN KEY (goal_id) REFERENCES goals(id);
ALTER TABLE goal_allocations ADD FOREIGN KEY (budget_id) REFERENCES budgets(id);
ALTER TABLE price_indices ADD FOREIGN KEY (source_id) REFERENCES economic_data_sources(id);
ALTER TABLE price_indices ADD FOREIGN KEY (region_id) REFERENCES regions(id);
ALTER TABLE price_indices ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE service_tariffs ADD FOREIGN KEY (source_id) REFERENCES economic_data_sources(id);
ALTER TABLE service_tariffs ADD FOREIGN KEY (region_id) REFERENCES regions(id);
ALTER TABLE service_tariffs ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE inflation_rates ADD FOREIGN KEY (source_id) REFERENCES economic_data_sources(id);
ALTER TABLE inflation_rates ADD FOREIGN KEY (region_id) REFERENCES regions(id);
ALTER TABLE expense_forecasts ADD FOREIGN KEY (user_id) REFERENCES users(id);
ALTER TABLE expense_forecasts ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE expense_forecasts ADD FOREIGN KEY (model_id) REFERENCES ml_models(id);
ALTER TABLE recommendations ADD FOREIGN KEY (budget_id) REFERENCES budgets(id);
ALTER TABLE recommendations ADD FOREIGN KEY (forecast_id) REFERENCES expense_forecasts(id);
ALTER TABLE recommendations ADD FOREIGN KEY (category_id) REFERENCES categories(id);
ALTER TABLE recommendation_feedback ADD FOREIGN KEY (recommendation_id) REFERENCES recommendations(id);

ALTER TABLE statement_imports ADD UNIQUE (id, account_id);
ALTER TABLE transactions ADD FOREIGN KEY (import_id, account_id)
    REFERENCES statement_imports(id, account_id);
CREATE INDEX tx_account_date ON transactions(account_id, booked_at);
CREATE INDEX tx_category ON transactions(category_id);
CREATE INDEX tx_import ON transactions(import_id);

COMMIT;
