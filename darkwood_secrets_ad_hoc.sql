/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: 
 * Дата: 
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков
-- 1.1. Доля платящих пользователей по всем данным:
WITH users_money AS (
	SELECT
		COUNT(id) AS users_pay,
		(SELECT COUNT(id) FROM fantasy.users) AS total_users -- общее количество игроков, зарегистрированных в игре;
	FROM fantasy.users
	WHERE payer = 1
) 
SELECT 
	total_users, -- общее количество игроков, зарегистрированных в игре;
	users_pay, -- количество платящих игроков;
	ROUND((users_pay :: numeric / total_users),2) AS share_money --доля платящих игроков от общего количества пользователей, зарегистрированных в игре.
FROM users_money;
-- 1.2. Доля платящих пользователей в разрезе расы персонажа:
WITH date_race_users_pay AS (
SELECT 
	r.race,
	COUNT(u.id) AS users_pay 
FROM fantasy.race AS r
JOIN fantasy.users AS u USING(race_id)
WHERE payer = 1
GROUP BY r.race
), -- количество платящих игроков конретной расы;
date_race_users_all AS (
	SELECT
		r.race,
		COUNT(u.id) AS users_all
	FROM fantasy.race AS r
	JOIN fantasy.users AS u USING(race_id)
	GROUP BY r.race
) -- общее количество зарегистрированных игроков конкретной расы;
SELECT 
	u.race,
	u.users_pay,
	a.users_all,
	ROUND((users_pay :: numeric / users_all), 2) AS share_money -- доля платящих игроков среди всех зарегистрированных игроков конретной расы.
FROM date_race_users_pay AS u
JOIN date_race_users_all AS a USING(race);
-- Задача 2. Исследование внутриигровых покупок
-- 2.1. Статистические показатели по полю amount:
SELECT 
	COUNT(amount) AS count_amo, -- общее количество покупок;
	SUM(amount) AS sum_am, -- суммарная стоимость всех покупок;
	MIN(amount) AS min_am, -- минимальная стоимость покупки;
	MAX(amount) AS max_am, -- максимальная стоимость покупки;
	ROUND(AVG(amount) :: NUMERIC,2) AS avg_am, -- среднее значение
	PERCENTILE_DISC(0.5)
	WITHIN GROUP(ORDER BY amount) AS med_am, -- медиана 
	ROUND(STDDEV(amount) :: NUMERIC,2) AS dev_am -- стандартное отклонение
FROM fantasy.events;
-- 2.2: Аномальные нулевые покупки:
-- Напишите ваш запрос здесь
WITH null_money AS (
SELECT 
	COUNT(amount) AS null_pay,
	(SELECT COUNT (amount) FROM fantasy.events) AS all_pay -- количество покупок всего
FROM fantasy.events
WHERE amount = 0
) -- количество покупок с нулевой стоимостью
SELECT 
	null_pay, 
	ROUND((null_pay :: numeric / all_pay), 4) AS share_null_pay -- доля покупок с нулевой стоимость от общего числа покупок
FROM null_money;
-- 2.3: Популярные эпические предметы:
-- Напишите ваш запрос здесь
WITH transaction_all AS (
SELECT 
	it.game_items,
	COUNT(ev.transaction_id) AS total_transaction 
FROM fantasy.users AS us 
JOIN fantasy.events AS ev USING(id)
JOIN fantasy.items AS it USING(item_code)
WHERE ev.amount > 0
GROUP BY it.game_items
), -- общее количество внутриигровых продаж (без нулевой стоимости)
users_payer AS (
	SELECT 
		it.game_items,
		COUNT(DISTINCT id) AS users_payer
	FROM fantasy.users AS us
	JOIN fantasy.events AS ev USING(id)
	JOIN fantasy.items AS it USING(item_code)
	WHERE ev.amount > 0
	GROUP BY it.game_items
), -- количество уникальных игроков, которые купили тот или иной предмет (без нулевой стоимости)
users_all AS (
	SELECT 
		DISTINCT game_items,
		(SELECT COUNT(DISTINCT u.id) FROM fantasy.users AS u JOIN fantasy.events AS ev USING(id) WHERE ev.amount > 0) AS users_pay_all 
	FROM fantasy.items 
) -- количество уникальных игроков в общем и целом, которые купили тот или иной предмет (без нулевой стоимости)
SELECT
	DISTINCT it.game_items,
	a.total_transaction, -- Количество внутриигровых продаж разделенное по предметам
	a.total_transaction :: numeric / (SELECT COUNT(transaction_id) FROM fantasy.events) AS share_users_relatively, -- долей продажи каждого предмета от всех продаж
	p.users_payer :: numeric / us.users_pay_all AS share_users -- Доля игроков, которые хотя бы раз покупали этот предмет, от общего числа внутриигровых покупателей.
