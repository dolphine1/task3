-- Database Functions for Vehicle Scheduling BST Operations
-- These functions provide database-level support for BST-like operations

-- Function to insert a new schedule with conflict checking (BST insert simulation)
CREATE OR REPLACE FUNCTION insert_vehicle_schedule(
    p_vehicle_id VARCHAR(20),
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ,
    p_route_name VARCHAR(100),
    p_driver_id UUID DEFAULT NULL,
    p_trip_id UUID DEFAULT NULL,
    p_created_by UUID DEFAULT NULL
) RETURNS TABLE(
    success BOOLEAN,
    schedule_id UUID,
    conflicts JSONB
) AS $$
DECLARE
    new_schedule_id UUID;
    conflict_records JSONB;
BEGIN
    -- Generate new ID
    new_schedule_id := uuid_generate_v4();
    
    -- Check for conflicts first
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', vs.id,
            'vehicle_id', vs.vehicle_id,
            'start_time', vs.start_time,
            'end_time', vs.end_time,
            'route_name', vs.route_name,
            'status', vs.status
        )
    ) INTO conflict_records
    FROM vehicle_schedules vs
    WHERE vs.vehicle_id = p_vehicle_id
        AND vs.status NOT IN ('cancelled', 'completed')
        AND tstzrange(vs.start_time, vs.end_time) && tstzrange(p_start_time, p_end_time);
    
    -- If no conflicts, insert the new schedule
    IF conflict_records IS NULL THEN
        INSERT INTO vehicle_schedules (
            id, vehicle_id, start_time, end_time, route_name, 
            driver_id, trip_id, created_by
        ) VALUES (
            new_schedule_id, p_vehicle_id, p_start_time, p_end_time, 
            p_route_name, p_driver_id, p_trip_id, p_created_by
        );
        
        success := TRUE;
        schedule_id := new_schedule_id;
        conflicts := '[]'::JSONB;
    ELSE
        success := FALSE;
        schedule_id := NULL;
        conflicts := conflict_records;
    END IF;
    
    RETURN QUERY SELECT success, schedule_id, conflicts;
END;
$$ LANGUAGE plpgsql;

