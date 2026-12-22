BEGIN;
-- Роль для запросов после проверки сессии сервером.
CREATE ROLE lad_client NOLOGIN;
GRANT USAGE ON SCHEMA public TO lad_client;
CREATE FUNCTION active_user_id() RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER
SET search_path=pg_catalog,public AS $$
 SELECT id FROM public.users WHERE id=nullif(current_setting('lad.user_id',true),'')::uuid
   AND email_verified_at IS NOT NULL AND is_active
$$;
REVOKE ALL ON FUNCTION active_user_id() FROM public;
GRANT EXECUTE ON FUNCTION active_user_id() TO lad_client;
GRANT SELECT ON account_balances,analytic_entries,goal_balances TO lad_client;

ALTER TABLE user_settings ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON user_settings TO lad_client;
CREATE POLICY own_records ON user_settings TO lad_client
  USING (user_id = active_user_id()) WITH CHECK (user_id = active_user_id());
GRANT SELECT ON banks TO lad_client;

ALTER TABLE accounts ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON accounts TO lad_client;
CREATE POLICY own_records ON accounts TO lad_client
  USING (user_id = active_user_id()) WITH CHECK (user_id = active_user_id());

ALTER TABLE statement_imports ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON statement_imports TO lad_client;
CREATE POLICY own_records ON statement_imports TO lad_client
  USING ((account_id IS NULL OR account_id IN (SELECT id FROM accounts))) WITH CHECK ((account_id IS NULL OR account_id IN (SELECT id FROM accounts)));

ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON transactions TO lad_client;
CREATE POLICY own_records ON transactions TO lad_client
  USING ((account_id IS NULL OR account_id IN (SELECT id FROM accounts)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK ((account_id IS NULL OR account_id IN (SELECT id FROM accounts)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));

ALTER TABLE transfers ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON transfers TO lad_client;
CREATE POLICY own_records ON transfers TO lad_client
  USING ((debit_id IS NULL OR debit_id IN (SELECT id FROM transactions)) AND (credit_id IS NULL OR credit_id IN (SELECT id FROM transactions))) WITH CHECK ((debit_id IS NULL OR debit_id IN (SELECT id FROM transactions)) AND (credit_id IS NULL OR credit_id IN (SELECT id FROM transactions)));

ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON categories TO lad_client;
CREATE POLICY common ON categories FOR SELECT TO lad_client USING (user_id IS NULL);
CREATE POLICY own_records ON categories TO lad_client
  USING (user_id = active_user_id()) WITH CHECK (user_id = active_user_id());

ALTER TABLE category_rules ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON category_rules TO lad_client;
CREATE POLICY own_records ON category_rules TO lad_client
  USING (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));

ALTER TABLE category_corrections ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON category_corrections TO lad_client;
CREATE POLICY own_records ON category_corrections TO lad_client
  USING ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (new_category_id IS NULL OR new_category_id IN (SELECT id FROM categories)) AND (old_category_id IS NULL OR old_category_id IN (SELECT id FROM categories))) WITH CHECK ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (new_category_id IS NULL OR new_category_id IN (SELECT id FROM categories)) AND (old_category_id IS NULL OR old_category_id IN (SELECT id FROM categories)));
GRANT SELECT ON planning_modes TO lad_client;

ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON budgets TO lad_client;
CREATE POLICY own_records ON budgets TO lad_client
  USING (user_id = active_user_id()) WITH CHECK (user_id = active_user_id());

ALTER TABLE budget_limits ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON budget_limits TO lad_client;
CREATE POLICY own_records ON budget_limits TO lad_client
  USING ((category_id IS NULL OR category_id IN (SELECT id FROM categories)) AND (budget_id IS NULL OR budget_id IN (SELECT id FROM budgets))) WITH CHECK ((category_id IS NULL OR category_id IN (SELECT id FROM categories)) AND (budget_id IS NULL OR budget_id IN (SELECT id FROM budgets)));

ALTER TABLE category_preferences ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON category_preferences TO lad_client;
CREATE POLICY own_records ON category_preferences TO lad_client
  USING (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));

ALTER TABLE recurring_payments ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON recurring_payments TO lad_client;
CREATE POLICY own_records ON recurring_payments TO lad_client
  USING ((account_id IS NULL OR account_id IN (SELECT id FROM accounts)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK ((account_id IS NULL OR account_id IN (SELECT id FROM accounts)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));

ALTER TABLE goals ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON goals TO lad_client;
CREATE POLICY own_records ON goals TO lad_client
  USING (user_id = active_user_id()) WITH CHECK (user_id = active_user_id());

ALTER TABLE goal_contributions ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON goal_contributions TO lad_client;
CREATE POLICY own_records ON goal_contributions TO lad_client
  USING ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (goal_id IS NULL OR goal_id IN (SELECT id FROM goals))) WITH CHECK ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (goal_id IS NULL OR goal_id IN (SELECT id FROM goals)));

ALTER TABLE goal_allocations ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON goal_allocations TO lad_client;
CREATE POLICY own_records ON goal_allocations TO lad_client
  USING ((budget_id IS NULL OR budget_id IN (SELECT id FROM budgets)) AND (goal_id IS NULL OR goal_id IN (SELECT id FROM goals))) WITH CHECK ((budget_id IS NULL OR budget_id IN (SELECT id FROM budgets)) AND (goal_id IS NULL OR goal_id IN (SELECT id FROM goals)));
GRANT SELECT ON regions TO lad_client;
GRANT SELECT ON economic_data_sources TO lad_client;
GRANT SELECT ON price_indices TO lad_client;
GRANT SELECT ON service_tariffs TO lad_client;
GRANT SELECT ON inflation_rates TO lad_client;

ALTER TABLE expense_forecasts ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON expense_forecasts TO lad_client;
CREATE POLICY own_records ON expense_forecasts TO lad_client
  USING (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK (user_id = active_user_id() AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));

ALTER TABLE recommendations ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON recommendations TO lad_client;
CREATE POLICY own_records ON recommendations TO lad_client
  USING ((category_id IS NULL OR category_id IN (SELECT id FROM categories)) AND (budget_id IS NULL OR budget_id IN (SELECT id FROM budgets)) AND (forecast_id IS NULL OR forecast_id IN (SELECT id FROM expense_forecasts))) WITH CHECK ((category_id IS NULL OR category_id IN (SELECT id FROM categories)) AND (budget_id IS NULL OR budget_id IN (SELECT id FROM budgets)) AND (forecast_id IS NULL OR forecast_id IN (SELECT id FROM expense_forecasts)));

ALTER TABLE recommendation_feedback ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON recommendation_feedback TO lad_client;
CREATE POLICY own_records ON recommendation_feedback TO lad_client
  USING ((recommendation_id IS NULL OR recommendation_id IN (SELECT id FROM recommendations))) WITH CHECK ((recommendation_id IS NULL OR recommendation_id IN (SELECT id FROM recommendations)));

ALTER TABLE transaction_splits ENABLE ROW LEVEL SECURITY;
GRANT SELECT,INSERT,UPDATE,DELETE ON transaction_splits TO lad_client;
CREATE POLICY own_records ON transaction_splits TO lad_client
  USING ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories))) WITH CHECK ((transaction_id IS NULL OR transaction_id IN (SELECT id FROM transactions)) AND (category_id IS NULL OR category_id IN (SELECT id FROM categories)));
GRANT SELECT ON merchants TO lad_client;
GRANT SELECT ON mcc_codes TO lad_client;
COMMIT;
