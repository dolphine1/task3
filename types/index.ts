// Type definitions for the Vehicle Scheduling System
import type { Ref, ComputedRef } from 'vue'

// Forward declaration - will be imported where needed
export interface VehicleScheduleBST {
  insert(timeSlot: TimeSlot): boolean
  search(startTime: Date, endTime: Date): TimeSlot[]
  findConflicts(newSlot: TimeSlot): TimeSlot[]
  deleteTimeSlot(id: string): boolean
  getAvailableSlots(date: Date, duration: number): TimeSlot[]
  inOrderTraversal(): TimeSlot[]
  balanceTree(): void
  getStats(): BSTStatistics
  batchInsert(timeSlots: TimeSlot[]): { inserted: TimeSlot[]; conflicts: TimeSlot[] }
  getScheduleOptimizations(): ScheduleOptimizations
}

export interface TimeSlot {
  id: string
  vehicleId: string
  startTime: Date
  endTime: Date
  tripId?: string
  driverId?: string
  route: string
  status: 'scheduled' | 'active' | 'completed' | 'cancelled'
  priority?: number
  notes?: string
  createdAt?: Date
  updatedAt?: Date
}

export interface Schedule {
  id: string
  vehicleId: string
  date: Date
  timeSlots: TimeSlot[]
  totalDuration: number
  status: 'draft' | 'published' | 'active' | 'completed'
  createdAt: Date
  updatedAt: Date
}

export interface Vehicle {
  id: string
  vehicleId: string
  make: string
  model: string
  year: number
  licensePlate: string
  capacity: number
  fuelType: string
  status: 'active' | 'maintenance' | 'inactive'
  lastMaintenance?: Date
  nextMaintenance?: Date
  odometerReading?: number
}

export interface Driver {
  id: string
  username: string
  email: string
  firstName: string
  lastName: string
  phone?: string
  role: 'driver' | 'dispatcher' | 'admin'
  status: 'active' | 'inactive' | 'suspended'
  licenseNumber?: string
  licenseExpiry?: Date
}

export interface Route {
  id: string
  routeName: string
  startLocation: string
  endLocation: string
  waypoints?: any[]
  estimatedDuration: number // in minutes
  distanceKm: number
  maxCapacity?: number
  routeType: string
  status: 'active' | 'inactive'
}

export interface Trip {
  id: string
  tripNumber: string
  routeId: string
  status: 'planned' | 'in_progress' | 'completed' | 'cancelled'
  plannedStart: Date
  plannedEnd: Date
  actualStart?: Date
  actualEnd?: Date
  passengerCount: number
  fareCollected?: number
  fuelConsumption?: number
  notes?: string
}

export interface ScheduleNode {
  timeSlot: TimeSlot
  left: ScheduleNode | null
  right: ScheduleNode | null
}

export interface BSTStatistics {
  totalSlots: number
  height: number
  vehicles: Set<string>
  balanceFactor?: number
  avgDepth?: number
}

export interface ConflictResult {
  hasConflicts: boolean
  conflicts: TimeSlot[]
  message?: string
}

export interface BatchScheduleResult {
  successful: number
  failed: number
  conflicts: TimeSlot[]
  insertedSchedules: TimeSlot[]
  failedSchedules: Omit<TimeSlot, 'id'>[]
}

export interface UtilizationStats {
  totalHours: number
  scheduledSlots: number
  efficiency: number
  completionRate?: number
  averageTripDuration?: number
}

export interface OptimizationSuggestion {
  type: 'underutilized' | 'overutilized' | 'gap_optimization' | 'route_optimization'
  vehicleId: string
  description: string
  priority: number
  potentialSavingHours: number
  recommendation?: string
}

export interface ScheduleOptimizations {
  underutilizedVehicles: string[]
  overutilizedVehicles: string[]
  suggestions: string[]
  optimizationScore?: number
}

export interface TimelineData {
  vehicleId: string
  schedules: TimeSlot[]
  utilization?: number
  conflicts?: TimeSlot[]
}

