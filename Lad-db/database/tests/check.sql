-- Временные записи удаляются откатом. Запускать в тестовой базе.
BEGIN;
INSERT INTO users(id,email,password_hash,display_name,email_verified_at) VALUES
 ('10000000-0000-0000-0000-000000000001','anna@example.invalid','test','Анна',now()),
 ('20000000-0000-0000-0000-000000000002','test@example.invalid','test','Тест',NULL);
INSERT INTO accounts(user_id,bank_id,name,account_type,balance_date)
SELECT id,(SELECT id FROM banks WHERE code='sber'),'Скрытый','debit','2026-01-01' FROM users WHERE email='test@example.invalid';
SET LOCAL ROLE lad_client;
SET LOCAL lad.user_id='20000000-0000-0000-0000-000000000002';
DO $$
BEGIN
 IF EXISTS(SELECT FROM accounts) THEN RAISE EXCEPTION 'Доступ без подтверждения'; END IF;
END $$;
SET LOCAL lad.user_id='10000000-0000-0000-0000-000000000001';
DO $$
DECLARE
 a uuid; b uuid; bank uuid; tx uuid; d uuid; c uuid; food uuid; home uuid; imp uuid;
BEGIN
 IF EXISTS(SELECT FROM accounts) THEN RAISE EXCEPTION 'Виден чужой счёт'; END IF;
 SELECT id INTO bank FROM banks WHERE code='sber';
 SELECT id INTO food FROM categories WHERE name='Продукты';
 SELECT id INTO home FROM categories WHERE name='Бытовая химия';
 IF (SELECT count(*) FROM planning_modes)<>6 THEN RAISE EXCEPTION 'Режимы'; END IF;
 INSERT INTO accounts(user_id,bank_id,name,account_type,balance_date,initial_balance)
 VALUES(active_user_id(),bank,'Основной','debit','2026-01-01',10000) RETURNING id INTO a;
 INSERT INTO accounts(user_id,bank_id,name,account_type,balance_date)
 VALUES(active_user_id(),bank,'Резерв','savings','2026-01-01') RETURNING id INTO b;
 INSERT INTO statement_imports(account_id,file_name,file_hash,status,rows_total,rows_imported)
 VALUES(a,'example.pdf','file1','completed',1,1) RETURNING id INTO imp;
 BEGIN
  INSERT INTO statement_imports(account_id,file_name,file_hash) VALUES(a,'copy.pdf','file1');
  RAISE EXCEPTION 'Повторный файл';
 EXCEPTION WHEN unique_violation THEN NULL; END;
 BEGIN
  INSERT INTO transactions(account_id,import_id,booked_at,amount,description,is_manual)
  VALUES(b,imp,'2026-02-01',-5000,'Чужой импорт',false);
  RAISE EXCEPTION 'Неверный счёт';
 EXCEPTION WHEN foreign_key_violation THEN NULL; END;
 INSERT INTO transactions(account_id,import_id,booked_at,amount,description,is_manual,category_source)
 VALUES(a,imp,'2026-02-01',-5000,'Магазин',false,'split') RETURNING id INTO tx;
 INSERT INTO transaction_splits(transaction_id,category_id,amount) VALUES(tx,food,-3200),(tx,home,-1800);
 INSERT INTO transactions(account_id,booked_at,amount,description) VALUES(a,'2026-02-02',-2000,'Перевод') RETURNING id INTO d;
 INSERT INTO transactions(account_id,booked_at,amount,description) VALUES(b,'2026-02-02',2000,'Перевод') RETURNING id INTO c;
 INSERT INTO transfers(debit_id,credit_id) VALUES(d,c);
 SET CONSTRAINTS ALL IMMEDIATE;
 IF (SELECT sum(amount) FROM analytic_entries) IS DISTINCT FROM -5000::numeric OR
    (SELECT count(*) FROM analytic_entries)<>2 THEN RAISE EXCEPTION 'Двойной учёт'; END IF;
 IF (SELECT balance FROM account_balances WHERE account_id=a) IS DISTINCT FROM 3000::numeric OR
    (SELECT balance FROM account_balances WHERE account_id=b) IS DISTINCT FROM 2000::numeric THEN RAISE EXCEPTION 'Баланс'; END IF;
 BEGIN
  UPDATE transaction_splits SET amount=-3199.99 WHERE transaction_id=tx AND category_id=food;
  RAISE EXCEPTION 'Неверная сумма частей';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  UPDATE transactions SET amount=1999 WHERE id=c;
  RAISE EXCEPTION 'Неверный перевод';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  INSERT INTO accounts(user_id,bank_id,name,account_type,balance_date)
  VALUES(active_user_id(),bank,'Наличные','cash',current_date);
  RAISE EXCEPTION 'Наличные';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  INSERT INTO category_rules(user_id,category_id,pattern) VALUES('20000000-0000-0000-0000-000000000002',food,'Тест');
  RAISE EXCEPTION 'Запись от другого пользователя';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT 'LAD_TESTS_OK' AS result;
ROLLBACK;

