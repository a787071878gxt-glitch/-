
CREATE DATABASE IF NOT EXISTS ecommerce_analysis DEFAULT CHARACTER SET utf8mb4;
USE ecommerce_analysis;

DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
    user_id INT PRIMARY KEY,          
    register_date DATE,               
    city VARCHAR(50)                  
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,         
    user_id INT,                      
    order_date DATE,                  
    amount DECIMAL(10, 2),            
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);


INSERT INTO users (user_id, register_date, city)
SELECT 
    n,
    DATE_SUB(CURDATE(), INTERVAL FLOOR(RAND() * 30) DAY),
    ELT(FLOOR(1 + RAND() * 3), 'Beijing', 'Shanghai', 'Guangzhou')
FROM (
    SELECT @row := @row + 1 AS n
    FROM information_schema.columns c1, information_schema.columns c2, (SELECT @row := 0) r
    LIMIT 1000
) AS numbers;

INSERT INTO orders (order_id, user_id, order_date, amount)
SELECT 
    n,
    FLOOR(1 + RAND() * 1000),  -- 随机分配给 1-1000 号用户
    DATE_ADD(DATE_SUB(CURDATE(), INTERVAL 30 DAY), INTERVAL FLOOR(RAND() * 30) DAY),
    ROUND(RAND() * 500, 2)     -- 随机金额 0-500
FROM (
    SELECT @row2 := @row2 + 1 AS n
    FROM information_schema.columns c1, information_schema.columns c2, (SELECT @row2 := 0) r
    LIMIT 3000
) AS numbers;

-- 分析 1：每日新增用户数趋势
SELECT 
    register_date AS register_date, 
    COUNT(user_id) AS new_user_count
FROM users
GROUP BY register_date
ORDER BY register_date;
-- 分析 2：各城市次日留存率对比
SELECT 
    u.city AS city,
    COUNT(DISTINCT u.user_id) AS new_user_count,
    COUNT(DISTINCT CASE WHEN DATEDIFF(o.order_date, u.register_date) = 1 THEN u.user_id END) AS next_day_retention_count,
    -- 使用 NULLIF 防止除以 0，别名用英文避免语法报错
    COALESCE(ROUND(
        COUNT(DISTINCT CASE WHEN DATEDIFF(o.order_date, u.register_date) = 1 THEN u.user_id END) * 100.0 
        / NULLIF(COUNT(DISTINCT u.user_id), 0), 
    2), 0.00) AS next_day_retention_rate_pct
FROM users u
LEFT JOIN orders o ON u.user_id = o.user_id
GROUP BY u.city
ORDER BY next_day_retention_rate_pct DESC;
-- 分析 3：整体次日、7日、30日留存率概览
SELECT 
    COUNT(DISTINCT u.user_id) AS total_new_users,
    ROUND(COUNT(DISTINCT CASE WHEN DATEDIFF(o.order_date, u.register_date) = 1 THEN u.user_id END) * 100.0 / COUNT(DISTINCT u.user_id), 2) AS retention_1day_pct,
    ROUND(COUNT(DISTINCT CASE WHEN DATEDIFF(o.order_date, u.register_date) = 7 THEN u.user_id END) * 100.0 / COUNT(DISTINCT u.user_id), 2) AS retention_7day_pct,
    ROUND(COUNT(DISTINCT CASE WHEN DATEDIFF(o.order_date, u.register_date) = 30 THEN u.user_id END) * 100.0 / COUNT(DISTINCT u.user_id), 2) AS retention_30day_pct
FROM users u
LEFT JOIN orders o ON u.user_id = o.user_id;