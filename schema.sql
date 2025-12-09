-- ============================================================================
-- INTERNATIONAL SALES DATABASE SCHEMA
-- ============================================================================
-- Database: SQLite
-- Purpose: Normalized retail sales database (3NF)
-- Author: Database Design Assignment
-- Date: December 2025
-- ============================================================================

-- Drop tables if they exist (for clean recreation)
DROP TABLE IF EXISTS OrderDetails;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Customers;

-- ============================================================================
-- TABLE 1: Customers
-- ============================================================================
-- Purpose: Store unique customer information
-- Primary Key: CustomerID
-- ============================================================================

CREATE TABLE Customers (
    CustomerID INTEGER PRIMARY KEY AUTOINCREMENT,
    CustomerName VARCHAR(255) NOT NULL UNIQUE,
    FirstOrderDate DATE,
    TotalOrders INTEGER DEFAULT 0,
    CreatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Index for faster customer lookups
CREATE INDEX idx_customer_name ON Customers(CustomerName);

-- ============================================================================
-- TABLE 2: Products
-- ============================================================================
-- Purpose: Store product catalog with style, size, and SKU information
-- Primary Key: ProductID
-- Business Rule: SKU is unique (Style + Region/Color + Size combination)
-- ============================================================================

CREATE TABLE Products (
    ProductID INTEGER PRIMARY KEY AUTOINCREMENT,
    Style VARCHAR(100) NOT NULL,
    Size VARCHAR(50) NOT NULL,
    SKU VARCHAR(150),
    BasePrice DECIMAL(10, 2),
    Category VARCHAR(100),
    CreatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Ensure the combination of Style, Size, and SKU is unique
    CONSTRAINT unique_product UNIQUE (Style, Size, SKU)
);

-- Indexes for common query patterns
CREATE INDEX idx_product_style ON Products(Style);
CREATE INDEX idx_product_sku ON Products(SKU);
CREATE INDEX idx_product_size ON Products(Size);

-- ============================================================================
-- TABLE 3: Orders
-- ============================================================================
-- Purpose: Store order header information
-- Primary Key: OrderID
-- Foreign Key: CustomerID references Customers
-- Business Rule: One customer can have many orders
-- ============================================================================

CREATE TABLE Orders (
    OrderID INTEGER PRIMARY KEY AUTOINCREMENT,
    CustomerID INTEGER NOT NULL,
    OrderDate DATE NOT NULL,
    OrderMonth DATE,
    TotalAmount DECIMAL(12, 2) DEFAULT 0,
    TotalItems INTEGER DEFAULT 0,
    CreatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign Key Constraint
    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- Indexes for temporal and customer queries
CREATE INDEX idx_order_customer ON Orders(CustomerID);
CREATE INDEX idx_order_date ON Orders(OrderDate);
CREATE INDEX idx_order_month ON Orders(OrderMonth);

-- ============================================================================
-- TABLE 4: OrderDetails
-- ============================================================================
-- Purpose: Store individual line items for each order
-- Primary Key: OrderDetailID
-- Foreign Keys: OrderID, ProductID
-- Business Rule: One order can have many line items (OrderDetails)
-- ============================================================================

CREATE TABLE OrderDetails (
    OrderDetailID INTEGER PRIMARY KEY AUTOINCREMENT,
    OrderID INTEGER NOT NULL,
    ProductID INTEGER NOT NULL,
    Quantity INTEGER NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(10, 2) NOT NULL CHECK (UnitPrice >= 0),
    LineTotal DECIMAL(12, 2) NOT NULL,
    CreatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign Key Constraints
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- Indexes for join queries and analytics
CREATE INDEX idx_orderdetail_order ON OrderDetails(OrderID);
CREATE INDEX idx_orderdetail_product ON OrderDetails(ProductID);

-- ============================================================================
-- NORMALIZATION NOTES
-- ============================================================================
-- This schema is in 3rd Normal Form (3NF):
--
-- 1NF (First Normal Form):
--    ✓ All attributes contain atomic values
--    ✓ Each column contains values of a single type
--    ✓ Each column has a unique name
--    ✓ Primary keys are defined for all tables
--
-- 2NF (Second Normal Form):
--    ✓ All non-key attributes are fully functionally dependent on primary key
--    ✓ No partial dependencies exist
--
-- 3NF (Third Normal Form):
--    ✓ No transitive dependencies
--    ✓ All non-key attributes depend only on the primary key
--    ✓ Customer info doesn't depend on Order info
--    ✓ Product info doesn't depend on Order info
--
-- ============================================================================
-- RELATIONSHIPS
-- ============================================================================
-- Customers 1:N Orders         (One customer can place many orders)
-- Orders 1:N OrderDetails       (One order can contain many line items)
-- Products 1:N OrderDetails     (One product can appear in many orders)
--
-- ============================================================================
-- END OF SCHEMA
-- ============================================================================
