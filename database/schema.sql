-- Vehicle Schedules Database Schema
-- This schema implements the requirements for the vehicle scheduling system

-- Enable UUID extension for PostgreSQL
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create users table for drivers
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    phone VARCHAR(20),
    role VARCHAR(20) DEFAULT 'driver' CHECK (role IN ('driver', 'dispatcher', 'admin')),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'suspended')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create vehicles table
CREATE TABLE IF NOT EXISTS vehicles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) UNIQUE NOT NULL,
    make VARCHAR(50),
    model VARCHAR(50),
    year INTEGER,
    license_plate VARCHAR(20),
    capacity INTEGER,
    fuel_type VARCHAR(20),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'maintenance', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create routes table
CREATE TABLE IF NOT EXISTS routes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    route_name VARCHAR(100) NOT NULL,
    start_location VARCHAR(200),
    end_location VARCHAR(200),
    estimated_duration INTEGER, -- in minutes
    distance_km DECIMAL(8,2),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create trips table
CREATE TABLE IF NOT EXISTS trips (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_number VARCHAR(50) UNIQUE,
    route_id UUID REFERENCES routes(id),
    status VARCHAR(20) DEFAULT 'planned' CHECK (status IN ('planned', 'in_progress', 'completed', 'cancelled')),
    planned_start TIMESTAMPTZ,
    planned_end TIMESTAMPTZ,
    actual_start TIMESTAMPTZ,
    actual_end TIMESTAMPTZ,
    passenger_count INTEGER DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Main vehicle schedules table with BST optimization considerations
CREATE TABLE vehicle_schedules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vehicle_id VARCHAR(20) NOT NULL REFERENCES vehicles(vehicle_id),
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    trip_id UUID REFERENCES trips(id),
    driver_id UUID REFERENCES users(id),
    route_name VARCHAR(100) NOT NULL,
    status VARCHAR(20) DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'active', 'completed', 'cancelled')),
    priority INTEGER DEFAULT 5 CHECK (priority BETWEEN 1 AND 10),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_time_range CHECK (end_time > start_time),
    CONSTRAINT valid_duration CHECK (end_time - start_time >= INTERVAL '15 minutes'),
    
    -- Prevent overlapping schedules for the same vehicle using GIST exclusion
    CONSTRAINT no_overlap EXCLUDE USING gist (
        vehicle_id WITH =,
        tstzrange(start_time, end_time) WITH &&
    )
);

-- Indexes for BST-like performance optimization
CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_start_time 
ON vehicle_schedules USING btree (start_time);

CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_end_time 
ON vehicle_schedules USING btree (end_time);

CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_vehicle_time 
ON vehicle_schedules USING btree (vehicle_id, start_time);

CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_status_time 
ON vehicle_schedules USING btree (status, start_time);

-- Range index for efficient time range queries
CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_time_range 
ON vehicle_schedules USING gist (tstzrange(start_time, end_time));

-- Composite index for common query patterns
CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_composite 
ON vehicle_schedules (vehicle_id, status, start_time);

-- Index for driver assignments
CREATE INDEX IF NOT EXISTS idx_vehicle_schedules_driver 
ON vehicle_schedules (driver_id, start_time) WHERE driver_id IS NOT NULL;

-- Additional indexes for supporting tables
CREATE INDEX IF NOT EXISTS idx_users_role_status ON users (role, status);
CREATE INDEX IF NOT EXISTS idx_vehicles_status ON vehicles (status);
CREATE INDEX IF NOT EXISTS idx_trips_status ON trips (status, planned_start);

