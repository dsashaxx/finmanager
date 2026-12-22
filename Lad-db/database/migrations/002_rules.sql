BEGIN;
CREATE FUNCTION touch_updated() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := clock_timestamp();
  RETURN NEW;
END $$;
CREATE TRIGGER touch BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION touch_updated();
CREATE TRIGGER touch BEFORE UPDATE ON transactions FOR EACH ROW EXECUTE FUNCTION touch_updated();
CREATE TRIGGER touch BEFORE UPDATE ON transaction_splits FOR EACH ROW EXECUTE FUNCTION touch_updated();

-- Условия проверяются для итогового состояния всей транзакции.
CREATE FUNCTION check_operation(k uuid) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  t transactions%ROWTYPE;
  n integer;
  total numeric;
  same_sign boolean;
  paired boolean;
BEGIN
  SELECT * INTO t FROM transactions WHERE id=k FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;
  SELECT count(*),sum(amount),bool_and(sign(amount)=sign(t.amount))
    INTO n,total,same_sign FROM transaction_splits WHERE transaction_id=k;
  SELECT EXISTS (SELECT FROM transfers WHERE debit_id=k OR credit_id=k) INTO paired;
  IF (n>0) <> (t.category_source='split') OR
     (n>0 AND (n<2 OR total<>t.amount OR NOT same_sign OR paired)) THEN
    RAISE EXCEPTION 'Проверьте сумму, знак и число частей операции %',k USING ERRCODE='23514';
  END IF;
  IF paired AND EXISTS (
    SELECT FROM transfers p JOIN transactions d ON d.id=p.debit_id
    JOIN transactions c ON c.id=p.credit_id
    JOIN accounts a ON a.id=d.account_id JOIN accounts b ON b.id=c.account_id
    WHERE (p.debit_id=k OR p.credit_id=k) AND
      (d.amount>=0 OR c.amount<>-d.amount OR a.id=b.id OR a.user_id<>b.user_id
       OR d.category_id IS NOT NULL OR c.category_id IS NOT NULL)
  ) THEN RAISE EXCEPTION 'Несогласованный перевод' USING ERRCODE='23514'; END IF;
END $$;

CREATE FUNCTION validate_entries() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_TABLE_NAME='transactions' THEN
    PERFORM check_operation(NEW.id);
  ELSIF TG_TABLE_NAME='transaction_splits' THEN
    IF TG_OP<>'INSERT' THEN PERFORM check_operation(OLD.transaction_id); END IF;
    IF TG_OP<>'DELETE' THEN PERFORM check_operation(NEW.transaction_id); END IF;
  ELSE
    PERFORM check_operation(NEW.debit_id);
    PERFORM check_operation(NEW.credit_id);
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER valid_tx AFTER INSERT OR UPDATE ON transactions
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION validate_entries();
CREATE CONSTRAINT TRIGGER valid_parts AFTER INSERT OR UPDATE OR DELETE ON transaction_splits
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION validate_entries();
CREATE CONSTRAINT TRIGGER valid_transfer AFTER INSERT OR UPDATE ON transfers
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION validate_entries();

CREATE FUNCTION fixed_owner() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN RAISE EXCEPTION 'Нельзя сменить владельца'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER fixed_owner BEFORE UPDATE ON accounts FOR EACH ROW EXECUTE FUNCTION fixed_owner();
CREATE TRIGGER fixed_owner BEFORE UPDATE ON categories FOR EACH ROW EXECUTE FUNCTION fixed_owner();
CREATE FUNCTION validate_category() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='UPDATE' AND NEW.kind<>OLD.kind THEN RAISE EXCEPTION 'Нельзя сменить тип категории'; END IF;
  IF NEW.parent_id IS NOT NULL THEN
    IF NOT EXISTS (SELECT FROM categories WHERE id=NEW.parent_id AND kind=NEW.kind
      AND (user_id IS NULL OR user_id=NEW.user_id)) OR EXISTS (
      WITH RECURSIVE tree AS (
        SELECT id,parent_id FROM categories WHERE id=NEW.parent_id
        UNION SELECT c.id,c.parent_id FROM categories c JOIN tree t ON t.parent_id=c.id
      ) SELECT FROM tree WHERE id=NEW.id
    ) THEN RAISE EXCEPTION 'Недопустимый родитель категории' USING ERRCODE='23514'; END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER category_tree BEFORE INSERT OR UPDATE ON categories
  FOR EACH ROW EXECUTE FUNCTION validate_category();

-- Баланс включает переводы. Оборот исключает обе стороны перевода.
CREATE VIEW account_balances WITH (security_invoker=true) AS
SELECT a.id AS account_id,a.user_id,a.initial_balance+coalesce(sum(t.amount),0) AS balance
FROM accounts a LEFT JOIN user_settings u ON u.user_id=a.user_id
LEFT JOIN transactions t ON t.account_id=a.id AND
 (t.booked_at AT TIME ZONE coalesce(u.timezone,'Europe/Moscow'))::date>=a.balance_date
GROUP BY a.id;

CREATE VIEW analytic_entries WITH (security_invoker=true) AS
SELECT a.user_id,t.account_id,t.id AS transaction_id,t.booked_at,
       coalesce(s.category_id,t.category_id) AS category_id,coalesce(s.amount,t.amount) AS amount
FROM transactions t JOIN accounts a ON a.id=t.account_id
LEFT JOIN transaction_splits s ON s.transaction_id=t.id
WHERE NOT EXISTS (SELECT FROM transfers p WHERE p.debit_id=t.id OR p.credit_id=t.id);

CREATE VIEW goal_balances WITH (security_invoker=true) AS
SELECT g.user_id,g.id AS goal_id,g.initial_saved+coalesce(sum(c.amount),0) AS saved_amount
FROM goals g LEFT JOIN goal_contributions c ON c.goal_id=g.id GROUP BY g.id;

CREATE FUNCTION budget_mode_check() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.cut_pct > (SELECT max_cut_pct FROM planning_modes WHERE id=NEW.mode_id) THEN
    RAISE EXCEPTION 'Превышено ограничение режима' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER check_mode BEFORE INSERT OR UPDATE ON budgets FOR EACH ROW EXECUTE FUNCTION budget_mode_check();
COMMIT;
