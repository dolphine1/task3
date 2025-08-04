-- Migration: 001_create_vehicle_scheduling_tables
-- Description: Initial database setup for vehicle scheduling system with BST optimization
-- Date: 2025-08-04

BEGIN;

-- Create schema version tracking table
CREATE TABLE IF NOT EXISTS schema_migrations (
    version VARCHAR(50) PRIMARY KEY,
    description TEXT,
    executed_at TIMESTAMPTZ DEFAULT NOW()
);

-- Record this migration
INSERT INTO schema_migrations (version, description) 
VALUES ('001', 'Initial vehicle scheduling tables with BST optimization')
ON CONFLICT (version) DO NOTHING;

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "btree_gist"; -- Required for GIST exclusion constraints

-- Create enum types for better type safety
CREATE TYPE user_role AS ENUM ('driver', 'dispatcher', 'admin');
CREATE TYPE user_status AS ENUM ('active', 'inactive', 'suspended');
CREATE TYPE vehicle_status AS ENUM ('active', 'maintenance', 'inactive');
CREATE TYPE schedule_status AS ENUM ('scheduled', 'active', 'completed', 'cancelled');
CREATE TYPE trip_status AS ENUM ('planned', 'in_progress', 'completed', 'cancelled');

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    phone VARCHAR(20),
    role user_role DEFAULT 'driver',
    status user_status DEFAULT 'active',
    license_number VARCHAR(50),
    license_expiry DATE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Vehicles table
CREATE TABLE IF NOT EXISTS vehicles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) UNIQUE NOT NULL,
    make VARCHAR(50),
    model VARCHAR(50),
    year INTEGER CHECK (year > 1900 AND year <= EXTRACT(YEAR FROM NOW()) + 2),
    license_plate VARCHAR(20) UNIQUE,
    capacity INTEGER CHECK (capacity > 0),
    fuel_type VARCHAR(20),
    status vehicle_status DEFAULT 'active',
    last_maintenance DATE,
    next_maintenance DATE,
    odometer_reading INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Routes table
CREATE TABLE IF NOT EXISTS routes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    route_name VARCHAR(100) UNIQUE NOT NULL,
    start_location VARCHAR(200),
    end_location VARCHAR(200),
    waypoints JSONB, -- Store intermediate stops
    estimated_duration INTEGER CHECK (estimated_duration > 0), -- in minutes
    distance_km DECIMAL(8,2) CHECK (distance_km > 0),
    max_capacity INTEGER,
    route_type VARCHAR(50) DEFAULT 'regular',
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Trips table
CREATE TABLE IF NOT EXISTS trips (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_number VARCHAR(50) UNIQUE,
    route_id UUID REFERENCES routes(id),
    status trip_status DEFAULT 'planned',
    planned_start TIMESTAMPTZ,
    planned_end TIMESTAMPTZ,
    actual_start TIMESTAMPTZ,
    actual_end TIMESTAMPTZ,
    passenger_count INTEGER DEFAULT 0 CHECK (passenger_count >= 0),
    fare_collected DECIMAL(10,2) DEFAULT 0,
    fuel_consumption DECIMAL(6,2),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    CONSTRAINT valid_planned_time CHECK (planned_end > planned_start),
    CONSTRAINT valid_actual_time CHECK (actual_end IS NULL OR actual_start IS NULL OR actual_end > actual_start)
);

-- Main vehicle schedules table optimized for BST operations
CREATE TABLE IF NOT EXISTS vehicle_schedules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) NOT NULL REFERENCES vehicles(vehicle_id) ON DELETE CASCADE,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    driver_id UUID REFERENCES users(id) ON DELETE SET NULL,
    route_name VARCHAR(100) NOT NULL,
    status schedule_status DEFAULT 'scheduled',
    priority INTEGER DEFAULT 5 CHECK (priority BETWEEN 1 AND 10),
    estimated_fuel_cost DECIMAL(8,2) DEFAULT 0,
    actual_fuel_cost DECIMAL(8,2),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    created_by UUID REFERENCES users(id),
    
    -- Data integrity constraints
    CONSTRAINT valid_time_range CHECK (end_time > start_time),
    CONSTRAINT valid_duration CHECK (end_time - start_time >= INTERVAL '15 minutes'),
    CONSTRAINT valid_future_schedule CHECK (start_time >= CURRENT_DATE),
    
    -- Prevent overlapping schedules for the same vehicle
    CONSTRAINT no_overlap EXCLUDE USING gist (
        vehicle_id WITH =,
        tstzrange(start_time, end_time) WITH &&
    ) WHERE (status != 'cancelled')
);

-- Schedule change log for audit trail
CREATE TABLE IF NOT EXISTS schedule_change_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    schedule_id UUID NOT NULL,
    change_type VARCHAR(20) NOT NULL CHECK (change_type IN ('created', 'updated', 'deleted', 'cancelled')),
    old_values JSONB,
    new_values JSONB,
    changed_by UUID REFERENCES users(id),
    change_reason TEXT,
    timestamp TIMESTAMPTZ DEFAULT NOW()
);

COMMIT;

-- Create indexes after transaction for better performance
BEGIN;

-- BST-optimized indexes for vehicle schedules
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_start_time_btree 
ON vehicle_schedules USING btree (start_time);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_end_time_btree 
ON vehicle_schedules USING btree (end_time);

-- Composite index for vehicle + time queries (BST traversal simulation)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_vehicle_start_time 
ON vehicle_schedules USING btree (vehicle_id, start_time);

-- Status + time index for active schedule queries
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_status_start_time 
ON vehicle_schedules USING btree (status, start_time) 
WHERE status IN ('scheduled', 'active');

-- Range index for efficient overlap detection
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_time_range_gist 
ON vehicle_schedules USING gist (tstzrange(start_time, end_time));

-- Driver assignment index
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_driver_time 
ON vehicle_schedules (driver_id, start_time) 
WHERE driver_id IS NOT NULL;

-- Route performance index
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicle_schedules_route_time 
ON vehicle_schedules (route_name, start_time);

-- Supporting table indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_users_role_status ON users (role, status);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_users_status_active ON users (status) WHERE status = 'active';
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicles_status ON vehicles (status);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vehicles_maintenance ON vehicles (next_maintenance) WHERE status = 'active';
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_trips_status_time ON trips (status, planned_start);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_routes_status ON routes (status) WHERE status = 'active';

-- Audit log indexes
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_schedule_change_log_schedule_time 
ON schedule_change_log (schedule_id, timestamp);

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_schedule_change_log_user_time 
ON schedule_change_log (changed_by, timestamp);

COMMIT;