export interface ScheduleFormData {
  vehicleId: string
  startTime: string
  endTime: string
  route: string
  driverId?: string
  status: TimeSlot['status']
  priority?: number
  notes?: string
}

export interface ScheduleFilters {
  vehicleId?: string
  driverId?: string
  route?: string
  status?: TimeSlot['status']
  startDate?: Date
  endDate?: Date
  searchQuery?: string
}

export interface DatabaseConfig {
  host: string
  port: number
  database: string
  username: string
  password: string
  ssl?: boolean
  pool?: {
    min: number
    max: number
    idleTimeoutMillis: number
  }
}

export interface APIResponse<T = any> {
  success: boolean
  data?: T
  error?: string
  message?: string
  timestamp: Date
}

export interface ScheduleChangeLog {
  id: string
  scheduleId: string
  changeType: 'created' | 'updated' | 'deleted' | 'cancelled'
  oldValues?: Partial<TimeSlot>
  newValues?: Partial<TimeSlot>
  changedBy?: string
  changeReason?: string
  timestamp: Date
}

export interface PerformanceMetrics {
  bstOperations: {
    insertTime: number
    searchTime: number
    deleteTime: number
    balanceTime: number
  }
  databaseOperations: {
    queryTime: number
    indexHits: number
    cacheHits: number
  }
  uiOperations: {
    renderTime: number
    interactionTime: number
  }
}

// Database function result types
export interface DBInsertResult {
  success: boolean
  schedule_id: string | null
  conflicts: any[]
}

export interface DBSearchResult {
  id: string
  vehicle_id: string
  start_time: Date
  end_time: Date
  route_name: string
  driver_id: string | null
  status: string
  priority: number
}

export interface DBAvailableSlot {
  slot_start: Date
  slot_end: Date
  duration_minutes: number
  slot_type: string
}

export interface DBUpdateResult {
  success: boolean
  conflicts: any[]
  message: string
}

export interface DBDeleteResult {
  success: boolean
  message: string
}

export interface DBStatistics {
  total_schedules: number
  active_schedules: number
  completed_schedules: number
  cancelled_schedules: number
  total_vehicles: number
  avg_utilization: number
  peak_hour: number
  busiest_route: string
}

export interface DBOptimizationSuggestion {
  suggestion_type: string
  vehicle_id: string
  description: string
  priority: number
  potential_saving_hours: number
}

// Event types for the scheduling system
export interface ScheduleEvent {
  type: 'schedule_created' | 'schedule_updated' | 'schedule_deleted' | 'conflict_detected'
  scheduleId: string
  vehicleId: string
  timestamp: Date
  data?: any
}

// Component prop types
export interface ScheduleTimelineProps {
  timelineData: TimelineData[]
  selectedDate: Date
  viewMode: 'day' | 'week' | 'month'
}

export interface ScheduleModalProps {
  isOpen: boolean
  editingSchedule?: TimeSlot | null
  vehicles: Vehicle[]
  drivers: Driver[]
  routes: Route[]
}

// Composable return types
export interface UseVehicleSchedulingReturn {
  // State
  scheduleBST: Readonly<Ref<VehicleScheduleBST>>
  vehicles: Readonly<Ref<string[]>>
  drivers: Readonly<Ref<string[]>>
  routes: Readonly<Ref<string[]>>
  loading: Readonly<Ref<boolean>>
  error: Readonly<Ref<string | null>>
  selectedDate: Ref<Date>
  selectedVehicle: Ref<string>
  viewMode: Ref<'day' | 'week' | 'month'>

  // Computed
  stats: ComputedRef<BSTStatistics>
  allSchedules: ComputedRef<TimeSlot[]>
  dailySchedules: ComputedRef<TimeSlot[]>
  vehicleSchedules: ComputedRef<TimeSlot[]>
  vehicleUtilization: ComputedRef<Map<string, UtilizationStats>>

