#!/bin/bash

# Vehicle Scheduling Database Setup Script
# This script sets up the PostgreSQL database for the vehicle scheduling system
# with BST optimization features

set -e

# Default database configuration
DB_HOST=${DB_HOST:-localhost}
DB_PORT=${DB_PORT:-5432}
DB_NAME=${DB_NAME:-vehicle_scheduling}
DB_USER=${DB_USER:-postgres}
DB_PASSWORD=${DB_PASSWORD:-}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if PostgreSQL is running
check_postgres() {
    print_status "Checking PostgreSQL connection..."
    
    if command -v psql >/dev/null 2>&1; then
        if psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -c '\q' 2>/dev/null; then
            print_success "PostgreSQL connection successful"
            return 0
        else
            print_error "Cannot connect to PostgreSQL"
            return 1
        fi
    else
        print_error "psql command not found. Please install PostgreSQL client."
        return 1
    fi
}

# Function to create database if it doesn't exist
create_database() {
    print_status "Creating database '$DB_NAME' if it doesn't exist..."
    
    # Check if database exists
    if psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" | grep -q 1; then
        print_warning "Database '$DB_NAME' already exists"
    else
        psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d postgres -c "CREATE DATABASE $DB_NAME;"
        print_success "Database '$DB_NAME' created successfully"
    fi
}

# Function to run SQL file
run_sql_file() {
    local file_path=$1
    local description=$2
    
    if [ ! -f "$file_path" ]; then
        print_error "SQL file not found: $file_path"
        return 1
    fi
    
    print_status "$description"
    
    if psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$file_path" > /dev/null 2>&1; then
        print_success "$description completed"
        return 0
    else
        print_error "$description failed"
        return 1
    fi
}

# Function to insert sample data
insert_sample_data() {
    print_status "Inserting sample data..."
    
    # Sample users (drivers and dispatchers)
    psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" << EOF
-- Insert sample users
INSERT INTO users (username, email, first_name, last_name, role, license_number) VALUES
('john_driver', 'john.smith@company.com', 'John', 'Smith', 'driver', 'DL123456'),
('jane_driver', 'jane.johnson@company.com', 'Jane', 'Johnson', 'driver', 'DL234567'),
('mike_driver', 'mike.wilson@company.com', 'Mike', 'Wilson', 'driver', 'DL345678'),
('sarah_driver', 'sarah.brown@company.com', 'Sarah', 'Brown', 'driver', 'DL456789'),
('david_driver', 'david.davis@company.com', 'David', 'Davis', 'driver', 'DL567890'),
('lisa_dispatcher', 'lisa.anderson@company.com', 'Lisa', 'Anderson', 'dispatcher', NULL)
ON CONFLICT (username) DO NOTHING;

-- Insert sample vehicles
INSERT INTO vehicles (vehicle_id, make, model, year, license_plate, capacity, fuel_type) VALUES
('VH001', 'Toyota', 'Hiace', 2020, 'ABC-123', 15, 'Diesel'),
('VH002', 'Ford', 'Transit', 2021, 'DEF-456', 12, 'Diesel'),
('VH003', 'Mercedes', 'Sprinter', 2019, 'GHI-789', 20, 'Diesel'),
('VH004', 'Volkswagen', 'Crafter', 2022, 'JKL-012', 18, 'Diesel'),
('VH005', 'Iveco', 'Daily', 2020, 'MNO-345', 16, 'Diesel')
ON CONFLICT (vehicle_id) DO NOTHING;

-- Insert sample routes
INSERT INTO routes (route_name, start_location, end_location, estimated_duration, distance_km) VALUES
('Downtown Circuit', 'Central Station', 'Business District', 45, 8.5),
('Airport Express', 'Downtown Terminal', 'International Airport', 60, 25.0),
('University Route', 'Campus Gate', 'Student Housing', 30, 5.2),
('Shopping District', 'Mall Plaza', 'Retail Center', 40, 7.8),
('Residential Loop', 'Suburb Center', 'Housing Complex', 35, 6.3),
('Business Center', 'Corporate Plaza', 'Industrial Zone', 50, 12.1),
('Hospital Route', 'Medical Center', 'Emergency Services', 25, 4.0)
ON CONFLICT (route_name) DO NOTHING;
EOF

    if [ $? -eq 0 ]; then
        print_success "Sample data inserted successfully"
    else
        print_error "Failed to insert sample data"
        return 1
    fi
}

# Function to create indexes
create_indexes() {
    print_status "Creating performance indexes..."
    
    psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" << EOF
-- Additional performance indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_created_at 
ON vehicle_schedules (created_at);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_updated_at 
ON vehicle_schedules (updated_at);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_schedule_change_log_timestamp 
ON schedule_change_log (timestamp);

-- Partial indexes for active schedules
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_active_schedules_today 
ON vehicle_schedules (vehicle_id, start_time) 
WHERE status = 'scheduled' AND start_time::DATE = CURRENT_DATE;

-- Index for reporting queries
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_schedules_reporting 
ON vehicle_schedules (vehicle_id, status, start_time, end_time) 
WHERE status != 'cancelled';
EOF

    if [ $? -eq 0 ]; then
        print_success "Performance indexes created successfully"
    else
        print_warning "Some indexes may have failed to create (this is normal if they already exist)"
    fi
}

