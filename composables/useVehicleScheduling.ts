import { ref, computed, reactive, readonly } from 'vue'
import { VehicleScheduleBST } from '../utils/VehicleScheduleBST'
import type { TimeSlot, ScheduleNode, BatchScheduleResult, UtilizationStats, ScheduleOptimizations } from '../types'

export const useVehicleScheduling = () => {
  // State management
  const scheduleBST = ref(new VehicleScheduleBST())
  const vehicles = ref<string[]>(['VH001', 'VH002', 'VH003', 'VH004', 'VH005'])
  const drivers = ref<string[]>(['DR001', 'DR002', 'DR003', 'DR004', 'DR005'])
  const routes = ref<string[]>([
    'Downtown Circuit',
    'Airport Express',
    'University Route',
    'Shopping District',
    'Residential Loop',
    'Business Center',
    'Hospital Route'
  ])

  const loading = ref(false)
  const error = ref<string | null>(null)

  // Reactive state for UI
  const selectedDate = ref(new Date())
  const selectedVehicle = ref<string>('')
  const viewMode = ref<'day' | 'week' | 'month'>('day')

  // Statistics
  const stats = computed(() => scheduleBST.value.getStats())

  // Get all schedules
  const allSchedules = computed(() => scheduleBST.value.inOrderTraversal())

  // Get schedules for selected date
  const dailySchedules = computed(() => {
    const startOfDay = new Date(selectedDate.value)
    startOfDay.setHours(0, 0, 0, 0)
    
    const endOfDay = new Date(selectedDate.value)
    endOfDay.setHours(23, 59, 59, 999)

    return scheduleBST.value.search(startOfDay, endOfDay)
  })

  // Get schedules for selected vehicle
  const vehicleSchedules = computed(() => {
    if (!selectedVehicle.value) return []
    return allSchedules.value.filter(slot => slot.vehicleId === selectedVehicle.value)
  })

  // Vehicle utilization data
  const vehicleUtilization = computed(() => {
    const utilization = new Map<string, { 
      totalHours: number
      scheduledSlots: number
      efficiency: number
    }>()

    vehicles.value.forEach(vehicleId => {
      const vehicleSlots = allSchedules.value.filter(slot => slot.vehicleId === vehicleId)
      const totalHours = vehicleSlots.reduce((total, slot) => {
        const duration = (slot.endTime.getTime() - slot.startTime.getTime()) / (1000 * 60 * 60)
        return total + duration
      }, 0)

      utilization.set(vehicleId, {
        totalHours,
        scheduledSlots: vehicleSlots.length,
        efficiency: totalHours / 16 * 100 // Assuming 16-hour working day
      })
    })

    return utilization
  })

  // Actions
  const addTimeSlot = async (timeSlotData: Omit<TimeSlot, 'id'>): Promise<boolean> => {
    loading.value = true
    error.value = null

    try {
      const timeSlot: TimeSlot = {
        ...timeSlotData,
        id: generateId()
      }

      const success = scheduleBST.value.insert(timeSlot)
      
      if (!success) {
        error.value = 'Time slot conflicts with existing schedule'
        return false
      }

      // Simulate API call
      await new Promise(resolve => setTimeout(resolve, 500))
      
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Failed to add time slot'
      return false
    } finally {
      loading.value = false
    }
  }

  const updateTimeSlot = async (id: string, updates: Partial<TimeSlot>): Promise<boolean> => {
    loading.value = true
    error.value = null

    try {
      // Find existing slot
      const existingSlot = allSchedules.value.find(slot => slot.id === id)
      if (!existingSlot) {
        error.value = 'Time slot not found'
        return false
      }

      // Create updated slot
      const updatedSlot: TimeSlot = { ...existingSlot, ...updates }

      // Remove old slot and add updated one
      scheduleBST.value.deleteTimeSlot(id)
      const success = scheduleBST.value.insert(updatedSlot)

      if (!success) {
        // Rollback if there's a conflict
        scheduleBST.value.insert(existingSlot)
        error.value = 'Update would create scheduling conflict'
        return false
      }

      // Simulate API call
      await new Promise(resolve => setTimeout(resolve, 300))
      
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Failed to update time slot'
      return false
    } finally {
      loading.value = false
    }
  }

  const deleteTimeSlot = async (id: string): Promise<boolean> => {
    loading.value = true
    error.value = null

    try {
      const success = scheduleBST.value.deleteTimeSlot(id)
      
      if (!success) {
        error.value = 'Time slot not found'
        return false
      }

      // Simulate API call
      await new Promise(resolve => setTimeout(resolve, 300))
      
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Failed to delete time slot'
      return false
    } finally {
      loading.value = false
    }
  }

  const findConflicts = (timeSlot: TimeSlot): TimeSlot[] => {
    return scheduleBST.value.findConflicts(timeSlot)
  }

  const getAvailableSlots = (date: Date, duration: number): TimeSlot[] => {
    return scheduleBST.value.getAvailableSlots(date, duration)
  }

  const batchSchedule = async (timeSlots: Omit<TimeSlot, 'id'>[]): Promise<BatchScheduleResult> => {
    loading.value = true
    error.value = null

    try {
      const slotsWithIds: TimeSlot[] = timeSlots.map(slot => ({
        ...slot,
        id: generateId()
      }))

      const result = scheduleBST.value.batchInsert(slotsWithIds)

      // Simulate API call
      await new Promise(resolve => setTimeout(resolve, 1000))

      return {
        successful: result.inserted.length,
        failed: result.conflicts.length,
        conflicts: result.conflicts,
        insertedSchedules: result.inserted,
        failedSchedules: result.conflicts.map(c => ({
          vehicleId: c.vehicleId,
          startTime: c.startTime,
          endTime: c.endTime,
          route: c.route,
          driverId: c.driverId,
          status: c.status
        }))
      }
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Batch scheduling failed'
      return { 
        successful: 0, 
        failed: timeSlots.length, 
        conflicts: [],
        insertedSchedules: [],
        failedSchedules: timeSlots
      }
    } finally {
      loading.value = false
    }
  }

  const optimizeSchedule = (): ScheduleOptimizations => {
    return scheduleBST.value.getScheduleOptimizations()
  }

  const balanceTree = (): void => {
    scheduleBST.value.balanceTree()
  }

  // Search and filter functions
  const searchSchedules = (query: string): TimeSlot[] => {
    const lowercaseQuery = query.toLowerCase()
    return allSchedules.value.filter(slot => 
      slot.vehicleId.toLowerCase().includes(lowercaseQuery) ||
      slot.route.toLowerCase().includes(lowercaseQuery) ||
      slot.driverId?.toLowerCase().includes(lowercaseQuery) ||
      slot.tripId?.toLowerCase().includes(lowercaseQuery)
    )
  }

  const filterByStatus = (status: TimeSlot['status']): TimeSlot[] => {
    return allSchedules.value.filter(slot => slot.status === status)
  }

  const filterByVehicle = (vehicleId: string): TimeSlot[] => {
    return allSchedules.value.filter(slot => slot.vehicleId === vehicleId)
  }

  const filterByDateRange = (startDate: Date, endDate: Date): TimeSlot[] => {
    return scheduleBST.value.search(startDate, endDate)
  }

  // Timeline helpers
  const getTimelineData = (date: Date) => {
    const startOfDay = new Date(date)
    startOfDay.setHours(0, 0, 0, 0)
    
    const endOfDay = new Date(date)
    endOfDay.setHours(23, 59, 59, 999)

    const schedules = scheduleBST.value.search(startOfDay, endOfDay)
    
    // Group by vehicle
    const timelineData = vehicles.value.map(vehicleId => ({
      vehicleId,
      schedules: schedules.filter(slot => slot.vehicleId === vehicleId)
        .sort((a, b) => a.startTime.getTime() - b.startTime.getTime())
    }))

    return timelineData
  }

  const getConflictMatrix = (): { [key: string]: TimeSlot[] } => {
    const conflicts: { [key: string]: TimeSlot[] } = {}
    
    allSchedules.value.forEach(slot => {
      const slotConflicts = findConflicts(slot)
      if (slotConflicts.length > 0) {
        conflicts[slot.id] = slotConflicts
      }
    })

    return conflicts
  }

  // Demo data generation
  const generateDemoData = async (): Promise<void> => {
    loading.value = true
    
    try {
      const demoSlots: Omit<TimeSlot, 'id'>[] = []
      const today = new Date()
      
      // Generate schedules for next 7 days
      for (let day = 0; day < 7; day++) {
        const date = new Date(today)
        date.setDate(today.getDate() + day)
        
        vehicles.value.forEach((vehicleId, vehicleIndex) => {
          // Generate 2-4 random slots per vehicle per day
          const slotsPerDay = Math.floor(Math.random() * 3) + 2
          
          for (let slot = 0; slot < slotsPerDay; slot++) {
            const startHour = 6 + (slot * 4) + Math.floor(Math.random() * 2)
            const startTime = new Date(date)
            startTime.setHours(startHour, Math.floor(Math.random() * 60), 0, 0)
            
            const endTime = new Date(startTime)
            endTime.setHours(startHour + 2 + Math.floor(Math.random() * 2))
            
            demoSlots.push({
              vehicleId,
              startTime,
              endTime,
              tripId: `TRIP${Date.now()}-${Math.random().toString(36).substr(2, 5)}`,
              driverId: drivers.value[Math.floor(Math.random() * drivers.value.length)],
              route: routes.value[Math.floor(Math.random() * routes.value.length)],
              status: ['scheduled', 'active', 'completed'][Math.floor(Math.random() * 3)] as TimeSlot['status']
            })
          }
        })
      }

      await batchSchedule(demoSlots)
    } finally {
      loading.value = false
    }
  }

  // Utility functions
  const generateId = (): string => {
    return `TS${Date.now()}-${Math.random().toString(36).substr(2, 9)}`
  }

  const formatDuration = (startTime: Date, endTime: Date): string => {
    const duration = endTime.getTime() - startTime.getTime()
    const hours = Math.floor(duration / (1000 * 60 * 60))
    const minutes = Math.floor((duration % (1000 * 60 * 60)) / (1000 * 60))
    return `${hours}h ${minutes}m`
  }

  const formatTime = (date: Date): string => {
    return date.toLocaleTimeString('en-US', { 
      hour: '2-digit', 
      minute: '2-digit',
      hour12: false 
    })
  }

  // Export all functionality
  return {
    // State
    scheduleBST: readonly(scheduleBST),
    vehicles: readonly(vehicles),
    drivers: readonly(drivers),
    routes: readonly(routes),
    loading: readonly(loading),
    error: readonly(error),
    selectedDate,
    selectedVehicle,
    viewMode,

    // Computed
    stats,
    allSchedules,
    dailySchedules,
    vehicleSchedules,
    vehicleUtilization,

    // Actions
    addTimeSlot,
    updateTimeSlot,
    deleteTimeSlot,
    findConflicts,
    getAvailableSlots,
    batchSchedule,
    optimizeSchedule,
    balanceTree,

    // Search and filter
    searchSchedules,
    filterByStatus,
    filterByVehicle,
    filterByDateRange,

    // Timeline helpers
    getTimelineData,
    getConflictMatrix,

    // Demo data
    generateDemoData,

    // Utilities
    formatDuration,
    formatTime
  }
}
