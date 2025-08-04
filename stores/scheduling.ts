import { defineStore } from 'pinia'
import type { Vehicle, Schedule, TimeSlot } from '../types'

interface SchedulingState {
  vehicles: Vehicle[]
  schedules: Schedule[]
  selectedVehicle: Vehicle | null
  selectedDate: Date
  loading: boolean
  error: string | null
}

export const useSchedulingStore = defineStore('scheduling', {
  state: (): SchedulingState => ({
    vehicles: [],
    schedules: [],
    selectedVehicle: null,
    selectedDate: new Date(),
    loading: false,
    error: null
  }),

  getters: {
    availableVehicles: (state) => 
      state.vehicles.filter(vehicle => vehicle.status === 'active'),
    
    schedulesForDate: (state) => (date: Date) => 
      state.schedules.filter(schedule => 
        new Date(schedule.date).toDateString() === date.toDateString()
      ),
    
    vehicleSchedule: (state) => (vehicleId: string, date: Date) =>
      state.schedules.find(schedule => 
        schedule.vehicleId === vehicleId && 
        new Date(schedule.date).toDateString() === date.toDateString()
      )
  },

  actions: {
    async fetchVehicles() {
      this.loading = true
      try {
        const response = await $fetch('/api/vehicles') as { data?: Vehicle[], error?: string }
        if (response.error) throw new Error(response.error)
        this.vehicles = response.data || []
      } catch (err) {
        this.error = err instanceof Error ? err.message : 'Failed to fetch vehicles'
      } finally {
        this.loading = false
      }
    },

    async fetchSchedules(date: Date) {
      this.loading = true
      try {
        const response = await $fetch(`/api/schedules?date=${date.toISOString()}`) as { data?: Schedule[], error?: string }
        if (response.error) throw new Error(response.error)
        this.schedules = response.data || []
      } catch (err) {
        this.error = err instanceof Error ? err.message : 'Failed to fetch schedules'
      } finally {
        this.loading = false
      }
    },

    async createSchedule(schedule: Omit<Schedule, 'id'>) {
      this.loading = true
      try {
        const response = await $fetch('/api/schedules', {
          method: 'POST',
          body: schedule
        }) as { data?: Schedule, error?: string }
        if (response.error) throw new Error(response.error)
        if (response.data) {
          this.schedules.push(response.data)
          return response.data
        }
        throw new Error('No data returned')
      } catch (err) {
        this.error = err instanceof Error ? err.message : 'Failed to create schedule'
        throw err
      } finally {
        this.loading = false
      }
    },

    async updateSchedule(scheduleId: string, updates: Partial<Schedule>) {
      this.loading = true
      try {
        const response = await $fetch(`/api/schedules/${scheduleId}`, {
          method: 'PATCH',
          body: updates
        }) as { data?: Partial<Schedule>, error?: string }
        if (response.error) throw new Error(response.error)
        
        const index = this.schedules.findIndex(s => s.id === scheduleId)
        if (index !== -1 && response.data) {
          this.schedules[index] = { ...this.schedules[index], ...response.data }
        }
        return response.data
      } catch (err) {
        this.error = err instanceof Error ? err.message : 'Failed to update schedule'
        throw err
      } finally {
        this.loading = false
      }
    },

    async deleteSchedule(scheduleId: string) {
      this.loading = true
      try {
        const response = await $fetch(`/api/schedules/${scheduleId}`, {
          method: 'DELETE'
        }) as { error?: string }
        if (response.error) throw new Error(response.error)
        
        this.schedules = this.schedules.filter(s => s.id !== scheduleId)
      } catch (err) {
        this.error = err instanceof Error ? err.message : 'Failed to delete schedule'
        throw err
      } finally {
        this.loading = false
      }
    },

    selectVehicle(vehicle: Vehicle | null) {
      this.selectedVehicle = vehicle
    },

    setSelectedDate(date: Date) {
      this.selectedDate = date
      this.fetchSchedules(date)
    },

    clearError() {
      this.error = null
    }
  }
})
