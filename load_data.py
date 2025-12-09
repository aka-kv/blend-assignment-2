"""
Data Transformation and Database Loading Script
Transforms International Sale Report Excel data into normalized relational database
"""

import pandas as pd
import sqlite3
from datetime import datetime
import os

# Database configuration
DB_NAME = 'retail_sales.db'
EXCEL_FILE = 'International sale Report.xlsx'

print("="*80)
print("DATA TRANSFORMATION AND LOADING INTO SQLite DATABASE")
print("="*80)

# ============================================================================
# STEP 1: Load and Clean Data
# ============================================================================
print("\n[1/6] Loading Excel data...")
df = pd.read_excel(EXCEL_FILE)
print(f"    Loaded {len(df)} records")

# Remove records with missing critical data
df_clean = df.dropna(subset=['CUSTOMER', 'Style', 'PCS', 'RATE', 'GROSS AMT']).copy()
print(f"    Cleaned to {len(df_clean)} valid records")

# Convert data types
df_clean['PCS'] = pd.to_numeric(df_clean['PCS'], errors='coerce')
df_clean['RATE'] = pd.to_numeric(df_clean['RATE'], errors='coerce')
df_clean['GROSS AMT'] = pd.to_numeric(df_clean['GROSS AMT'], errors='coerce')

# Handle dates
if df_clean['DATE'].dtype == 'object':
    df_clean['DATE'] = pd.to_datetime(df_clean['DATE'], errors='coerce')
if df_clean['Months'].dtype == 'object':
    df_clean['Months'] = pd.to_datetime(df_clean['Months'], errors='coerce')

# Remove any remaining rows with NaN values in critical columns
df_clean = df_clean.dropna(subset=['DATE', 'PCS', 'RATE', 'GROSS AMT'])
print(f"    Final dataset: {len(df_clean)} records ready for database")

# ============================================================================
# STEP 2: Create Database and Schema
# ============================================================================
print("\n[2/6] Creating database and schema...")

# Remove existing database if present
if os.path.exists(DB_NAME):
    os.remove(DB_NAME)
    print(f"    Removed existing database: {DB_NAME}")

# Connect to database
conn = sqlite3.connect(DB_NAME)
cursor = conn.cursor()

# Read and execute schema
with open('schema.sql', 'r', encoding='utf-8') as f:
    schema_sql = f.read()
    # Execute the entire script at once
    cursor.executescript(schema_sql)

conn.commit()
print(f"    Database '{DB_NAME}' created successfully")
print("    Tables created: Customers, Products, Orders, OrderDetails")

# ============================================================================
# STEP 3: Populate Customers Table
# ============================================================================
print("\n[3/6] Populating Customers table...")

# Extract unique customers
customers = df_clean.groupby('CUSTOMER').agg({
    'DATE': ['min', 'count']
}).reset_index()
customers.columns = ['CustomerName', 'FirstOrderDate', 'TotalOrders']

# Insert customers
for _, row in customers.iterrows():
    cursor.execute("""
        INSERT INTO Customers (CustomerName, FirstOrderDate, TotalOrders)
        VALUES (?, ?, ?)
    """, (row['CustomerName'], row['FirstOrderDate'].strftime('%Y-%m-%d'), row['TotalOrders']))

conn.commit()
print(f"    Inserted {len(customers)} customers")

# Create customer lookup dictionary
cursor.execute("SELECT CustomerID, CustomerName FROM Customers")
customer_lookup = {name: cid for cid, name in cursor.fetchall()}

# ============================================================================
# STEP 4: Populate Products Table
# ============================================================================
print("\n[4/6] Populating Products table...")

# Extract unique products
# Create a unique key combining Style, Size, and SKU
# Convert all to string to handle mixed types
df_clean['Style'] = df_clean['Style'].astype(str)
df_clean['Size'] = df_clean['Size'].astype(str)
df_clean['SKU'] = df_clean['SKU'].astype(str)

df_clean['product_key'] = df_clean['Style'] + '|' + df_clean['Size'] + '|' + df_clean['SKU'].fillna('')

products = df_clean.groupby('product_key').agg({
    'Style': 'first',
    'Size': 'first',
    'SKU': 'first',
    'RATE': 'mean'  # Average price as base price
}).reset_index(drop=True)
products.columns = ['Style', 'Size', 'SKU', 'BasePrice']

# Determine category from Style prefix
def categorize_style(style):
    if pd.isna(style):
        return 'Other'
    style = str(style).upper()
    if style.startswith('MEN'):
        return 'Mens Wear'
    elif style.startswith('JNE') or style.startswith('J0'):
        return 'Juniors/Kids'
    elif style.startswith('SET'):
        return 'Sets'
    elif style.startswith('PJ'):
        return 'Pajamas'
    elif style.startswith('BL'):
        return 'Blouses'
    elif 'SHIPPING' in style:
        return 'Shipping/Other'
    else:
        return 'Other'

