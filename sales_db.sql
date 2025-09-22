CREATE DATABASE sales_db ;
USE sales_db;

DROP TABLE IF EXISTS Payments;
DROP TABLE IF EXISTS OrderDetails;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Customers;


CREATE TABLE Customers (
    customer_id INT PRIMARY KEY,
    full_name VARCHAR(100),
    email VARCHAR(100) UNIQUE,
    phone_number VARCHAR(20),
    city VARCHAR(50),
    join_date DATE
);

CREATE TABLE Products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    price DECIMAL(10,2),
    stock_quantity INT
);

CREATE TABLE Orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    order_total DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
);

CREATE TABLE OrderDetails (
    detail_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    price DECIMAL(10,2),
    FOREIGN KEY (order_id) REFERENCES Orders(order_id),
    FOREIGN KEY (product_id) REFERENCES Products(product_id)
);

CREATE TABLE Payments (
    payment_id INT PRIMARY KEY,
    order_id INT,
    amount DECIMAL(10,2),
    payment_date DATE,
    method VARCHAR(20),
    FOREIGN KEY (order_id) REFERENCES Orders(order_id)
);


INSERT INTO Customers (customer_id, full_name, email, phone_number, city, join_date) VALUES
(1, 'Aarav Sharma', 'aarav@email.com', '9123456780', 'Delhi', '2023-01-10'),
(2, 'Priya Patel', 'priya@email.com', '9234567890', 'Mumbai', '2023-02-15'),
(3, 'Rohan Kumar', 'rohan@email.com', '9345678901', 'Bengaluru', '2023-03-20'),
(4, 'Sneha Gupta', 'sneha@email.com', '9456789012', 'Hyderabad', '2023-04-05'),
(5, 'Vikram Singh', 'vikram@email.com', '9567890123', 'Chennai', '2023-04-12');


INSERT INTO Products (product_id, product_name, category, price, stock_quantity) VALUES
(101, 'Laptop', 'Electronics', 800.00, 10),
(102, 'Headphones', 'Electronics', 50.00, 30),
(103, 'Coffee Maker', 'Home Appliances', 120.00, 5),
(104, 'Desk Chair', 'Furniture', 200.00, 8),
(105, 'Bookshelf', 'Furniture', 150.00, 6);


INSERT INTO Orders (order_id, customer_id, order_date, order_total) VALUES
(1001, 1, '2023-04-01', 850.00),
(1002, 2, '2023-04-05', 250.00),
(1003, 3, '2023-04-10', 120.00),
(1004, 1, '2023-05-02', 950.00);


INSERT INTO OrderDetails (detail_id, order_id, product_id, quantity, price) VALUES
(1, 1001, 101, 1, 800.00),
(2, 1001, 102, 1, 50.00),
(3, 1002, 104, 1, 200.00),
(4, 1002, 102, 1, 50.00),
(5, 1003, 103, 1, 120.00),
(6, 1004, 101, 1, 800.00),
(7, 1004, 105, 1, 150.00);


INSERT INTO Payments (payment_id, order_id, amount, payment_date, method) VALUES
(1, 1001, 850.00, '2023-04-01', 'Credit Card'),
(2, 1002, 250.00, '2023-04-05', 'PayPal'),
(3, 1003, 120.00, '2023-04-10', 'Debit Card'),
(4, 1004, 950.00, '2023-05-02', 'Credit Card');


START TRANSACTION;

INSERT INTO Orders (order_id, customer_id, order_date, order_total) VALUES 
(1005, 5, '2023-05-05', 200.00);

INSERT INTO OrderDetails (detail_id, order_id, product_id, quantity, price) VALUES 
(8, 1005, 104, 1, 200.00);

INSERT INTO Payments (payment_id, order_id, amount, payment_date, method) VALUES 
(5, 1005, 200.00, '2023-05-05', 'UPI');

COMMIT;


CREATE INDEX idx_customers_city ON Customers(city);
CREATE INDEX idx_orders_date ON Orders(order_date);


-- Basic Queries

SELECT * FROM Customers;

SELECT * FROM Products 
WHERE category = 'Electronics';

SELECT * FROM Orders 
WHERE order_date BETWEEN '2023-04-01' AND '2023-04-30';

SELECT c.full_name, SUM(o.order_total) AS total_spent
FROM Customers c
JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.full_name
ORDER BY total_spent DESC;

SELECT p.product_name, SUM(od.quantity) AS total_sold
FROM Products p
JOIN OrderDetails od ON p.product_id = od.product_id
GROUP BY p.product_name
ORDER BY total_sold DESC
LIMIT 1;

SELECT full_name
FROM Customers c
LEFT JOIN Orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

SELECT c.full_name, SUM(o.order_total) AS total_spent,
       RANK() OVER (ORDER BY SUM(o.order_total) DESC) AS spending_rank
FROM Customers c
JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.full_name;

WITH AvgOrder AS (
    SELECT AVG(order_total) AS avg_order FROM Orders
)
SELECT o.order_id, o.order_total,
       CASE WHEN o.order_total > (SELECT avg_order FROM AvgOrder)
            THEN 'Above Average' ELSE 'Below Average' END AS comparison
FROM Orders o;

WITH RECURSIVE dates AS (
    SELECT DATE('2023-04-01') AS day
    UNION ALL
    SELECT DATE_ADD(day, INTERVAL 1 DAY)
    FROM dates
    WHERE day < '2023-04-30'
)
SELECT d.day, COALESCE(SUM(o.order_total),0) AS daily_sales
FROM dates d
LEFT JOIN Orders o ON d.day = o.order_date
GROUP BY d.day;


DELIMITER //

CREATE TRIGGER update_stock_after_insert
AFTER INSERT ON OrderDetails
FOR EACH ROW
BEGIN
    UPDATE Products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;
END //

DELIMITER ;


-- Analytical Queries with Comments

-- Top 3 products per category by sales to identify best sellers
SELECT category, product_name, total_sales
FROM (
    SELECT p.category, p.product_name,
           SUM(od.quantity * od.price) AS total_sales,
           RANK() OVER (PARTITION BY p.category ORDER BY SUM(od.quantity * od.price) DESC) AS rnk
    FROM Products p
    JOIN OrderDetails od ON p.product_id = od.product_id
    GROUP BY p.category, p.product_name
) ranked
WHERE rnk <= 3;

-- Most loyal customers by number of orders
SELECT c.full_name, COUNT(o.order_id) AS total_orders
FROM Customers c
LEFT JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.full_name
ORDER BY total_orders DESC
LIMIT 3;

-- Products low in stock to monitor inventory
SELECT product_name, stock_quantity
FROM Products
WHERE stock_quantity <= 5
ORDER BY stock_quantity ASC;

-- Total sales by city to understand regional performance
SELECT c.city, SUM(o.order_total) AS city_sales
FROM Customers c
JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.city
ORDER BY city_sales DESC;

-- Payment method distribution to analyze popular payment types
 

-- Unsold products to identify items that never got ordered
SELECT p.product_name, p.category
FROM Products p
LEFT JOIN OrderDetails od ON p.product_id = od.product_id
WHERE od.detail_id IS NULL;
