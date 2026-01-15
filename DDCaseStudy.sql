DROP TABLE IF EXISTS [dbo].[DDMembers]
CREATE TABLE [dbo].[DDMembers] (
    CustomerID VARCHAR(1),
    JoinDate DATE,
)

INSERT INTO [dbo].[DDMembers]
(CustomerID, JoinDate)
VALUES
('A', '2021-01-07'),
('B', '2021-01-09')

--small check
SELECT * 
FROM [dbo].[DDMembers]


DROP TABLE IF EXISTS [dbo].[DDMenu]
CREATE TABLE [dbo].[DDMenu] (
    ProductID INT,
    ProductName VARCHAR(5),
    Price INT
)

INSERT INTO [dbo].[DDMenu]
(ProductID, ProductName, Price)
VALUES 
(1, 'sushi', 10),
(2, 'curry', 15),
(3, 'ramen', 12)

--small check
SELECT * 
FROM [dbo].[DDMenu]

DROP TABLE IF EXISTS [dbo].[DDSales]
CREATE TABLE [dbo].[DDSales] (
    CustomerID VARCHAR(1),
    ProductID INT,
    OrderDate DATE 
)

INSERT INTO [dbo].[DDSales]
(CustomerID, OrderDate, ProductID)
VALUES
('A', '2021-01-01', 1),
('A', '2021-01-01', 2),
('A', '2021-01-07', 2),
('A', '2021-01-10', 3),
('A', '2021-01-11', 3),
('A', '2021-01-11', 3),
('B', '2021-01-01', 2),
('B', '2021-01-02', 2),
('B', '2021-01-04', 1),
('B', '2021-01-11', 1),
('B', '2021-01-16', 3),
('B', '2021-02-01', 3),
('C', '2021-01-01', 3),
('C', '2021-01-01', 3),
('C', '2021-01-07', 3)

--small check
SELECT * 
FROM [dbo].[DDSales]

--amount each customer spent in the restaurant
--in total
SELECT s.CustomerID, SUM(Price) AS total_spent
FROM [dbo].[DDSales] AS s 
INNER JOIN [dbo].[DDMenu] AS m 
ON s.ProductID=m.ProductID
GROUP BY s.CustomerID

--how many days each customer
--visited the restaurant
SELECT CustomerID, COUNT(DISTINCT OrderDate) AS days_
FROM [dbo].[DDSales] 
GROUP BY CustomerID

--first item purchased by each customer
--dont know a little weird


-- First order date per customer
WITH FirstDate AS (
    SELECT CustomerID, MIN(OrderDate) AS FirstOrderDate
    FROM [dbo].[DDSales]
    GROUP BY CustomerID
)
SELECT s.CustomerID, s.OrderDate, s.ProductID, m.ProductName
FROM [dbo].[DDSales] AS s
JOIN FirstDate AS fd
  ON fd.CustomerID = s.CustomerID
 AND fd.FirstOrderDate = s.OrderDate
JOIN [dbo].[DDMenu] AS m
  ON m.ProductID = s.ProductID
ORDER BY s.CustomerID, s.OrderDate, s.ProductID;


--most purchased item 
--and how many times it was purchased by each customer
WITH CTE_COUNT AS (
    SELECT ProductID, COUNT(*) AS total_count
    FROM [dbo].[DDSales] AS s 
    GROUP BY ProductID
),
CTE_TOP AS (
    SELECT * 
    FROM CTE_COUNT
    WHERE total_count = (
        SELECT MAX(total_count) 
        FROM CTE_COUNT
    )
) 
SELECT CustomerID, s.ProductID, COUNT(s.ProductID) AS total_count
FROM [dbo].[DDSales] AS s 
INNER JOIN CTE_TOP 
ON s.ProductID=CTE_TOP.ProductID
GROUP BY CustomerID, s.ProductID 
ORDER BY CustomerID, s.ProductID

--most popular item for each customer
WITH CTE_GROUPED AS (
    SELECT CustomerID, ProductID, COUNT(*) AS total_count 
    FROM [dbo].[DDSales] AS s 
    GROUP BY CustomerID, ProductID
),
CTE_RNK AS (
    SELECT * ,
    DENSE_RANK() OVER(PARTITION BY CustomerID ORDER BY total_count DESC) AS Rnk
    FROM CTE_GROUPED
)
SELECT CustomerID, ProductID AS MostPopularItem
FROM CTE_RNK
WHERE Rnk=1

--first item purchased by the customer
--after they became a member
WITH CTE_RNK AS (
SELECT 
    s.CustomerID, 
    s.ProductID, 
    s.OrderDate,
    m.JoinDate,
    DENSE_RANK() OVER(PARTITION BY s.CustomerID ORDER BY s.OrderDate) AS Rnk
FROM [dbo].[DDSales] AS s 
INNER JOIN [dbo].[DDMembers] AS m 
ON s.CustomerID=m.CustomerID AND s.OrderDate>=m.JoinDate
) 
SELECT CustomerID, ProductID AS FirstProductBoughtAfterJoining
FROM CTE_RNK 
WHERE Rnk=1

--which item was purchased before they became a member
WITH CTE_RNK AS (
    SELECT s.CustomerID, ProductID, OrderDate, JoinDate,
    DENSE_RANK() OVER(PARTITION BY s.CustomerID ORDER BY s.OrderDate DESC) AS Rnk
    FROM [dbo].[DDSales] AS s 
    INNER JOIN [dbo].[DDMembers] AS m 
    ON s.CustomerID=m.CustomerID AND s.OrderDate<m.JoinDate
) 
SELECT CustomerID, ProductID
FROM CTE_RNK
WHERE Rnk=1

--total items and amount
--of each customer before they became a member
SELECT s.CustomerID, COUNT(*) AS total_orders
FROM [dbo].[DDSales] AS s 
INNER JOIN [dbo].[DDMembers] AS m 
ON s.CustomerID=m.CustomerID AND s.OrderDate<m.JoinDate
GROUP BY s.CustomerID

--points gained by each customer
--after their purchases
SELECT 
    s.CustomerID, 
    SUM(
        CASE WHEN m.ProductName='Sushi' THEN 2*m.Price
        ELSE m.Price
        END 
    ) AS total_points
FROM [dbo].[DDSales] AS s 
INNER JOIN [dbo].[DDMenu] AS m 
ON s.ProductID=m.ProductID
GROUP BY s.CustomerID

--total points by each customer
--by the end of january
--if in the first week after joining
--customer gets 2x multiplier on every item

WITH CTE_GROUPED AS (
    SELECT 
        s.CustomerID,           
        s.ProductID,            
        s.OrderDate,
        m.ProductName,
        m.Price,
        c.JoinDate
 
    FROM [dbo].[DDSales] AS s 
    INNER JOIN [dbo].[DDMenu] AS m 
    ON s.ProductID=m.ProductID
    LEFT JOIN [dbo].[DDMembers] AS c 
    ON s.CustomerID=c.CustomerID
) 
SELECT CustomerID, 
SUM(
    CASE 
        WHEN JoinDate IS NOT NULL
        AND OrderDate >= JoinDate
        AND OrderDate < DATEADD(DAY, 7, JoinDate) THEN 2 * Price

        -- Otherwise sushi is 2×
        WHEN ProductID = 1 THEN 2 * Price

        -- Everything else 1×
        ELSE Price 
    END
) AS total_points
FROM CTE_GROUPED

WHERE OrderDate >= '2021-01-01'
AND OrderDate <  '2021-02-01'
GROUP BY CustomerID