# Function to set up permissions
setup_permissions() {
    print_status "Setting up database permissions..."
    
    # Create application user if specified
    if [ ! -z "$APP_DB_USER" ] && [ ! -z "$APP_DB_PASSWORD" ]; then
        psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" << EOF
-- Create application user
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '$APP_DB_USER') THEN
        CREATE USER $APP_DB_USER WITH PASSWORD '$APP_DB_PASSWORD';
    END IF;
END
\$\$;

-- Grant permissions
GRANT CONNECT ON DATABASE $DB_NAME TO $APP_DB_USER;
GRANT USAGE ON SCHEMA public TO $APP_DB_USER;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO $APP_DB_USER;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO $APP_DB_USER;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO $APP_DB_USER;

-- Grant permissions on future objects
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO $APP_DB_USER;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO $APP_DB_USER;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO $APP_DB_USER;
EOF
        
        if [ $? -eq 0 ]; then
            print_success "Application user '$APP_DB_USER' configured successfully"
        else
            print_error "Failed to configure application user"
        fi
    fi
}

# Function to verify installation
verify_installation() {
    print_status "Verifying database installation..."
    
    local table_count
    table_count=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -tAc "
        SELECT COUNT(*) FROM information_schema.tables 
        WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
    ")
    
    local function_count
    function_count=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -tAc "
        SELECT COUNT(*) FROM information_schema.routines 
        WHERE routine_schema = 'public' AND routine_type = 'FUNCTION'
    ")
    
    local index_count
    index_count=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -tAc "
        SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public'
    ")
    
    print_success "Database verification complete:"
    echo "  - Tables created: $table_count"
    echo "  - Functions created: $function_count"
    echo "  - Indexes created: $index_count"
    
    # Test a sample function
    local test_result
    test_result=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -tAc "
        SELECT success FROM insert_vehicle_schedule(
            'VH001', 
            NOW() + INTERVAL '1 day', 
            NOW() + INTERVAL '1 day 2 hours', 
            'Test Route'
        )
    " 2>/dev/null || echo "false")
    
    if [ "$test_result" = "t" ]; then
        print_success "Function test passed"
        # Clean up test data
        psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "
            DELETE FROM vehicle_schedules WHERE route_name = 'Test Route'
        " > /dev/null 2>&1
    else
        print_warning "Function test failed - manual verification recommended"
    fi
}

# Main execution
main() {
    echo "=========================================="
    echo "Vehicle Scheduling Database Setup"
    echo "=========================================="
    echo
    
    # Check arguments
    if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
        echo "Usage: $0 [options]"
        echo
        echo "Environment variables:"
        echo "  DB_HOST        Database host (default: localhost)"
        echo "  DB_PORT        Database port (default: 5432)"
        echo "  DB_NAME        Database name (default: vehicle_scheduling)"
        echo "  DB_USER        Database user (default: postgres)"
        echo "  DB_PASSWORD    Database password"
        echo "  APP_DB_USER    Application database user (optional)"
        echo "  APP_DB_PASSWORD Application database password (optional)"
        echo
        echo "Options:"
        echo "  --skip-sample-data    Skip inserting sample data"
        echo "  --skip-indexes        Skip creating additional indexes"
        echo "  --help, -h           Show this help message"
        echo
        exit 0
    fi
    
    # Set PGPASSWORD if provided
    if [ ! -z "$DB_PASSWORD" ]; then
        export PGPASSWORD="$DB_PASSWORD"
    fi
    
    # Get script directory
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    
    # Check PostgreSQL connection
    if ! check_postgres; then
        print_error "Cannot proceed without PostgreSQL connection"
        exit 1
    fi
    
    # Create database
    create_database
    
    # Run migration files
    if ! run_sql_file "$SCRIPT_DIR/001_initial_migration.sql" "Running initial migration"; then
        exit 1
    fi
    
    if ! run_sql_file "$SCRIPT_DIR/functions.sql" "Creating database functions"; then
        exit 1
    fi
    
    # Create additional indexes unless skipped
    if [ "$1" != "--skip-indexes" ]; then
        create_indexes
    fi
    
    # Insert sample data unless skipped
    if [ "$1" != "--skip-sample-data" ]; then
        insert_sample_data
    fi
    
    # Setup permissions if app user is specified
    setup_permissions
    
    # Verify installation
    verify_installation
    
    echo
    print_success "Database setup completed successfully!"
    echo
    echo "Connection details:"
    echo "  Host: $DB_HOST"
    echo "  Port: $DB_PORT"
    echo "  Database: $DB_NAME"
    echo "  User: $DB_USER"
    echo
    echo "Next steps:"
    echo "  1. Update your application configuration with these database details"
    echo "  2. Test the connection from your application"
    echo "  3. Review the sample data and adjust as needed"
    echo
}

# Run main function
main "$@"