-- Function to search schedules within a time range (BST range query simulation)
CREATE OR REPLACE FUNCTION search_schedules_by_time_range(
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ,
    p_vehicle_id VARCHAR(20) DEFAULT NULL,
    p_status VARCHAR(20) DEFAULT NULL
) RETURNS TABLE(
    id UUID,
    vehicle_id VARCHAR(20),
    start_time TIMESTAMPTZ,
    end_time TIMESTAMPTZ,
    route_name VARCHAR(100),
    driver_id UUID,
    status VARCHAR(20),
    priority INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        vs.id,
        vs.vehicle_id,
        vs.start_time,
        vs.end_time,
        vs.route_name,
        vs.driver_id,
        vs.status::VARCHAR(20),
        vs.priority
    FROM vehicle_schedules vs
    WHERE tstzrange(vs.start_time, vs.end_time) && tstzrange(p_start_time, p_end_time)
        AND (p_vehicle_id IS NULL OR vs.vehicle_id = p_vehicle_id)
        AND (p_status IS NULL OR vs.status::TEXT = p_status)
    ORDER BY vs.start_time, vs.vehicle_id;
END;
$$ LANGUAGE plpgsql;

-- Function to find available time slots (BST gap finding)
CREATE OR REPLACE FUNCTION find_available_slots(
    p_vehicle_id VARCHAR(20),
    p_date DATE,
    p_duration_minutes INTEGER DEFAULT 120,
    p_start_hour INTEGER DEFAULT 6,
    p_end_hour INTEGER DEFAULT 22
) RETURNS TABLE(
    slot_start TIMESTAMPTZ,
    slot_end TIMESTAMPTZ,
    duration_minutes INTEGER,
    slot_type VARCHAR(20)
) AS $$
DECLARE
    day_start TIMESTAMPTZ;
    day_end TIMESTAMPTZ;
    current_time TIMESTAMPTZ;
    schedule_rec RECORD;
    slot_duration INTERVAL;
    gap_start TIMESTAMPTZ;
    gap_end TIMESTAMPTZ;
BEGIN
    -- Initialize time boundaries
    day_start := p_date + (p_start_hour || ' hours')::INTERVAL;
    day_end := p_date + (p_end_hour || ' hours')::INTERVAL;
    current_time := day_start;
    slot_duration := (p_duration_minutes || ' minutes')::INTERVAL;
    
    -- Find gaps between scheduled slots
    FOR schedule_rec IN
        SELECT vs.start_time, vs.end_time, vs.route_name
        FROM vehicle_schedules vs
        WHERE vs.vehicle_id = p_vehicle_id
            AND vs.start_time::DATE = p_date
            AND vs.status NOT IN ('cancelled')
        ORDER BY vs.start_time
    LOOP
        -- Check if there's a gap before this schedule
        gap_start := current_time;
        gap_end := schedule_rec.start_time;
        
        IF gap_end - gap_start >= slot_duration THEN
            slot_start := gap_start;
            slot_end := gap_start + slot_duration;
            duration_minutes := p_duration_minutes;
            slot_type := 'available';
            RETURN NEXT;
        END IF;
        
        -- Move current time to after this schedule
        current_time := GREATEST(current_time, schedule_rec.end_time);
    END LOOP;
    
    -- Check for gap after the last schedule
    IF day_end - current_time >= slot_duration THEN
        slot_start := current_time;
        slot_end := current_time + slot_duration;
        duration_minutes := p_duration_minutes;
        slot_type := 'available';
        RETURN NEXT;
    END IF;
    
    RETURN;
END;
$$ LANGUAGE plpgsql;

-- Function to update schedule with conflict detection
CREATE OR REPLACE FUNCTION update_vehicle_schedule(
    p_schedule_id UUID,
    p_start_time TIMESTAMPTZ DEFAULT NULL,
    p_end_time TIMESTAMPTZ DEFAULT NULL,
    p_route_name VARCHAR(100) DEFAULT NULL,
    p_driver_id UUID DEFAULT NULL,
    p_status VARCHAR(20) DEFAULT NULL,
    p_updated_by UUID DEFAULT NULL
) RETURNS TABLE(
    success BOOLEAN,
    conflicts JSONB,
    message TEXT
) AS $$
DECLARE
    current_schedule RECORD;
    new_start TIMESTAMPTZ;
    new_end TIMESTAMPTZ;
    conflict_records JSONB;
BEGIN
    -- Get current schedule
    SELECT * INTO current_schedule 
    FROM vehicle_schedules 
    WHERE id = p_schedule_id;
    
    IF NOT FOUND THEN
        success := FALSE;
        conflicts := '[]'::JSONB;
        message := 'Schedule not found';
        RETURN NEXT;
        RETURN;
    END IF;
    
    -- Use provided values or keep current ones
    new_start := COALESCE(p_start_time, current_schedule.start_time);
    new_end := COALESCE(p_end_time, current_schedule.end_time);
    
    -- Check for conflicts with new time (excluding current schedule)
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', vs.id,
            'vehicle_id', vs.vehicle_id,
            'start_time', vs.start_time,
            'end_time', vs.end_time,
            'route_name', vs.route_name
        )
    ) INTO conflict_records
    FROM vehicle_schedules vs
    WHERE vs.vehicle_id = current_schedule.vehicle_id
        AND vs.id != p_schedule_id
        AND vs.status NOT IN ('cancelled', 'completed')
        AND tstzrange(vs.start_time, vs.end_time) && tstzrange(new_start, new_end);
    
    -- If no conflicts, update the schedule
    IF conflict_records IS NULL THEN
        -- Log the change
        INSERT INTO schedule_change_log (
            schedule_id, change_type, old_values, new_values, changed_by
        ) VALUES (
            p_schedule_id,
            'updated',
            row_to_json(current_schedule)::JSONB,
            jsonb_build_object(
                'start_time', new_start,
                'end_time', new_end,
                'route_name', COALESCE(p_route_name, current_schedule.route_name),
                'driver_id', COALESCE(p_driver_id, current_schedule.driver_id),
                'status', COALESCE(p_status, current_schedule.status)
            ),
            p_updated_by
        );
        
        -- Update the schedule
        UPDATE vehicle_schedules SET
            start_time = new_start,
            end_time = new_end,
            route_name = COALESCE(p_route_name, route_name),
            driver_id = COALESCE(p_driver_id, driver_id),
            status = COALESCE(p_status::schedule_status, status),
            updated_at = NOW()
        WHERE id = p_schedule_id;
        
        success := TRUE;
        conflicts := '[]'::JSONB;
        message := 'Schedule updated successfully';
    ELSE
        success := FALSE;
        conflicts := conflict_records;
        message := 'Update would create scheduling conflicts';
    END IF;
    
    RETURN QUERY SELECT success, conflicts, message;
END;
$$ LANGUAGE plpgsql;

-- Function to delete/cancel schedule (BST delete simulation)
CREATE OR REPLACE FUNCTION delete_vehicle_schedule(
    p_schedule_id UUID,
    p_deleted_by UUID DEFAULT NULL,
    p_reason TEXT DEFAULT NULL
) RETURNS TABLE(
    success BOOLEAN,
    message TEXT
) AS $$
DECLARE
    schedule_record RECORD;