FROM fantasy.items AS it 
JOIN fantasy.events AS ev USING(item_code)
JOIN transaction_all AS a USING(game_items)
JOIN users_payer AS p USING(game_items)
JOIN users_all AS us USING(game_items)
ORDER BY a.total_transaction DESC;
-- Часть 2. Решение ad hoc-задачи
-- Задача: Зависимость активности игроков от расы персонажа:
WITH count_users AS (
	SELECT
		r.race,
		COUNT(us.id) AS users_all
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	GROUP BY r.race
), -- общее количество зарегистрированных игроков по расам 
count_users_payer_1 AS (
	SELECT 
		r.race,
		COUNT(DISTINCT ev.id) AS users_payer
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	JOIN fantasy.events AS ev USING(id)
	WHERE ev.amount > 0
	GROUP BY r.race
), -- количество игроков, которые совершали внутриигровые покупки
count_users_payer_2 AS (
	SELECT
		DISTINCT r.race,
		pa1.users_payer,
		ROUND(pa1.users_payer :: numeric / us1.users_all, 2) AS share_users_payer -- доля от общего количества зарегистрированных игроков
		-- ИСПРАВЛЕНО (корректировка №1) 
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	JOIN count_users_payer_1 AS pa1 USING(race)
	JOIN count_users AS us1 USING (race)
),
count_users_money AS (
	SELECT 
		r.race,
		COUNT(DISTINCT us.id) AS users_money
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	JOIN fantasy.events AS ev USING(id)
	WHERE us.payer = 1 AND ev.amount > 0
	GROUP BY r.race
), -- количество платящих игроков
share_users_money AS (
	SELECT 
		DISTINCT r.race,
		users_money, -- количество платящих игроков
		users_payer, -- количество игроков, которые совершали внутриигровые покупки
		ROUND(m.users_money :: numeric / p1.users_payer,2)  AS share_money_payer -- доля платящих игроков среди игроков, которые совершили внутриигровые покупки;
	FROM fantasy.race AS r
	JOIN count_users_payer_1 AS p1 USING(race)
	JOIN count_users_money  AS m USING (race)
),
purchases_count AS (
	SELECT
		r.race,
		COUNT(ev.transaction_id) AS count_purchases,
		SUM(ev.amount) AS sum_purchases
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	JOIN fantasy.events AS ev USING (id)
	WHERE ev.amount > 0
	GROUP BY r.race
), -- ДОБАВЛЕНО
avg_users_payers AS (
	SELECT 
		DISTINCT r.race,
		ROUND(c.count_purchases :: numeric / p1.users_payer, 1) AS avg_count_users_payer, --среднее количество покупок на одного игрока, совершившего внутриигровые покупки;
		-- ИСПРАВЛЕНО
		ROUND(c.sum_purchases :: numeric / c.count_purchases, 2) AS avg_avg_users_payer, -- средняя стоимость одной покупки на одного игрока, совершившего внутриигровые покупки;
		-- ИСПРАВЛЕНО
		ROUND(c.sum_purchases :: numeric / p1.users_payer, 2) AS avg_sum_users_payer -- средняя суммарная стоимость всех покупок на одного игрока, совершившего внутриигровые покупки.
		-- ИСПРАВЛЕНО
	FROM fantasy.race AS r
	JOIN fantasy.users AS us USING(race_id)
	JOIN fantasy.events AS ev USING(id) 
	JOIN count_users_payer_1 AS p1 USING(race)
	JOIN purchases_count AS c USING(race)
)
SELECT
	DISTINCT r.race,
	us.users_all, -- общее количество зарегистрированных игроков;
	p1.users_payer, -- количество игроков, которые совершают внутриигровые покупки
	p2.share_users_payer, -- доля игроков, совершавших внутриигровые покупки, от общего количества зарегистрированных игроков;
	m.share_money_payer, -- доля платящих игроков среди игроков, которые совершили внутриигровые покупки;
	av.avg_count_users_payer, -- среднее количество покупок на одного игрока, совершившего внутриигровые покупки;
	av.avg_avg_users_payer, -- средняя стоимость одной покупки на одного игрока, совершившего внутриигровые покупки;
	av.avg_sum_users_payer -- средняя суммарная стоимость всех покупок на одного игрока, совершившего внутриигровые покупки.
FROM count_users AS us
JOIN fantasy.race AS r USING(race)
JOIN count_users_payer_1 AS p1 USING(race)
JOIN count_users_payer_2 AS p2 USING(race)
JOIN share_users_money AS m USING(race)
JOIN avg_users_payers AS av USING(race)
ORDER BY us.users_all DESC

