#!/usr/bin/env python3
"""
Fast data loading using PostgreSQL COPY command
"""

import psycopg2
import pandas as pd
from pathlib import Path
import sys
import io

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
            DROP TABLE IF EXISTS src_billing_transactions CASCADE;
            CREATE TABLE src_billing_transactions (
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
            DROP TABLE IF EXISTS src_network_sessions CASCADE;
            CREATE TABLE src_network_sessions (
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
            DROP TABLE IF EXISTS src_customers CASCADE;
            CREATE TABLE src_customers (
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

def load_data_fast(conn):
    """Load data using COPY command (fast bulk insert)"""
    print("\nStep 2: Loading data from CSV files (using COPY)...")
    
    cursor = conn.cursor()
    
    # Load billing transactions
    try:
        print("[RUN] Loading billing transactions...")
        with open(BILLING_CSV, 'r') as f:
            cursor.copy_from(f, 'src_billing_transactions', 
                           columns=('transaction_id', 'customer_id', 'amount', 'currency', 'transaction_date'),
                           sep=',')
        conn.commit()
        print("[OK] Billing transactions loaded")
    except Exception as e:
        print(f"[FAIL] Failed to load billing transactions: {e}")
        conn.rollback()
    
    # Load network sessions
    try:
        print("[RUN] Loading network sessions...")
        with open(SESSIONS_CSV, 'r') as f:
            cursor.copy_from(f, 'src_network_sessions',
                           columns=('session_id', 'customer_id', 'session_start', 'session_end', 'duration_minutes', 'data_used_mb'),
                           sep=',')
        conn.commit()
        print("[OK] Network sessions loaded")
    except Exception as e:
        print(f"[FAIL] Failed to load network sessions: {e}")
        conn.rollback()
    
    # Load customers
    try:
        print("[RUN] Loading customers...")
        with open(CUSTOMERS_CSV, 'r') as f:
            cursor.copy_from(f, 'src_customers',
                           columns=('customer_id', 'name', 'email', 'phone', 'signup_date', 'plan_type'),
                           sep=',')
        conn.commit()
        print("[OK] Customers loaded")
    except Exception as e:
        print(f"[FAIL] Failed to load customers: {e}")
        conn.rollback()
    
    cursor.close()

def verify_data(conn):
    """Verify data was loaded"""
    print("\nStep 3: Verifying data...")
    
    cursor = conn.cursor()
    
    # Count billing transactions
    cursor.execute("SELECT COUNT(*) FROM src_billing_transactions;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Billing transactions: {count:,} rows")
    
    # Count network sessions
    cursor.execute("SELECT COUNT(*) FROM src_network_sessions;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Network sessions: {count:,} rows")
    
    # Count customers
    cursor.execute("SELECT COUNT(*) FROM src_customers;")
    count = cursor.fetchone()[0]
    print(f"[CHECK] Customers: {count:,} rows")
    
    # Show sample data
    print("\n[SAMPLE] Billing transactions (first 3 rows):")
    cursor.execute("SELECT * FROM src_billing_transactions LIMIT 3;")
    for row in cursor.fetchall():
        print(f"  {row}")
    
    cursor.close()

def main():
    print("=" * 60)
    print("LOAD SOURCE DATA INTO POSTGRESQL (FAST)")
    print("=" * 60)
    
    # Connect to database
    conn = connect_db()
    
    # Create tables
    create_tables(conn)
    
    # Load data
    load_data_fast(conn)
    
    # Verify data
    verify_data(conn)
    
    # Close connection
    conn.close()
    
    print("\n" + "=" * 60)
    print("Data loading complete!")
    print("=" * 60)

if __name__ == "__main__":
    main()