BEGIN
    -- Get the schedule to delete
    SELECT * INTO schedule_record 
    FROM vehicle_schedules 
    WHERE id = p_schedule_id;
    
    IF NOT FOUND THEN
        success := FALSE;
        message := 'Schedule not found';
        RETURN NEXT;
        RETURN;
    END IF;
    
    -- Log the deletion
    INSERT INTO schedule_change_log (
        schedule_id, change_type, old_values, changed_by, change_reason
    ) VALUES (
        p_schedule_id,
        'deleted',
        row_to_json(schedule_record)::JSONB,
        p_deleted_by,
        p_reason
    );
    
    -- Soft delete by marking as cancelled
    UPDATE vehicle_schedules 
    SET status = 'cancelled', updated_at = NOW()
    WHERE id = p_schedule_id;
    
    success := TRUE;
    message := 'Schedule cancelled successfully';
    
    RETURN QUERY SELECT success, message;
END;
$$ LANGUAGE plpgsql;

-- Function to get schedule statistics (BST traversal simulation)
CREATE OR REPLACE FUNCTION get_schedule_statistics(
    p_start_date DATE DEFAULT CURRENT_DATE,
    p_end_date DATE DEFAULT CURRENT_DATE + INTERVAL '30 days'
) RETURNS TABLE(
    total_schedules BIGINT,
    active_schedules BIGINT,
    completed_schedules BIGINT,
    cancelled_schedules BIGINT,
    total_vehicles BIGINT,
    avg_utilization DECIMAL(5,2),
    peak_hour INTEGER,
    busiest_route VARCHAR(100)
) AS $$
BEGIN
    RETURN QUERY
    WITH schedule_stats AS (
        SELECT 
            COUNT(*) as total,
            COUNT(*) FILTER (WHERE status = 'active') as active,
            COUNT(*) FILTER (WHERE status = 'completed') as completed,
            COUNT(*) FILTER (WHERE status = 'cancelled') as cancelled,
            COUNT(DISTINCT vehicle_id) as vehicles
        FROM vehicle_schedules
        WHERE start_time::DATE BETWEEN p_start_date AND p_end_date
    ),
    utilization_stats AS (
        SELECT 
            AVG(daily_utilization) as avg_util
        FROM (
            SELECT 
                vehicle_id,
                DATE(start_time) as schedule_date,
                SUM(EXTRACT(EPOCH FROM (end_time - start_time)) / 3600) / 16 * 100 as daily_utilization
            FROM vehicle_schedules
            WHERE start_time::DATE BETWEEN p_start_date AND p_end_date
                AND status != 'cancelled'
            GROUP BY vehicle_id, DATE(start_time)
        ) daily_utils
    ),
    peak_hour_stats AS (
        SELECT 
            EXTRACT(HOUR FROM start_time) as hour,
            COUNT(*) as schedule_count
        FROM vehicle_schedules
        WHERE start_time::DATE BETWEEN p_start_date AND p_end_date
            AND status != 'cancelled'
        GROUP BY EXTRACT(HOUR FROM start_time)
        ORDER BY schedule_count DESC
        LIMIT 1
    ),
    route_stats AS (
        SELECT 
            route_name,
            COUNT(*) as usage_count
        FROM vehicle_schedules
        WHERE start_time::DATE BETWEEN p_start_date AND p_end_date
            AND status != 'cancelled'
        GROUP BY route_name
        ORDER BY usage_count DESC
        LIMIT 1
    )
    SELECT 
        ss.total,
        ss.active,
        ss.completed,
        ss.cancelled,
        ss.vehicles,
        COALESCE(us.avg_util, 0)::DECIMAL(5,2),
        COALESCE(phs.hour, 0)::INTEGER,
        COALESCE(rs.route_name, 'N/A')::VARCHAR(100)
    FROM schedule_stats ss
    CROSS JOIN utilization_stats us
    LEFT JOIN peak_hour_stats phs ON TRUE
    LEFT JOIN route_stats rs ON TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to optimize schedule suggestions
