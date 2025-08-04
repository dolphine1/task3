# Vehicle Scheduling System with Binary Search Tree

A comprehensive vehicle scheduling system built with **Nuxt.js** and **TypeScript**, featuring an efficient **Binary Search Tree (BST)** implementation for optimal time-slot management and conflict prevention.

##  Features

### Core BST Implementation
- **Efficient Time-Slot Management**: O(log n) insertion, search, and deletion operations
- **Conflict Detection**: Automatic detection and prevention of overlapping schedules
- **Range Queries**: Fast retrieval of schedules within time ranges
- **Auto-Balancing**: Maintain optimal BST performance over time
- **Batch Operations**: Efficient bulk scheduling with conflict resolution

### Database Optimization
- **PostgreSQL Schema**: Optimized for BST-like operations with time-based indexing
- **GIST Exclusion Constraints**: Database-level conflict prevention
- **Performance Indexes**: B-tree and GIST indexes for optimal query performance
- **Audit Trail**: Complete change logging for schedule modifications
- **Analytics Views**: Built-in reporting and optimization suggestions

### User Interface
- **Interactive Timeline**: Drag-and-drop schedule management
- **Visual Conflict Detection**: Real-time conflict indicators
- **Vehicle Utilization Dashboard**: Performance metrics and analytics
- **Bulk Scheduling Interface**: Efficient batch operations
- **Responsive Design**: Mobile-friendly interface

##  Project Structure

```
vehicle-scheduling-system/
├── utils/
│   └── VehicleScheduleBST.ts          # Core BST implementation
├── composables/
│   └── useVehicleScheduling.ts        # Vue composable for scheduling logic
├── pages/
│   └── scheduling/
│       └── vehicles.vue               # Main scheduling interface
├── components/
│   └── scheduling/
│       └── ScheduleTimeline.vue       # Interactive timeline component
├── database/
│   ├── schema.sql                     # Complete database schema
│   ├── 001_initial_migration.sql     # Database migration
│   ├── functions.sql                  # BST-optimized database functions
│   ├── setup.sh                      # Automated database setup
│   └── README.md                      # Database documentation
└── README.md                          # This file
```

##  Quick Start

### Prerequisites

- Node.js 18+ 
- PostgreSQL 12+ with extensions: `uuid-ossp`, `btree_gist`
- Git

### Installation

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd vehicle-scheduling-system
   ```

2. **Install dependencies**:
   ```bash
   npm install
   ```

3. **Set up the database**:
   ```bash
   cd database
   export DB_PASSWORD=your_postgres_password
   ./setup.sh
   ```

4. **Configure environment** (create `.env` file):
   ```env
   DATABASE_URL=postgresql://postgres:password@localhost:5432/vehicle_scheduling
   ```

5. **Start development server**:
   ```bash
   npm run dev
   ```

6. **Open the application**:
   Navigate to `http://localhost:3000/scheduling/vehicles`

##  Core Components

### 1. Binary Search Tree Implementation

Located in `utils/VehicleScheduleBST.ts`:

```typescript
class VehicleScheduleBST {
  // O(log n) insertion with conflict detection
  insert(timeSlot: TimeSlot): boolean
  
  // O(log n + k) range search where k = result size
  search(startTime: Date, endTime: Date): TimeSlot[]
  
  // O(log n) conflict detection
  findConflicts(newSlot: TimeSlot): TimeSlot[]
  
  // O(log n) deletion
  deleteTimeSlot(id: string): boolean
  
  // Gap finding for available slots
  getAvailableSlots(date: Date, duration: number): TimeSlot[]
  
  // Tree balancing for optimal performance
  balanceTree(): void
}
```

### 2. Vue Composable

Located in `composables/useVehicleScheduling.ts`:

```typescript
export const useVehicleScheduling = () => {
  // Reactive BST instance
  const scheduleBST = ref(new VehicleScheduleBST())
  
  // CRUD operations
  const addTimeSlot = async (timeSlot: Omit<TimeSlot, 'id'>): Promise<boolean>
  const updateTimeSlot = async (id: string, updates: Partial<TimeSlot>): Promise<boolean>
  const deleteTimeSlot = async (id: string): Promise<boolean>
  
  // Batch operations
  const batchSchedule = async (timeSlots: Omit<TimeSlot, 'id'>[]): Promise<BatchResult>
  
  // Analytics and optimization
  const optimizeSchedule = (): OptimizationSuggestions
  const vehicleUtilization = computed(() => Map<string, UtilizationStats>)
}
```

### 3. Interactive Timeline

Located in `components/scheduling/ScheduleTimeline.vue`:

- **Drag & Drop**: Move schedules between time slots and vehicles
- **Resize Handles**: Adjust schedule duration visually
- **Conflict Visualization**: Real-time conflict indicators
- **Time Grid**: 24-hour timeline with hourly divisions
- **Status Indicators**: Color-coded schedule statuses

### 4. Database Functions

Located in `database/functions.sql`:

```sql
-- BST insertion with conflict detection
SELECT * FROM insert_vehicle_schedule(vehicle_id, start_time, end_time, route_name);

-- Range search (BST traversal)
SELECT * FROM search_schedules_by_time_range(start_time, end_time);

-- Available slot finding (BST gap detection)  
SELECT * FROM find_available_slots(vehicle_id, date, duration_minutes);

-- Batch operations
SELECT * FROM batch_insert_schedules(schedules_json);
```

##  User Interface Features

### Dashboard
- **Real-time Statistics**: Total schedules, active vehicles, tree height, efficiency metrics
- **Vehicle Utilization Chart**: Visual representation of vehicle usage
- **Optimization Suggestions**: AI-powered recommendations for schedule improvements

