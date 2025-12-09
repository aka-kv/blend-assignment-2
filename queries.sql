-- ============================================================================
-- ANALYTICAL SQL QUERIES - RETAIL SALES DATABASE
-- ============================================================================
-- Database: SQLite (retail_sales.db)
-- Purpose: Business intelligence and data analysis
-- Assignment Requirements: 3 main analytical queries
-- ============================================================================

-- ============================================================================
-- QUERY 1: Top-Selling Product by Month
-- ============================================================================
-- Business Question: Which product sells the most units each month?
-- Required Technique: JOIN + GROUP BY
-- ============================================================================

SELECT 
    strftime('%Y-%m', o.OrderDate) AS Month,
    strftime('%B %Y', o.OrderDate) AS MonthName,
    p.Style AS TopSellingProduct,
    p.Category,
    SUM(od.Quantity) AS TotalQuantitySold,
    ROUND(SUM(od.LineTotal), 2) AS TotalRevenue,
    COUNT(DISTINCT o.OrderID) AS NumberOfOrders
FROM OrderDetails od
INNER JOIN Orders o ON od.OrderID = o.OrderID
INNER JOIN Products p ON od.ProductID = p.ProductID
GROUP BY strftime('%Y-%m', o.OrderDate), p.Style, p.Category
HAVING SUM(od.Quantity) = (
    SELECT MAX(MonthlyQuantity)
    FROM (
        SELECT SUM(od2.Quantity) AS MonthlyQuantity
        FROM OrderDetails od2
        INNER JOIN Orders o2 ON od2.OrderID = o2.OrderID
        INNER JOIN Products p2 ON od2.ProductID = p2.ProductID
        WHERE strftime('%Y-%m', o2.OrderDate) = strftime('%Y-%m', o.OrderDate)
        GROUP BY p2.Style
    )
)
ORDER BY Month;

-- ============================================================================
-- QUERY 2: Sales by Region using JOIN + GROUP BY
-- ============================================================================
-- Business Question: What are total sales by region/category?
-- Required Technique: JOIN + GROUP BY
-- Note: Dataset doesn't have explicit region, using Product Category as proxy
-- ============================================================================

SELECT 
    p.Category AS Region_Category,
    COUNT(DISTINCT o.OrderID) AS TotalOrders,
    COUNT(DISTINCT o.CustomerID) AS UniqueCustomers,
    SUM(od.Quantity) AS TotalUnitsSold,
    ROUND(SUM(od.LineTotal), 2) AS TotalRevenue,
    ROUND(AVG(od.UnitPrice), 2) AS AverageUnitPrice,
    ROUND(AVG(o.TotalAmount), 2) AS AverageOrderValue,
    ROUND(SUM(od.LineTotal) * 100.0 / 
        (SELECT SUM(LineTotal) FROM OrderDetails), 2) AS RevenuePercentage
FROM OrderDetails od
INNER JOIN Orders o ON od.OrderID = o.OrderID
INNER JOIN Products p ON od.ProductID = p.ProductID
GROUP BY p.Category
HAVING SUM(od.LineTotal) > 0
ORDER BY TotalRevenue DESC;

-- ============================================================================
-- QUERY 3: Customers with Total Spend > Threshold (Using Subqueries)
-- ============================================================================
-- Business Question: Find high-value customers spending more than $100,000
-- Required Technique: Subqueries
-- Threshold: $100,000
-- ============================================================================

-- Main query with subquery to calculate customer spending
SELECT 
    c.CustomerID,
    c.CustomerName,
    (
        SELECT COUNT(o.OrderID)
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID
    ) AS TotalOrders,
    (
        SELECT ROUND(SUM(od.LineTotal), 2)
        FROM Orders o
        INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
        WHERE o.CustomerID = c.CustomerID
    ) AS TotalSpend,
    (
        SELECT ROUND(AVG(o.TotalAmount), 2)
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID
    ) AS AverageOrderValue,
    (
        SELECT MIN(o.OrderDate)
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID
    ) AS FirstOrderDate,
    (
        SELECT MAX(o.OrderDate)
        FROM Orders o
        WHERE o.CustomerID = c.CustomerID
    ) AS LastOrderDate
FROM Customers c
WHERE c.CustomerID IN (
    SELECT o.CustomerID
    FROM Orders o
    INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
    GROUP BY o.CustomerID
    HAVING SUM(od.LineTotal) > 100000
)
ORDER BY TotalSpend DESC;

-- ============================================================================
-- END OF REQUIRED QUERIES
-- ============================================================================
