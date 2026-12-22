BEGIN;
INSERT INTO planning_modes(code, name, default_cut_pct, max_cut_pct) VALUES
 ('comfort','Комфортный',0,0), ('balanced','Сбалансированный',10,10),
 ('economy','Экономный',20,20), ('maximum','Максимальные накопления',35,35),
 ('target','Целевой',NULL,35), ('custom','Индивидуальный',15,100);
INSERT INTO banks(code,name) VALUES ('sber','Сбербанк');
INSERT INTO regions(code,name) VALUES ('RU','Россия'),('RU-MOW','Москва'),('RU-ULY','Ульяновская область');
INSERT INTO categories(name,kind,color,icon)
SELECT name,'expense','#467491','folder' FROM unnest(ARRAY[
'Продукты','Питание вне дома','Жильё','Транспорт','Автомобиль','Здоровье','Красота и уход',
'Одежда и обувь','Образование','Развлечения','Путешествия','Спорт','Связь и интернет',
'Подписки','Дом','Домашние животные','Дети','Подарки','Финансовые услуги','Налоги и штрафы',
'Благотворительность','Прочее']) AS name;
INSERT INTO categories(name,kind,color,icon)
SELECT name,'income','#325B78','wallet' FROM unnest(ARRAY['Зарплата','Премии','Подработка',
'Проценты по вкладам','Кешбэк','Подарки','Социальные выплаты','Прочие доходы']) AS name;
INSERT INTO categories(parent_id,name,kind)
SELECT c.id,v.child,'expense' FROM (VALUES
 ('Дом','Бытовая химия'),('Транспорт','Такси'),('Транспорт','Общественный транспорт'),
 ('Продукты','Супермаркеты'),('Питание вне дома','Кафе'),('Жильё','Аренда'),('Жильё','ЖКХ'),
 ('Здоровье','Аптеки'),('Домашние животные','Корм')) AS v(parent,child)
JOIN categories c ON c.name=v.parent AND c.kind='expense';
COMMIT;