### Schedule Management
- **Add/Edit Modal**: Form-based schedule creation and modification
- **Conflict Detection**: Real-time validation with visual warnings
- **Bulk Operations**: Import/export and batch scheduling capabilities
- **Search & Filter**: Advanced filtering by vehicle, route, driver, status

### Timeline View
- **Interactive Timeline**: 24-hour view with drag-and-drop functionality
- **Multi-Vehicle Display**: Simultaneous view of all vehicle schedules
- **Zoom Controls**: Navigate between day, week, and month views
- **Legend**: Color-coded status indicators

##  Performance Features

### BST Optimizations
- **Time Complexity**: O(log n) for most operations
- **Auto-Balancing**: Maintains optimal tree structure
- **Memory Efficient**: Minimal memory overhead
- **Conflict Prevention**: Pre-insertion validation

### Database Performance
- **B-tree Indexes**: Optimized for time-based queries
- **GIST Constraints**: Database-level conflict prevention
- **Materialized Views**: Pre-computed analytics
- **Query Optimization**: Efficient range and point queries

### UI Performance
- **Virtual Scrolling**: Handle large datasets efficiently
- **Debounced Search**: Optimized search operations
- **Lazy Loading**: On-demand component loading
- **Caching**: Intelligent data caching strategies

##  Configuration

### Environment Variables

```env
# Database Configuration
DATABASE_URL=postgresql://user:password@host:port/database
DB_HOST=localhost
DB_PORT=5432
DB_NAME=vehicle_scheduling
DB_USER=postgres
DB_PASSWORD=your_password

# Application Configuration
NUXT_PUBLIC_API_BASE=/api
NUXT_PUBLIC_APP_NAME="Vehicle Scheduling System"
```

### Nuxt Configuration

```typescript
// nuxt.config.ts
export default defineNuxtConfig({
  devtools: { enabled: true },
  css: ['~/assets/css/main.css'],
  runtimeConfig: {
    databaseUrl: process.env.DATABASE_URL,
    public: {
      apiBase: process.env.NUXT_PUBLIC_API_BASE || '/api'
    }
  }
})
```

##  Testing & Development

### Sample Data Generation

The system includes built-in demo data generation:

```typescript
// Generate sample schedules for testing
const { generateDemoData } = useVehicleScheduling()
await generateDemoData()
```

### BST Algorithm Testing

```typescript
// Test conflict detection
const conflicts = scheduleBST.findConflicts(newTimeSlot)

// Test range queries
const schedules = scheduleBST.search(startDate, endDate)

// Test tree balancing
scheduleBST.balanceTree()
const stats = scheduleBST.getStats()
```

### Database Testing

```sql
-- Test BST functions
SELECT * FROM insert_vehicle_schedule('VH001', NOW(), NOW() + INTERVAL '2 hours', 'Test Route');

-- Test conflict detection
SELECT * FROM check_schedule_conflict('VH001', NOW(), NOW() + INTERVAL '1 hour');

-- Performance testing
EXPLAIN ANALYZE SELECT * FROM vehicle_schedules WHERE start_time BETWEEN '2025-08-04' AND '2025-08-05';
```

##  Analytics & Reporting

### Vehicle Utilization
- **Efficiency Metrics**: Percentage utilization per vehicle
- **Underutilized Vehicles**: Vehicles with low usage
- **Overutilized Vehicles**: Vehicles requiring redistribution

### Schedule Optimization
- **Gap Analysis**: Identify inefficient scheduling gaps
- **Route Optimization**: Suggest better route assignments
- **Driver Utilization**: Track driver assignment efficiency

### Performance Analytics
- **BST Statistics**: Tree height, balance factor, operation counts
- **Database Performance**: Query times, index usage, cache hits
- **User Interface**: Response times, user interactions

##  Troubleshooting

### Common Issues

1. **Database Connection Failed**:
   ```bash
   # Check PostgreSQL service
   sudo service postgresql status
   
   # Verify connection settings
   psql -h localhost -U postgres -d vehicle_scheduling
   ```

2. **BST Performance Issues**:
   ```typescript
   // Check tree balance
   const stats = scheduleBST.getStats()
   console.log('Tree height:', stats.height)
   
   // Rebalance if needed
   if (stats.height > Math.log2(stats.totalSlots) * 2) {
     scheduleBST.balanceTree()
   }
   ```

3. **Conflict Detection Not Working**:
   ```sql
   -- Verify exclusion constraint
   SELECT conname, contype FROM pg_constraint WHERE conname = 'no_overlap';
   
   -- Check for data integrity
   SELECT vehicle_id, COUNT(*) FROM vehicle_schedules 
   WHERE status != 'cancelled' 
   GROUP BY vehicle_id, tstzrange(start_time, end_time) 
   HAVING COUNT(*) > 1;
   ```

### Performance Tuning

1. **Database Optimization**:
   ```sql
   -- Analyze table statistics
   ANALYZE vehicle_schedules;
   
   -- Check index usage
   SELECT schemaname, tablename, indexname, idx_scan 
   FROM pg_stat_user_indexes 
   WHERE tablename = 'vehicle_schedules';
   ```

2. **BST Optimization**:
   ```typescript
   // Monitor operation performance
   console.time('BST Insert')
   scheduleBST.insert(timeSlot)
   console.timeEnd('BST Insert')
   
   // Regular rebalancing
   setInterval(() => {
     if (shouldRebalance()) {
       scheduleBST.balanceTree()
     }
   }, 300000) // Every 5 minutes
   ```

### Development Guidelines

- **Code Style**: Follow TypeScript/Vue best practices
- **Testing**: Include unit tests for BST operations
- **Documentation**: Update README for new features
- **Performance**: Ensure O(log n) complexity for BST operations
- **Database**: Include migration scripts for schema changes