-- Function to check for schedule conflicts (used by BST algorithm)
CREATE OR REPLACE FUNCTION check_schedule_conflict(
    p_vehicle_id VARCHAR(20),
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ,
    p_exclude_id UUID DEFAULT NULL
) RETURNS TABLE(
    conflict_id UUID,
    conflict_start TIMESTAMPTZ,
    conflict_end TIMESTAMPTZ,
    route_name VARCHAR(100)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        vs.id,
        vs.start_time,
        vs.end_time,
        vs.route_name
    FROM vehicle_schedules vs
    WHERE vs.vehicle_id = p_vehicle_id
        AND vs.status NOT IN ('cancelled', 'completed')
        AND tstzrange(vs.start_time, vs.end_time) && tstzrange(p_start_time, p_end_time)
        AND (p_exclude_id IS NULL OR vs.id != p_exclude_id);
END;
$$ LANGUAGE plpgsql;

-- Function to get available time slots for a vehicle on a given date
CREATE OR REPLACE FUNCTION get_available_slots(
    p_vehicle_id VARCHAR(20),
    p_date DATE,
    p_duration_minutes INTEGER DEFAULT 120,
    p_start_hour INTEGER DEFAULT 6,
    p_end_hour INTEGER DEFAULT 22
) RETURNS TABLE(
    slot_start TIMESTAMPTZ,
    slot_end TIMESTAMPTZ,
    duration_minutes INTEGER
) AS $$
DECLARE
    day_start TIMESTAMPTZ;
    day_end TIMESTAMPTZ;
    current_time TIMESTAMPTZ;
    next_schedule TIMESTAMPTZ;
    slot_duration INTERVAL;
BEGIN
    day_start := p_date + (p_start_hour || ' hours')::INTERVAL;
    day_end := p_date + (p_end_hour || ' hours')::INTERVAL;
    current_time := day_start;
    slot_duration := (p_duration_minutes || ' minutes')::INTERVAL;
    
    -- Create a cursor for scheduled times
    FOR next_schedule IN
        SELECT vs.start_time
        FROM vehicle_schedules vs
        WHERE vs.vehicle_id = p_vehicle_id
            AND vs.start_time::DATE = p_date
            AND vs.status NOT IN ('cancelled')
        ORDER BY vs.start_time
    LOOP
        -- Check if there's enough time before the next schedule
        IF next_schedule - current_time >= slot_duration THEN
            slot_start := current_time;
            slot_end := current_time + slot_duration;
            duration_minutes := EXTRACT(EPOCH FROM (slot_end - slot_start))::INTEGER / 60;
            RETURN NEXT;
        END IF;
        
        -- Move current_time to after this schedule
        SELECT vs.end_time INTO current_time
        FROM vehicle_schedules vs
        WHERE vs.vehicle_id = p_vehicle_id
            AND vs.start_time = next_schedule;
    END LOOP;
    
    -- Check for availability after the last schedule
    IF day_end - current_time >= slot_duration THEN
        slot_start := current_time;
        slot_end := current_time + slot_duration;
        duration_minutes := EXTRACT(EPOCH FROM (slot_end - slot_start))::INTEGER / 60;
        RETURN NEXT;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate vehicle utilization
CREATE OR REPLACE FUNCTION calculate_vehicle_utilization(
    p_vehicle_id VARCHAR(20),
    p_start_date DATE,
    p_end_date DATE
) RETURNS TABLE(
    vehicle_id VARCHAR(20),
    total_scheduled_hours DECIMAL(8,2),
    total_active_hours DECIMAL(8,2),
    utilization_percentage DECIMAL(5,2),
    total_trips INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p_vehicle_id,
        COALESCE(SUM(
            EXTRACT(EPOCH FROM (vs.end_time - vs.start_time)) / 3600
        ), 0)::DECIMAL(8,2) as total_scheduled_hours,
        COALESCE(SUM(
            CASE WHEN vs.status IN ('active', 'completed') 
            THEN EXTRACT(EPOCH FROM (vs.end_time - vs.start_time)) / 3600 
            ELSE 0 END
        ), 0)::DECIMAL(8,2) as total_active_hours,
        CASE 
            WHEN COUNT(*) > 0 THEN 
                (SUM(EXTRACT(EPOCH FROM (vs.end_time - vs.start_time))) / 3600 / 
                ((p_end_date - p_start_date + 1) * 16) * 100)::DECIMAL(5,2)
            ELSE 0::DECIMAL(5,2)
        END as utilization_percentage,
        COUNT(*)::INTEGER as total_trips
    FROM vehicle_schedules vs
    WHERE vs.vehicle_id = p_vehicle_id
        AND vs.start_time::DATE BETWEEN p_start_date AND p_end_date
        AND vs.status != 'cancelled';
END;
$$ LANGUAGE plpgsql;

-- Trigger function to update the updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers for updated_at columns
CREATE TRIGGER update_vehicle_schedules_updated_at 
    BEFORE UPDATE ON vehicle_schedules 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_users_updated_at 
    BEFORE UPDATE ON users 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_vehicles_updated_at 
    BEFORE UPDATE ON vehicles 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- View for schedule optimization analysis
CREATE OR REPLACE VIEW schedule_optimization_view AS
SELECT 
    vs.vehicle_id,
    DATE(vs.start_time) as schedule_date,
    COUNT(*) as daily_trips,
    SUM(EXTRACT(EPOCH FROM (vs.end_time - vs.start_time)) / 3600) as daily_hours,
    AVG(EXTRACT(EPOCH FROM (vs.end_time - vs.start_time)) / 60) as avg_trip_duration,
    MIN(vs.start_time::TIME) as first_trip,
    MAX(vs.end_time::TIME) as last_trip,
    STRING_AGG(DISTINCT vs.route_name, ', ') as routes_covered
FROM vehicle_schedules vs
WHERE vs.status != 'cancelled'
GROUP BY vs.vehicle_id, DATE(vs.start_time)
ORDER BY vs.vehicle_id, schedule_date;

-- Create materialized view for performance analytics (refresh periodically)
CREATE MATERIALIZED VIEW IF NOT EXISTS vehicle_performance_stats AS
SELECT 
    v.vehicle_id,
    v.make,
    v.model,
    COUNT(vs.id) as total_schedules,
    SUM(CASE WHEN vs.status = 'completed' THEN 1 ELSE 0 END) as completed_schedules,
    SUM(CASE WHEN vs.status = 'cancelled' THEN 1 ELSE 0 END) as cancelled_schedules,
    AVG(EXTRACT(EPOCH FROM (vs.end_time - vs.start_time)) / 3600) as avg_duration_hours,
    COUNT(DISTINCT vs.route_name) as unique_routes,
    COUNT(DISTINCT vs.driver_id) as unique_drivers,
    MAX(vs.updated_at) as last_activity
FROM vehicles v
LEFT JOIN vehicle_schedules vs ON v.vehicle_id = vs.vehicle_id
WHERE v.status = 'active'
GROUP BY v.id, v.vehicle_id, v.make, v.model;

-- Create index on materialized view
CREATE UNIQUE INDEX IF NOT EXISTS idx_vehicle_performance_stats_vehicle_id 
ON vehicle_performance_stats (vehicle_id);

-- Insert sample data for testing
INSERT INTO vehicles (vehicle_id, make, model, year, license_plate, capacity, status) VALUES
('VH001', 'Toyota', 'Hiace', 2020, 'ABC-123', 15, 'active'),
('VH002', 'Ford', 'Transit', 2021, 'DEF-456', 12, 'active'),
('VH003', 'Mercedes', 'Sprinter', 2019, 'GHI-789', 20, 'active'),
('VH004', 'Volkswagen', 'Crafter', 2022, 'JKL-012', 18, 'active'),
('VH005', 'Iveco', 'Daily', 2020, 'MNO-345', 16, 'active')
ON CONFLICT (vehicle_id) DO NOTHING;

INSERT INTO users (username, email, first_name, last_name, role) VALUES
('driver1', 'driver1@company.com', 'John', 'Smith', 'driver'),
('driver2', 'driver2@company.com', 'Jane', 'Johnson', 'driver'),
('driver3', 'driver3@company.com', 'Mike', 'Wilson', 'driver'),
('driver4', 'driver4@company.com', 'Sarah', 'Brown', 'driver'),
('driver5', 'driver5@company.com', 'David', 'Davis', 'driver'),
('dispatcher1', 'dispatcher@company.com', 'Lisa', 'Anderson', 'dispatcher')
ON CONFLICT (username) DO NOTHING;

INSERT INTO routes (route_name, start_location, end_location, estimated_duration, distance_km) VALUES
('Downtown Circuit', 'Central Station', 'Business District', 45, 8.5),
('Airport Express', 'Downtown Terminal', 'International Airport', 60, 25.0),
('University Route', 'Campus Gate', 'Student Housing', 30, 5.2),
('Shopping District', 'Mall Plaza', 'Retail Center', 40, 7.8),
('Residential Loop', 'Suburb Center', 'Housing Complex', 35, 6.3),
('Business Center', 'Corporate Plaza', 'Industrial Zone', 50, 12.1),
('Hospital Route', 'Medical Center', 'Emergency Services', 25, 4.0)
ON CONFLICT (route_name) DO NOTHING;

-- Create a function to refresh materialized view
CREATE OR REPLACE FUNCTION refresh_vehicle_performance_stats()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW vehicle_performance_stats;
END;
$$ LANGUAGE plpgsql;

-- Comment on table and important columns
COMMENT ON TABLE vehicle_schedules IS 'Vehicle scheduling table optimized for BST-like operations with time-based indexing';
COMMENT ON COLUMN vehicle_schedules.start_time IS 'Schedule start time - primary key for BST operations';
COMMENT ON COLUMN vehicle_schedules.end_time IS 'Schedule end time - used for conflict detection';
COMMENT ON CONSTRAINT no_overlap ON vehicle_schedules IS 'GIST exclusion constraint preventing overlapping schedules for same vehicle';
COMMENT ON INDEX idx_vehicle_schedules_start_time IS 'B-tree index for efficient BST-like time-based searches';
COMMENT ON FUNCTION check_schedule_conflict IS 'Function to detect scheduling conflicts, mimicking BST conflict detection';
COMMENT ON FUNCTION get_available_slots IS 'Function to find available time slots, similar to BST gap finding';

-- Grant appropriate permissions (adjust as needed for your application)
-- GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO vehicle_scheduler_app;
-- GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO vehicle_scheduler_app;
