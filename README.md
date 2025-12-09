# Retail Sales Database Design & Analysis - Assignment 2

Hello! 👋

This is my submission for the **Design and Query a Retail Sales Database** assignment. I've transformed the raw sales data into a properly normalized relational database and written analytical SQL queries to extract business insights.

---

## 📁 What's in This Folder?

| File | Description |
|------|-------------|
| **schema.sql** | Database schema with 4 normalized tables (3NF) |
| **queries.sql** | 3 analytical SQL queries for business intelligence |
| **load_data.py** | Python script that transforms Excel data and loads it into SQLite |
| **ER_Diagram.pdf** | Entity-Relationship diagram showing table relationships |
| **query_1.png** | Screenshot of Query 1 results (Top-selling products) |
| **query_2.png** | Screenshot of Query 2 results (Sales by region) |
| **query_3.png** | Screenshot of Query 3 results (High-value customers) |
| **load_data_console.png** | Screenshot of data loading process |
| **README.md** | This file you're reading |

---

## 🏗️ Database Design

### Tables Created (Normalized to 3NF)

I designed **4 tables** following proper normalization principles:

#### 1. **Customers Table**
- Stores unique customer information
- Primary Key: `CustomerID`
- Tracks customer name, first order date, and total orders

#### 2. **Products Table**
- Product catalog with style, size, and SKU details
- Primary Key: `ProductID`
- Includes pricing and category information

#### 3. **Orders Table**
- Individual sales transactions
- Primary Key: `OrderID`
- Foreign Key: `CustomerID` (links to Customers)
- Contains order date, month, and shipment details

#### 4. **OrderDetails Table**
- Line items for each order (many-to-many relationship resolver)
- Primary Key: `OrderDetailID`
- Foreign Keys: `OrderID` and `ProductID`
- Stores quantity, unit price, and line totals

## 📊 ER Diagram

The **ER_Diagram.pdf** file shows the complete database structure with:
- All 4 tables and their attributes
- Primary keys (marked)
- Foreign key relationships
- Cardinality (one-to-many relationships)

**Relationships:**
- One Customer → Many Orders
- One Order → Many OrderDetails
- One Product → Many OrderDetails

---

## 🔍 SQL Queries Implemented

### Query 1: Top-Selling Product by Month
**Business Question:** Which product sells the most units each month?

**Techniques Used:**
- JOIN across 3 tables
- GROUP BY month and product
- Subquery to find maximum quantity per month

**Output:** Monthly breakdown showing the best-selling product with total quantity and revenue

---

### Query 2: Sales by Region
**Business Question:** What are the total sales figures by region/category?

**Techniques Used:**
- INNER JOIN between OrderDetails, Orders, and Products
- GROUP BY category
- Aggregate functions (SUM, COUNT, AVG)
- ORDER BY for top performers

**Output:** Regional sales summary with total revenue, orders, and average order value

---

### Query 3: High-Value Customers
**Business Question:** Which customers have spent more than a specific threshold?

**Techniques Used:**
- Subquery to calculate total spend per customer
- HAVING clause to filter high spenders
- JOIN to get customer details

**Output:** List of VIP customers with their total spending and order counts

---

## 📸 Screenshots Included

All screenshots are included as PNG files:
- **ER Diagram** - Shows the complete database structure
- **Query Results** - Output for all 3 analytical queries
- **Console Output** - Data loading process confirmation

## 📈 Dataset Statistics

After loading into the database:
- **Total Records:** ~1,000+ transactions
- **Unique Customers:** Multiple international clients
- **Product Styles:** Various fashion items
- **Time Period:** Multiple months of sales data

---

## 💡 Key Insights from Queries

The queries reveal:
- **Monthly trends** - Which products are seasonal winners
- **Regional performance** - Which categories drive the most revenue
- **Customer segmentation** - Who our high-value customers are

These insights can help with:
- Inventory planning
- Marketing strategies
- Customer relationship management
- Revenue forecasting

---