products['Category'] = products['Style'].apply(categorize_style)

# Insert products
for _, row in products.iterrows():
    # Handle SKU - if it's 'nan' or empty, set to None
    sku_value = row['SKU'] if row['SKU'] not in ['nan', ''] else None
    
    cursor.execute("""
        INSERT INTO Products (Style, Size, SKU, BasePrice, Category)
        VALUES (?, ?, ?, ?, ?)
    """, (row['Style'], row['Size'], sku_value, round(row['BasePrice'], 2), row['Category']))

conn.commit()
print(f"    Inserted {len(products)} products")

# Create product lookup dictionary
cursor.execute("SELECT ProductID, Style, Size, SKU FROM Products")
product_lookup = {}
for pid, style, size, sku in cursor.fetchall():
    key = f"{style}|{size}|{sku if sku else ''}"
    product_lookup[key] = pid

# ============================================================================
# STEP 5: Populate Orders and OrderDetails Tables
# ============================================================================
print("\n[5/6] Populating Orders and OrderDetails tables...")

# Group data by Customer and Date to create orders
orders_grouped = df_clean.groupby(['CUSTOMER', 'DATE'])

order_count = 0
detail_count = 0

for (customer_name, order_date), group in orders_grouped:
    # Get CustomerID
    customer_id = customer_lookup.get(customer_name)
    if not customer_id:
        continue
    
    # Calculate order totals
    total_amount = group['GROSS AMT'].sum()
    total_items = len(group)
    order_month = group['Months'].iloc[0] if pd.notna(group['Months'].iloc[0]) else None
    
    # Insert order
    cursor.execute("""
        INSERT INTO Orders (CustomerID, OrderDate, OrderMonth, TotalAmount, TotalItems)
        VALUES (?, ?, ?, ?, ?)
    """, (customer_id, order_date.strftime('%Y-%m-%d'), 
          order_month.strftime('%Y-%m-%d') if pd.notna(order_month) else None,
          round(total_amount, 2), total_items))
    
    order_id = cursor.lastrowid
    order_count += 1
    
    # Insert order details (line items)
    for _, item in group.iterrows():
        # Find product using the same key format
        product_key = f"{item['Style']}|{item['Size']}|{item['SKU'] if pd.notna(item['SKU']) else ''}"
        product_id = product_lookup.get(product_key)
        
        if not product_id:
            continue
        
        cursor.execute("""
            INSERT INTO OrderDetails (OrderID, ProductID, Quantity, UnitPrice, LineTotal)
            VALUES (?, ?, ?, ?, ?)
        """, (order_id, product_id, int(item['PCS']), round(item['RATE'], 2), round(item['GROSS AMT'], 2)))
        
        detail_count += 1

conn.commit()
print(f"    Inserted {order_count} orders")
print(f"    Inserted {detail_count} order details (line items)")

# ============================================================================
# STEP 6: Verify Data Integrity
# ============================================================================
print("\n[6/6] Verifying data integrity...")

# Check table counts
cursor.execute("SELECT COUNT(*) FROM Customers")
customer_count = cursor.fetchone()[0]

cursor.execute("SELECT COUNT(*) FROM Products")
product_count = cursor.fetchone()[0]

cursor.execute("SELECT COUNT(*) FROM Orders")
order_count_db = cursor.fetchone()[0]

cursor.execute("SELECT COUNT(*) FROM OrderDetails")
detail_count_db = cursor.fetchone()[0]

print("\nDatabase Statistics:")
print(f"    Customers: {customer_count}")
print(f"    Products: {product_count}")
print(f"    Orders: {order_count_db}")
print(f"    Order Details: {detail_count_db}")

# Verify totals match
cursor.execute("SELECT SUM(TotalAmount) FROM Orders")
total_revenue = cursor.fetchone()[0]
print(f"\n    Total Revenue in DB: ${total_revenue:,.2f}")
print(f"    Original Data Total: ${df_clean['GROSS AMT'].sum():,.2f}")

# Check relationships
cursor.execute("""
    SELECT COUNT(*) FROM OrderDetails od
    LEFT JOIN Orders o ON od.OrderID = o.OrderID
    WHERE o.OrderID IS NULL
""")
orphan_details = cursor.fetchone()[0]
print(f"\n    Orphan OrderDetails (should be 0): {orphan_details}")

cursor.execute("""
    SELECT COUNT(*) FROM Orders o
    LEFT JOIN Customers c ON o.CustomerID = c.CustomerID
    WHERE c.CustomerID IS NULL
""")
orphan_orders = cursor.fetchone()[0]
print(f"    Orphan Orders (should be 0): {orphan_orders}")

# Close connection
conn.close()

print("\n" + "="*80)
print("DATA LOADING COMPLETE!")
print(f"Database '{DB_NAME}' is ready for queries")
print("="*80)