  // Actions
  addTimeSlot: (timeSlot: Omit<TimeSlot, 'id'>) => Promise<boolean>
  updateTimeSlot: (id: string, updates: Partial<TimeSlot>) => Promise<boolean>
  deleteTimeSlot: (id: string) => Promise<boolean>
  findConflicts: (timeSlot: TimeSlot) => TimeSlot[]
  getAvailableSlots: (date: Date, duration: number) => TimeSlot[]
  batchSchedule: (timeSlots: Omit<TimeSlot, 'id'>[]) => Promise<BatchScheduleResult>
  optimizeSchedule: () => ScheduleOptimizations
  balanceTree: () => void

  // Search and filter
  searchSchedules: (query: string) => TimeSlot[]
  filterByStatus: (status: TimeSlot['status']) => TimeSlot[]
  filterByVehicle: (vehicleId: string) => TimeSlot[]
  filterByDateRange: (startDate: Date, endDate: Date) => TimeSlot[]

  // Timeline helpers
  getTimelineData: (date: Date) => TimelineData[]
  getConflictMatrix: () => { [key: string]: TimeSlot[] }

  // Demo data
  generateDemoData: () => Promise<void>

  // Utilities
  formatDuration: (startTime: Date, endTime: Date) => string
  formatTime: (date: Date) => string
}

// Error types
export class SchedulingError extends Error {
  constructor(
    message: string,
    public code: string,
    public details?: any
  ) {
    super(message)
    this.name = 'SchedulingError'
  }
}

export class ConflictError extends SchedulingError {
  constructor(conflicts: TimeSlot[], message = 'Schedule conflicts detected') {
    super(message, 'CONFLICT_ERROR', { conflicts })
  }
}

export class ValidationError extends SchedulingError {
  constructor(field: string, message: string) {
    super(`Validation error in ${field}: ${message}`, 'VALIDATION_ERROR', { field })
  }
}

export class DatabaseError extends SchedulingError {
  constructor(message: string, details?: any) {
    super(message, 'DATABASE_ERROR', details)
  }
}

// Utility types
export type ScheduleStatus = TimeSlot['status']
export type VehicleStatus = Vehicle['status']
export type UserRole = Driver['role']
export type OptimizationType = OptimizationSuggestion['type']

// Generic utility types
export type DeepPartial<T> = {
  [P in keyof T]?: T[P] extends object ? DeepPartial<T[P]> : T[P]
}

export type RequiredFields<T, K extends keyof T> = T & Required<Pick<T, K>>

export type OptionalFields<T, K extends keyof T> = Omit<T, K> & Partial<Pick<T, K>>

// Constants
export const SCHEDULE_STATUSES = ['scheduled', 'active', 'completed', 'cancelled'] as const
export const VEHICLE_STATUSES = ['active', 'maintenance', 'inactive'] as const
export const USER_ROLES = ['driver', 'dispatcher', 'admin'] as const
export const USER_STATUSES = ['active', 'inactive', 'suspended'] as const

// Default values
export const DEFAULT_SCHEDULE_DURATION = 120 // minutes
export const DEFAULT_WORKING_HOURS = { start: 6, end: 22 } // 6 AM to 10 PM
export const MAX_TREE_HEIGHT_RATIO = 2 // Rebalance when height > log2(n) * ratio
export const BATCH_SIZE_LIMIT = 100 // Maximum schedules per batch operation

// Validation rules
export const VALIDATION_RULES = {
  minScheduleDuration: 15, // minutes
  maxScheduleDuration: 480, // 8 hours
  maxAdvanceBooking: 365, // days
  minAdvanceBooking: 0, // days (can schedule for today)
  maxBatchSize: BATCH_SIZE_LIMIT
} as const

// API endpoints
export const API_ENDPOINTS = {
  schedules: '/api/schedules',
  vehicles: '/api/vehicles',
  drivers: '/api/drivers',
  routes: '/api/routes',
  analytics: '/api/analytics',
  optimization: '/api/optimization'
} as const
