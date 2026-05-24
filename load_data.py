#!/usr/bin/env python3
"""
Load source data from CSV files into PostgreSQL
"""

import psycopg2
import pandas as pd
from pathlib import Path
import sys

# Database connection parameters
DB_HOST = "localhost"
DB_PORT = 5432
DB_NAME = "datatel_pipeline"
DB_USER = "postgres"
DB_PASSWORD = "postgres"

# CSV file paths
CSV_DIR = Path("sql/00_source")
BILLING_CSV = CSV_DIR / "src_billing_transactions.csv"
SESSIONS_CSV = CSV_DIR / "src_network_sessions.csv"
CUSTOMERS_CSV = CSV_DIR / "src_customers.csv"

def connect_db():
    """Connect to PostgreSQL database"""
    try:
        conn = psycopg2.connect(
            host=DB_HOST,
            port=DB_PORT,
            database=DB_NAME,
            user=DB_USER,
            password=DB_PASSWORD
        )
        print("[OK] Connected to PostgreSQL")
        return conn
    except Exception as e:
        print(f"[FAIL] Failed to connect to PostgreSQL: {e}")
        sys.exit(1)

def create_tables(conn):
    """Create source tables"""
    print("\nStep 1: Creating source tables...")
    
    cursor = conn.cursor()
    
    # Create billing transactions table
    try:
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS src_billing_transactions (
                transaction_id VARCHAR(50),
                customer_id INTEGER,
                amount NUMERIC(12, 2),
                currency VARCHAR(10),
                transaction_date VARCHAR(50),
                loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        """)
        conn.commit()
        print("[OK] src_billing_transactions table created")
    except Exception as e:
        print(f"[FAIL] Failed to create src_billing_transactions: {e}")
    
    # Create network sessions table
    try:
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS src_network_sessions (
                session_id VARCHAR(50),
                customer_id INTEGER,
                session_start VARCHAR(50),
                session_end VARCHAR(50),
                duration_minutes NUMERIC(10, 2),
                data_used_mb NUMERIC(10, 2),
                loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        """)
        conn.commit()
        print("[OK] src_network_sessions table created")
    except Exception as e:
        print(f"[FAIL] Failed to create src_network_sessions: {e}")
    
    # Create customers table
    try:
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS src_customers (
                customer_id INTEGER,
                name VARCHAR(100),
                email VARCHAR(100),
                phone VARCHAR(20),
                signup_date VARCHAR(50),
                plan_type VARCHAR(50),
                loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
        """)
        conn.commit()
        print("[OK] src_customers table created")
    except Exception as e:
        print(f"[FAIL] Failed to create src_customers: {e}")
    
    cursor.close()

def load_data(conn):
    """Load data from CSV files"""
    print("\nStep 2: Loading data from CSV files...")
    
    # Load billing transactions
    try:
        print("[RUN] Loading billing transactions...")
        df = pd.read_csv(BILLING_CSV)
        print(f"     Read {len(df)} rows from CSV")
        
        # Insert data
        cursor = conn.cursor()
        for idx, row in df.iterrows():
            cursor.execute("""
                INSERT INTO src_billing_transactions 
                (transaction_id, customer_id, amount, currency, transaction_date)
                VALUES (%s, %s, %s, %s, %s)
            """, (
                row['transaction_id'],
                row['customer_id'],
                row['amount'],
                row['currency'],
                row['transaction_date']
            ))
        conn.commit()
        cursor.close()
        print(f"[OK] Loaded {len(df)} billing transactions")
    except Exception as e:
        print(f"[FAIL] Failed to load billing transactions: {e}")
    
    # Load network sessions
    try:
        print("[RUN] Loading network sessions...")
        df = pd.read_csv(SESSIONS_CSV)
        print(f"     Read {len(df)} rows from CSV")
        
        # Insert data
        cursor = conn.cursor()
        for idx, row in df.iterrows():
            cursor.execute("""
                INSERT INTO src_network_sessions 
                (session_id, customer_id, session_start, session_end, duration_minutes, data_used_mb)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (
                row['session_id'],
                row['customer_id'],
                row['session_start'],
                row['session_end'],
                row['duration_minutes'],
                row['data_used_mb']
            ))
        conn.commit()
        cursor.close()
        print(f"[OK] Loaded {len(df)} network sessions")
    except Exception as e:
        print(f"[FAIL] Failed to load network sessions: {e}")
    
    # Load customers
    try:
        print("[RUN] Loading customers...")
        df = pd.read_csv(CUSTOMERS_CSV)
        print(f"     Read {len(df)} rows from CSV")
        
        # Insert data
        cursor = conn.cursor()
        for idx, row in df.iterrows():
            cursor.execute("""
                INSERT INTO src_customers 
                (customer_id, name, email, phone, signup_date, plan_type)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (
                row['customer_id'],
                row['name'],
                row['email'],
                row['phone'],
                row['signup_date'],
                row['plan_type']
            ))
        conn.commit()
        cursor.close()
        print(f"[OK] Loaded {len(df)} customers")
    except Exception as e:
        print(f"[FAIL] Failed to load customers: {e}")

def verify_data(conn):
    """Verify data was loaded"""
    print("\nStep 3: Verifying data...")
    
    cursor = conn.cursor()
    
    # Count billing transactions
    cursor.execute("SELECT COUNT(*) FROM src_billing_transactions;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Billing transactions: {count} rows")
    
    # Count network sessions
    cursor.execute("SELECT COUNT(*) FROM src_network_sessions;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Network sessions: {count} rows")
    
    # Count customers
    cursor.execute("SELECT COUNT(*) FROM src_customers;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Customers: {count} rows")
    
    cursor.close()

def main():
    print("=" * 60)
    print("LOAD SOURCE DATA INTO POSTGRESQL")
    print("=" * 60)
    
    # Connect to database
    conn = connect_db()
    
    # Create tables
    create_tables(conn)
    
    # Load data
    load_data(conn)
    
    # Verify data
    verify_data(conn)
    
    # Close connection
    conn.close()
    
    print("\n" + "=" * 60)
    print("Data loading complete!")
    print("=" * 60)

if __name__ == "__main__":
    main()
