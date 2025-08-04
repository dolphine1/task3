# Vehicle Scheduling Database

This directory contains the database schema, migrations, and setup scripts for the Vehicle Scheduling System with Binary Search Tree optimization.

## Features

- **BST-Optimized Schema**: Database design that supports efficient time-based queries similar to BST operations
- **Conflict Detection**: GIST exclusion constraints prevent overlapping vehicle schedules
- **Performance Indexes**: B-tree and GIST indexes for optimal query performance
- **Audit Trail**: Complete change logging for all schedule modifications
- **Optimization Functions**: Built-in functions for schedule optimization and analysis

## Files

- `schema.sql` - Complete database schema with sample data
- `001_initial_migration.sql` - Initial migration with tables and indexes
- `functions.sql` - Database functions for BST-like operations
- `setup.sh` - Automated setup script
- `README.md` - This documentation

## Quick Start

### Prerequisites

- PostgreSQL 12+ with extensions:
  - `uuid-ossp` (for UUID generation)
  - `btree_gist` (for exclusion constraints)

### Setup

1. **Automatic Setup** (Recommended):
   ```bash
   # Set environment variables
   export DB_HOST=localhost
   export DB_PORT=5432
   export DB_NAME=vehicle_scheduling
   export DB_USER=postgres
   export DB_PASSWORD=your_password
   
   # Run setup script
   ./setup.sh
   ```

2. **Manual Setup**:
   ```bash
   # Create database
   createdb vehicle_scheduling
   
   # Run migrations
   psql -d vehicle_scheduling -f 001_initial_migration.sql
   psql -d vehicle_scheduling -f functions.sql
   ```

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DB_HOST` | Database host | localhost |
| `DB_PORT` | Database port | 5432 |
| `DB_NAME` | Database name | vehicle_scheduling |
| `DB_USER` | Database user | postgres |
| `DB_PASSWORD` | Database password | (required) |
| `APP_DB_USER` | Application user | (optional) |
| `APP_DB_PASSWORD` | Application password | (optional) |

## Database Schema

### Core Tables

#### `vehicle_schedules`
The main table optimized for BST-like operations:
- **Primary Key**: `id` (UUID)
- **BST Key**: `start_time` (TIMESTAMPTZ) - used for tree ordering
- **Conflict Prevention**: GIST exclusion constraint on time ranges
- **Indexes**: B-tree indexes on start_time, end_time, and composite keys

```sql
-- Example BST-like query (range search)
SELECT * FROM vehicle_schedules 
WHERE start_time BETWEEN '2025-08-04 08:00' AND '2025-08-04 18:00'
ORDER BY start_time;
```

#### Supporting Tables
- `users` - Drivers and dispatchers
- `vehicles` - Vehicle fleet information
- `routes` - Available routes with timing data
- `trips` - Trip details linked to schedules
- `schedule_change_log` - Audit trail for all changes

### BST-Optimized Functions

#### Conflict Detection (BST Insert)
```sql
SELECT * FROM insert_vehicle_schedule(
    'VH001',                    -- vehicle_id
    '2025-08-04 09:00:00+00',  -- start_time
    '2025-08-04 11:00:00+00',  -- end_time
    'Downtown Circuit'          -- route_name
);
```

#### Range Search (BST Traversal)
```sql
SELECT * FROM search_schedules_by_time_range(
    '2025-08-04 00:00:00+00',  -- start_time
    '2025-08-04 23:59:59+00'   -- end_time
);
```

#### Available Slots (BST Gap Finding)
```sql
SELECT * FROM find_available_slots(
    'VH001',        -- vehicle_id
    '2025-08-04',   -- date
    120             -- duration_minutes
);
```

#### Schedule Update with Conflict Check
```sql
SELECT * FROM update_vehicle_schedule(
    'schedule-uuid',            -- schedule_id
    '2025-08-04 10:00:00+00',  -- new_start_time
    '2025-08-04 12:00:00+00'   -- new_end_time
);
```

#### Batch Operations
```sql
SELECT * FROM batch_insert_schedules('[
    {
        "vehicle_id": "VH001",
        "start_time": "2025-08-04T09:00:00Z",
        "end_time": "2025-08-04T11:00:00Z",
        "route_name": "Downtown Circuit"
    }
]'::jsonb);
```

## Performance Features

### Indexes for BST Operations

1. **B-tree Indexes** (simulating BST structure):
   - `idx_vehicle_schedules_start_time_btree` - Primary BST ordering
   - `idx_vehicle_schedules_vehicle_start_time` - Vehicle-specific BST
   - `idx_vehicle_schedules_status_start_time` - Status-filtered BST

2. **GIST Indexes** (for range operations):
   - `idx_vehicle_schedules_time_range_gist` - Efficient overlap detection
   - Exclusion constraint using GIST for conflict prevention

3. **Composite Indexes**:
   - Multiple column indexes for complex queries
   - Partial indexes for frequently accessed subsets

### Query Optimization

The database schema is designed to support these BST-like operations efficiently:

1. **Insert with Conflict Detection**: O(log n) average case
2. **Range Queries**: O(log n + k) where k is result size
3. **Point Lookups**: O(log n) with B-tree indexes
4. **Updates with Validation**: O(log n) conflict check + update

### Constraint-Based Conflict Prevention

```sql
-- GIST exclusion constraint prevents overlapping schedules
CONSTRAINT no_overlap EXCLUDE USING gist (
    vehicle_id WITH =,
    tstzrange(start_time, end_time) WITH &&
) WHERE (status != 'cancelled')
```

This constraint provides database-level guarantee against scheduling conflicts, similar to BST insertion rules.

## Monitoring and Analytics

### Performance Views

```sql
-- Schedule optimization analysis
SELECT * FROM schedule_optimization_view 
WHERE schedule_date = CURRENT_DATE;