CREATE OR REPLACE FUNCTION get_optimization_suggestions(
    p_date DATE DEFAULT CURRENT_DATE
) RETURNS TABLE(
    suggestion_type VARCHAR(50),
    vehicle_id VARCHAR(20),
    description TEXT,
    priority INTEGER,
    potential_saving_hours DECIMAL(4,2)
) AS $$
BEGIN
    -- Underutilized vehicles
    RETURN QUERY
    SELECT 
        'underutilized'::VARCHAR(50),
        vs.vehicle_id,
        'Vehicle has low utilization - consider adding more routes'::TEXT,
        3::INTEGER,
        (8.0 - daily_hours)::DECIMAL(4,2)
    FROM (
        SELECT 
            vehicle_id,
            SUM(EXTRACT(EPOCH FROM (end_time - start_time)) / 3600) as daily_hours
        FROM vehicle_schedules
        WHERE start_time::DATE = p_date
            AND status != 'cancelled'
        GROUP BY vehicle_id
        HAVING SUM(EXTRACT(EPOCH FROM (end_time - start_time)) / 3600) < 4
    ) vs;
    
    -- Overutilized vehicles
    RETURN QUERY
    SELECT 
        'overutilized'::VARCHAR(50),
        vs.vehicle_id,
        'Vehicle is overutilized - consider redistributing routes'::TEXT,
        2::INTEGER,
        (daily_hours - 12.0)::DECIMAL(4,2)
    FROM (
        SELECT 
            vehicle_id,
            SUM(EXTRACT(EPOCH FROM (end_time - start_time)) / 3600) as daily_hours
        FROM vehicle_schedules
        WHERE start_time::DATE = p_date
            AND status != 'cancelled'
        GROUP BY vehicle_id
        HAVING SUM(EXTRACT(EPOCH FROM (end_time - start_time)) / 3600) > 12
    ) vs;
    
    -- Gaps that could be optimized
    RETURN QUERY
    SELECT 
        'gap_optimization'::VARCHAR(50),
        vehicle_id,
        'Large gap between schedules - consider filling or optimizing'::TEXT,
        4::INTEGER,
        (gap_hours)::DECIMAL(4,2)
    FROM (
        SELECT 
            vehicle_id,
            EXTRACT(EPOCH FROM (
                LEAD(start_time) OVER (PARTITION BY vehicle_id ORDER BY start_time) - end_time
            )) / 3600 as gap_hours
        FROM vehicle_schedules
        WHERE start_time::DATE = p_date
            AND status != 'cancelled'
    ) gaps
    WHERE gap_hours > 2;
    
    RETURN;
END;
$$ LANGUAGE plpgsql;

-- Function to batch insert schedules with conflict resolution
CREATE OR REPLACE FUNCTION batch_insert_schedules(
    p_schedules JSONB,
    p_created_by UUID DEFAULT NULL
) RETURNS TABLE(
    inserted_count INTEGER,
    conflict_count INTEGER,
    conflicts JSONB
) AS $$
DECLARE
    schedule_item JSONB;
    insert_result RECORD;
    total_inserted INTEGER := 0;
    total_conflicts INTEGER := 0;
    all_conflicts JSONB := '[]'::JSONB;
BEGIN
    -- Process each schedule in the batch
    FOR schedule_item IN SELECT * FROM jsonb_array_elements(p_schedules)
    LOOP
        SELECT * INTO insert_result
        FROM insert_vehicle_schedule(
            (schedule_item->>'vehicle_id')::VARCHAR(20),
            (schedule_item->>'start_time')::TIMESTAMPTZ,
            (schedule_item->>'end_time')::TIMESTAMPTZ,
            (schedule_item->>'route_name')::VARCHAR(100),
            (schedule_item->>'driver_id')::UUID,
            (schedule_item->>'trip_id')::UUID,
            p_created_by
        );
        
        IF insert_result.success THEN
            total_inserted := total_inserted + 1;
        ELSE
            total_conflicts := total_conflicts + 1;
            all_conflicts := all_conflicts || insert_result.conflicts;
        END IF;
    END LOOP;
    
    inserted_count := total_inserted;
    conflict_count := total_conflicts;
    conflicts := all_conflicts;
    
    RETURN QUERY SELECT inserted_count, conflict_count, conflicts;
END;
$$ LANGUAGE plpgsql;

-- Function to get vehicle schedule tree structure (for BST visualization)
CREATE OR REPLACE FUNCTION get_schedule_tree_structure(
    p_vehicle_id VARCHAR(20),
    p_date DATE
) RETURNS TABLE(
    level INTEGER,
    node_id UUID,
    parent_id UUID,
    start_time TIMESTAMPTZ,
    end_time TIMESTAMPTZ,
    route_name VARCHAR(100),
    is_left_child BOOLEAN
) AS $$
BEGIN
    -- This is a simplified tree structure representation
    -- In a real BST implementation, this would show the actual tree structure
    RETURN QUERY
    WITH RECURSIVE schedule_tree AS (
        SELECT 
            1 as level,
            vs.id as node_id,
            NULL::UUID as parent_id,
            vs.start_time,
            vs.end_time,
            vs.route_name,
            FALSE as is_left_child,
            ROW_NUMBER() OVER (ORDER BY vs.start_time) as rn
        FROM vehicle_schedules vs
        WHERE vs.vehicle_id = p_vehicle_id
            AND vs.start_time::DATE = p_date
            AND vs.status != 'cancelled'
        ORDER BY vs.start_time
    )
    SELECT 
        st.level,
        st.node_id,
        st.parent_id,
        st.start_time,
        st.end_time,
        st.route_name,
        st.is_left_child
    FROM schedule_tree st
    ORDER BY st.start_time;
END;
$$ LANGUAGE plpgsql;