-- Vehicle performance statistics
SELECT * FROM vehicle_performance_stats 
ORDER BY total_schedules DESC;
```

### Optimization Functions

```sql
-- Get optimization suggestions
SELECT * FROM get_optimization_suggestions(CURRENT_DATE);

-- Get schedule statistics
SELECT * FROM get_schedule_statistics(
    CURRENT_DATE, 
    CURRENT_DATE + INTERVAL '7 days'
);
```

## Maintenance

### Regular Tasks

1. **Refresh Materialized Views**:
   ```sql
   SELECT refresh_vehicle_performance_stats();
   ```

2. **Analyze Table Statistics**:
   ```sql
   ANALYZE vehicle_schedules;
   ```

3. **Reindex for Performance**:
   ```sql
   REINDEX INDEX CONCURRENTLY idx_vehicle_schedules_start_time_btree;
   ```

### Backup and Recovery

```bash
# Backup
pg_dump vehicle_scheduling > vehicle_scheduling_backup.sql

# Restore
psql vehicle_scheduling < vehicle_scheduling_backup.sql
```

## Development and Testing

### Sample Data

The setup script includes sample data for:
- 5 vehicles (VH001-VH005)
- 6 users (5 drivers + 1 dispatcher)
- 7 routes with different characteristics
- Sample schedules for testing

### Testing Functions

```sql
-- Test conflict detection
SELECT * FROM insert_vehicle_schedule(
    'VH001', NOW(), NOW() + INTERVAL '2 hours', 'Test Route'
);

-- Test the same time slot (should conflict)
SELECT * FROM insert_vehicle_schedule(
    'VH001', NOW(), NOW() + INTERVAL '2 hours', 'Another Route'
);
```

## Troubleshooting

### Common Issues

1. **Extension Missing**:
   ```sql
   CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
   CREATE EXTENSION IF NOT EXISTS "btree_gist";
   ```

2. **Index Creation Fails**:
   ```sql
   -- Check for existing indexes
   SELECT indexname FROM pg_indexes WHERE tablename = 'vehicle_schedules';
   ```

3. **Constraint Violations**:
   ```sql
   -- Check for overlapping schedules
   SELECT * FROM check_schedule_conflict('VH001', start_time, end_time);
   ```

### Performance Tuning

1. **Check Query Plans**:
   ```sql
   EXPLAIN ANALYZE SELECT * FROM vehicle_schedules 
   WHERE start_time BETWEEN '2025-08-04' AND '2025-08-05';
   ```

2. **Monitor Index Usage**:
   ```sql
   SELECT schemaname, tablename, indexname, idx_scan, idx_tup_read, idx_tup_fetch
   FROM pg_stat_user_indexes 
   WHERE tablename = 'vehicle_schedules';
   ```

## Security Considerations

- Use application-specific database users with limited privileges
- Enable row-level security if multi-tenant
- Regular security updates for PostgreSQL
- Encrypt sensitive data (driver licenses, etc.)
- Audit trail is automatically maintained for all changes

## Integration with Application

The database functions are designed to be called directly from the Nuxt.js application:

```typescript
// Example usage in composable
const insertSchedule = async (schedule: TimeSlot) => {
  const result = await $fetch('/api/schedules', {
    method: 'POST',
    body: { 
      vehicle_id: schedule.vehicleId,
      start_time: schedule.startTime,
      end_time: schedule.endTime,
      route_name: schedule.route
    }
  });
  return result;
};
```

The API layer should call the corresponding database functions to maintain the BST-like behavior and constraints.
