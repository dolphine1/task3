<template>
  <div class="vehicle-scheduling-page">
    <!-- Header -->
    <div class="header">
      <h1 class="title">Vehicle Scheduling</h1>
      <div class="header-actions">
        <button @click="generateDemoData" :disabled="loading" class="btn btn-secondary">
          Generate Demo Data
        </button>
        <button @click="balanceTree" class="btn btn-accent">
          Balance Tree
        </button>
      </div>
    </div>

    <!-- Stats Dashboard -->
    <div class="stats-grid">
      <div class="stat-card">
        <h3>Total Schedules</h3>
        <p class="stat-number">{{ stats.totalSlots }}</p>
      </div>
      <div class="stat-card">
        <h3>Active Vehicles</h3>
        <p class="stat-number">{{ stats.vehicles.size }}</p>
      </div>
      <div class="stat-card">
        <h3>Tree Height</h3>
        <p class="stat-number">{{ stats.height }}</p>
      </div>
      <div class="stat-card">
        <h3>Efficiency</h3>
        <p class="stat-number">{{ averageEfficiency }}%</p>
      </div>
    </div>

    <!-- Filters and Controls -->
    <div class="controls-section">
      <div class="filters">
        <div class="filter-group">
          <label>Date:</label>
          <input 
            type="date" 
            v-model="selectedDateString" 
            class="input-field"
          />
        </div>
        <div class="filter-group">
          <label>Vehicle:</label>
          <select v-model="selectedVehicle" class="select-field">
            <option value="">All Vehicles</option>
            <option v-for="vehicle in vehicles" :key="vehicle" :value="vehicle">
              {{ vehicle }}
            </option>
          </select>
        </div>
        <div class="filter-group">
          <label>View:</label>
          <select v-model="viewMode" class="select-field">
            <option value="day">Day</option>
            <option value="week">Week</option>
            <option value="month">Month</option>
          </select>
        </div>
      </div>
      <button @click="showAddModal = true" class="btn btn-primary">
        Add Schedule
      </button>
    </div>

    <!-- Timeline Component -->
    <ScheduleTimeline 
      :timeline-data="timelineData"
      :selected-date="selectedDate"
      :view-mode="viewMode"
      @slot-click="handleSlotClick"
      @slot-drag="handleSlotDrag"
      @create-slot="handleCreateSlot"
    />

    <!-- Schedule List -->
    <div class="schedule-list-section">
      <h2>Schedule Details</h2>
      <div class="search-bar">
        <input 
          type="text" 
          v-model="searchQuery" 
          placeholder="Search schedules..."
          class="search-input"
        />
      </div>
      
      <div class="schedule-table">
        <div class="table-header">
          <div class="header-cell">Vehicle</div>
          <div class="header-cell">Time</div>
          <div class="header-cell">Route</div>
          <div class="header-cell">Driver</div>
          <div class="header-cell">Status</div>
          <div class="header-cell">Actions</div>
        </div>
        
        <div 
          v-for="schedule in filteredSchedules" 
          :key="schedule.id"
          class="table-row"
          :class="{ 'conflict': hasConflict(schedule) }"
        >
          <div class="cell">{{ schedule.vehicleId }}</div>
          <div class="cell">
            {{ formatTime(schedule.startTime) }} - {{ formatTime(schedule.endTime) }}
            <br>
            <small>{{ formatDuration(schedule.startTime, schedule.endTime) }}</small>
          </div>
          <div class="cell">{{ schedule.route }}</div>
          <div class="cell">{{ schedule.driverId || 'Unassigned' }}</div>
          <div class="cell">
            <span :class="`status-badge status-${schedule.status}`">
              {{ schedule.status }}
            </span>
          </div>
          <div class="cell">
            <button @click="editSchedule(schedule)" class="btn-icon">
              ✏️
            </button>
            <button @click="deleteSchedule(schedule.id)" class="btn-icon">
              🗑️
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Optimization Panel -->
    <div class="optimization-panel">
      <h2>Schedule Optimization</h2>
      <div class="optimization-content">
        <div class="utilization-chart">
          <h3>Vehicle Utilization</h3>
          <div v-for="[vehicleId, util] in vehicleUtilization" :key="vehicleId" class="utilization-bar">
            <span class="vehicle-label">{{ vehicleId }}</span>
            <div class="progress-bar">
              <div 
                class="progress-fill"
                :style="{ width: `${Math.min(util.efficiency, 100)}%` }"
                :class="getUtilizationClass(util.efficiency)"
              ></div>
            </div>
            <span class="utilization-text">{{ util.efficiency.toFixed(1) }}%</span>
          </div>
        </div>
        
        <div class="suggestions">
          <h3>Optimization Suggestions</h3>
          <div v-if="optimizations.suggestions.length === 0" class="no-suggestions">
            No optimization suggestions at this time.
          </div>
          <ul v-else>
            <li v-for="suggestion in optimizations.suggestions" :key="suggestion">
              {{ suggestion }}
            </li>
          </ul>
        </div>
      </div>
    </div>

    <!-- Add/Edit Modal -->
    <div v-if="showAddModal || editingSchedule" class="modal-overlay" @click="closeModal">
      <div class="modal-content" @click.stop>
        <h2>{{ editingSchedule ? 'Edit' : 'Add' }} Schedule</h2>
        <form @submit.prevent="saveSchedule">
          <div class="form-group">
            <label>Vehicle:</label>
            <select v-model="scheduleForm.vehicleId" required class="input-field">
              <option value="">Select Vehicle</option>
              <option v-for="vehicle in vehicles" :key="vehicle" :value="vehicle">
                {{ vehicle }}
              </option>
            </select>
          </div>
          
          <div class="form-group">
            <label>Start Time:</label>
            <input 
              type="datetime-local" 
              v-model="scheduleForm.startTime" 
              required 
              class="input-field"
            />
          </div>
          
          <div class="form-group">
            <label>End Time:</label>
            <input 
              type="datetime-local" 
              v-model="scheduleForm.endTime" 
              required 
              class="input-field"
            />
          </div>
          
          <div class="form-group">
            <label>Route:</label>
            <select v-model="scheduleForm.route" required class="input-field">
              <option value="">Select Route</option>
              <option v-for="route in routes" :key="route" :value="route">
                {{ route }}
              </option>
            </select>
          </div>
          
          <div class="form-group">
            <label>Driver:</label>
            <select v-model="scheduleForm.driverId" class="input-field">
              <option value="">Select Driver</option>
              <option v-for="driver in drivers" :key="driver" :value="driver">
                {{ driver }}
              </option>
            </select>
          </div>
          
          <div class="form-group">
            <label>Status:</label>
            <select v-model="scheduleForm.status" required class="input-field">
              <option value="scheduled">Scheduled</option>
              <option value="active">Active</option>
              <option value="completed">Completed</option>
              <option value="cancelled">Cancelled</option>
            </select>
          </div>
          
          <div class="form-actions">
            <button type="button" @click="closeModal" class="btn btn-secondary">
              Cancel
            </button>
            <button type="submit" :disabled="loading" class="btn btn-primary">
              {{ loading ? 'Saving...' : 'Save' }}
            </button>
          </div>
        </form>
        
        <!-- Conflict warnings -->
        <div v-if="formConflicts.length > 0" class="conflict-warning">
          <h3>⚠️ Scheduling Conflicts</h3>
          <ul>
            <li v-for="conflict in formConflicts" :key="conflict.id">
              {{ conflict.vehicleId }}: {{ formatTime(conflict.startTime) }} - {{ formatTime(conflict.endTime) }}
            </li>
          </ul>
        </div>
      </div>
    </div>

    <!-- Loading Overlay -->
    <div v-if="loading" class="loading-overlay">
      <div class="loading-spinner"></div>
    </div>

    <!-- Error Toast -->
    <div v-if="error" class="error-toast" @click="error = null">
      {{ error }}
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { useVehicleScheduling } from '../../composables/useVehicleScheduling'
import ScheduleTimeline from '../../components/scheduling/ScheduleTimeline.vue'
import type { TimeSlot } from '../../types'

// Composable
const {
  // State
  vehicles,
  drivers,
  routes,
  loading,
  error,
  selectedDate,
  selectedVehicle,
  viewMode,
  
  // Computed
  stats,
  allSchedules,
  dailySchedules,
  vehicleUtilization,
  
  // Actions
  addTimeSlot,
  updateTimeSlot,
  deleteTimeSlot,
  findConflicts,
  balanceTree,
  optimizeSchedule,
  generateDemoData,
  
  // Utilities
  formatDuration,
  formatTime,
  getTimelineData,
  searchSchedules
} = useVehicleScheduling()

// Local state
const showAddModal = ref(false)
const editingSchedule = ref<TimeSlot | null>(null)
const searchQuery = ref('')

// Form state
const scheduleForm = ref({
  vehicleId: '',
  startTime: '',
  endTime: '',
  route: '',
  driverId: '',
  status: 'scheduled' as TimeSlot['status']
})

// Computed
const selectedDateString = computed({
  get: () => selectedDate.value.toISOString().split('T')[0],
  set: (value: string) => {
    selectedDate.value = new Date(value)
  }
})

const timelineData = computed(() => getTimelineData(selectedDate.value))

const filteredSchedules = computed(() => {
  let schedules = selectedVehicle.value 
    ? allSchedules.value.filter(s => s.vehicleId === selectedVehicle.value)
    : dailySchedules.value

  if (searchQuery.value) {
    schedules = searchSchedules(searchQuery.value)
  }

  return schedules.sort((a, b) => a.startTime.getTime() - b.startTime.getTime())
})

const averageEfficiency = computed(() => {
  const efficiencies = Array.from(vehicleUtilization.value.values())
    .map(util => util.efficiency)
  
  if (efficiencies.length === 0) return 0
  
  return Math.round(efficiencies.reduce((sum, eff) => sum + eff, 0) / efficiencies.length)
})

const optimizations = computed(() => optimizeSchedule())

const formConflicts = computed(() => {
  if (!scheduleForm.value.vehicleId || !scheduleForm.value.startTime || !scheduleForm.value.endTime) {
    return []
  }

  const tempSlot: TimeSlot = {
    id: editingSchedule.value?.id || 'temp',
    vehicleId: scheduleForm.value.vehicleId,
    startTime: new Date(scheduleForm.value.startTime),
    endTime: new Date(scheduleForm.value.endTime),
    route: scheduleForm.value.route,
    driverId: scheduleForm.value.driverId,
    status: scheduleForm.value.status
  }

  return findConflicts(tempSlot)
})

// Methods
const handleSlotClick = (slot: TimeSlot) => {
  editSchedule(slot)
}

const handleSlotDrag = async (slot: TimeSlot, newStartTime: Date, newEndTime: Date) => {
  await updateTimeSlot(slot.id, {
    startTime: newStartTime,
    endTime: newEndTime
  })
}

const handleCreateSlot = (vehicleId: string, startTime: Date, endTime: Date) => {
  scheduleForm.value = {
    vehicleId,
    startTime: startTime.toISOString().slice(0, 16),
    endTime: endTime.toISOString().slice(0, 16),
    route: '',
    driverId: '',
    status: 'scheduled'
  }
  showAddModal.value = true
}

const editSchedule = (schedule: TimeSlot) => {
  editingSchedule.value = schedule
  scheduleForm.value = {
    vehicleId: schedule.vehicleId,
    startTime: schedule.startTime.toISOString().slice(0, 16),
    endTime: schedule.endTime.toISOString().slice(0, 16),
    route: schedule.route,
    driverId: schedule.driverId || '',
    status: schedule.status
  }
}

const saveSchedule = async () => {
  const timeSlotData = {
    vehicleId: scheduleForm.value.vehicleId,
    startTime: new Date(scheduleForm.value.startTime),
    endTime: new Date(scheduleForm.value.endTime),
    route: scheduleForm.value.route,
    driverId: scheduleForm.value.driverId || undefined,
    status: scheduleForm.value.status
  }

  let success = false

  if (editingSchedule.value) {
    success = await updateTimeSlot(editingSchedule.value.id, timeSlotData)
  } else {
    success = await addTimeSlot(timeSlotData)
  }

  if (success) {
    closeModal()
  }
}

const deleteSchedule = async (id: string) => {
  if (confirm('Are you sure you want to delete this schedule?')) {
    await deleteTimeSlot(id)
  }
}

const closeModal = () => {
  showAddModal.value = false
  editingSchedule.value = null
  scheduleForm.value = {
    vehicleId: '',
    startTime: '',
    endTime: '',
    route: '',
    driverId: '',
    status: 'scheduled'
  }
}

const hasConflict = (schedule: TimeSlot): boolean => {
  return findConflicts(schedule).length > 0
}

const getUtilizationClass = (efficiency: number): string => {
  if (efficiency < 50) return 'low'
  if (efficiency < 80) return 'medium'
  return 'high'
}

// Initialize with current date
selectedDate.value = new Date()
</script>

<style scoped>
.vehicle-scheduling-page {
  max-width: 1400px;
  margin: 0 auto;
  padding: 24px;
  font-family: 'Inter', 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
  background: linear-gradient(135deg, #f8fafc 0%, #e2e8f0 100%);
  min-height: 100vh;
}

.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 32px;
  padding: 24px;
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.title {
  margin: 0;
  background: linear-gradient(135deg, #1a202c 0%, #2d3748 50%, #4a5568 100%);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
  font-size: 2.25rem;
  font-weight: 800;
  letter-spacing: -0.025em;
}

.header-actions {
  display: flex;
  gap: 10px;
}

.stats-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
  gap: 24px;
  margin-bottom: 32px;
}

.stat-card {
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  padding: 24px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  text-align: center;
  border: 1px solid rgba(0, 0, 0, 0.06);
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
}

.stat-card:hover {
  transform: translateY(-2px);
  box-shadow: 
    0 8px 24px rgba(0, 0, 0, 0.1),
    0 2px 6px rgba(0, 0, 0, 0.05);
}

.stat-card h3 {
  margin: 0 0 12px 0;
  color: #6b7280;
  font-size: 0.875rem;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.05em;
}

.stat-number {
  margin: 0;
  font-size: 2.5rem;
  font-weight: 800;
  background: linear-gradient(135deg, #1a202c 0%, #2d3748 50%, #4a5568 100%);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
}

.controls-section {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 32px;
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  padding: 24px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.filters {
  display: flex;
  gap: 20px;
  align-items: center;
}

.filter-group {
  display: flex;
  flex-direction: column;
  gap: 5px;
}

.filter-group label {
  font-weight: 600;
  color: #2c3e50;
  font-size: 0.9rem;
}

.input-field, .select-field {
  padding: 12px 16px;
  border: 2px solid #e5e7eb;
  border-radius: 12px;
  font-size: 0.95rem;
  background: #ffffff;
  transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
  width: 100%;
}

.input-field:focus, .select-field:focus {
  outline: none;
  border-color: #3b82f6;
  box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.1);
}

.schedule-list-section {
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  padding: 24px;
  margin-bottom: 32px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.search-bar {
  margin-bottom: 24px;
}

.search-input {
  width: 100%;
  padding: 16px 20px;
  border: 2px solid #e5e7eb;
  border-radius: 12px;
  font-size: 1rem;
  transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
  background: #ffffff;
}

.search-input:focus {
  outline: none;
  border-color: #3b82f6;
  box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.1);
}

.schedule-table {
  border-radius: 12px;
  overflow: hidden;
  border: 1px solid #e5e7eb;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
}

.table-header {
  display: grid;
  grid-template-columns: 1fr 2fr 2fr 1fr 1fr 1fr;
  background: linear-gradient(135deg, #f8fafc 0%, #e2e8f0 100%);
  border-bottom: 2px solid #e5e7eb;
}

.header-cell {
  padding: 18px 16px;
  font-weight: 700;
  color: #374151;
  border-right: 1px solid #e5e7eb;
  font-size: 0.875rem;
  text-transform: uppercase;
  letter-spacing: 0.05em;
}

.table-row {
  display: grid;
  grid-template-columns: 1fr 2fr 2fr 1fr 1fr 1fr;
  border-bottom: 1px solid #f3f4f6;
  transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
  background: #ffffff;
}

.table-row:hover {
  background: linear-gradient(135deg, #f9fafb 0%, #f3f4f6 100%);
  transform: translateY(-1px);
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
}

.table-row.conflict {
  background: linear-gradient(135deg, #fef3c7 0%, #fde68a 100%);
  border-left: 4px solid #f59e0b;
}

.cell {
  padding: 18px 16px;
  border-right: 1px solid #f3f4f6;
  display: flex;
  flex-direction: column;
  justify-content: center;
  font-size: 0.9rem;
  color: #374151;
}

.status-badge {
  padding: 4px 8px;
  border-radius: 12px;
  font-size: 0.8rem;
  font-weight: 600;
  text-transform: uppercase;
  text-align: center;
}

.status-scheduled { background: #e3f2fd; color: #1976d2; }
.status-active { background: #e8f5e8; color: #388e3c; }
.status-completed { background: #f3e5f5; color: #7b1fa2; }
.status-cancelled { background: #ffebee; color: #d32f2f; }

.btn-icon {
  background: none;
  border: none;
  cursor: pointer;
  padding: 5px;
  margin: 0 2px;
  border-radius: 4px;
  transition: background-color 0.2s;
}

.btn-icon:hover {
  background-color: #f5f5f5;
}

.optimization-panel {
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  padding: 24px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  margin-bottom: 32px;
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.optimization-content {
  display: grid;
  grid-template-columns: 2fr 1fr;
  gap: 32px;
}

.utilization-bar {
  display: grid;
  grid-template-columns: 80px 1fr 60px;
  gap: 12px;
  align-items: center;
  margin-bottom: 12px;
}

.vehicle-label {
  font-weight: 600;
  color: #374151;
  font-size: 0.875rem;
}

.progress-bar {
  height: 8px;
  background: #e5e7eb;
  border-radius: 4px;
  overflow: hidden;
}

.progress-fill {
  height: 100%;
  transition: width 0.3s cubic-bezier(0.4, 0, 0.2, 1);
  border-radius: 4px;
}

.progress-fill.low { 
  background: linear-gradient(135deg, #ef4444 0%, #dc2626 100%);
}
.progress-fill.medium { 
  background: linear-gradient(135deg, #f59e0b 0%, #d97706 100%);
}
.progress-fill.high { 
  background: linear-gradient(135deg, #10b981 0%, #059669 100%);
}

.utilization-text {
  text-align: right;
  font-weight: 600;
  color: #374151;
  font-size: 0.875rem;
}

.suggestions ul {
  list-style: none;
  padding: 0;
}

.suggestions li {
  padding: 16px;
  margin-bottom: 8px;
  background: linear-gradient(135deg, #f0f9ff 0%, #e0f2fe 100%);
  border-radius: 12px;
  border-left: 4px solid #0ea5e9;
  font-size: 0.9rem;
  color: #374151;
  box-shadow: 0 2px 4px rgba(14, 165, 233, 0.1);
}

.no-suggestions {
  color: #6b7280;
  font-style: italic;
  text-align: center;
  padding: 24px;
  background: linear-gradient(135deg, #f9fafb 0%, #f3f4f6 100%);
  border-radius: 12px;
  border: 2px dashed #d1d5db;
}

.btn {
  padding: 12px 24px;
  border: none;
  border-radius: 12px;
  cursor: pointer;
  font-weight: 600;
  font-size: 14px;
  letter-spacing: 0.025em;
  transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
  position: relative;
  overflow: hidden;
}

.btn:before {
  content: '';
  position: absolute;
  top: 0;
  left: -100%;
  width: 100%;
  height: 100%;
  background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.2), transparent);
  transition: left 0.5s;
}

.btn:hover:before {
  left: 100%;
}

.btn-primary {
  background: linear-gradient(135deg, #3b82f6 0%, #1d4ed8 100%);
  color: white;
  box-shadow: 0 4px 12px rgba(59, 130, 246, 0.3);
}

.btn-primary:hover {
  background: linear-gradient(135deg, #2563eb 0%, #1e40af 100%);
  box-shadow: 0 6px 20px rgba(59, 130, 246, 0.4);
  transform: translateY(-1px);
}

.btn-secondary {
  background: linear-gradient(135deg, #6b7280 0%, #4b5563 100%);
  color: white;
  box-shadow: 0 4px 12px rgba(107, 114, 128, 0.3);
}

.btn-secondary:hover {
  background: linear-gradient(135deg, #374151 0%, #1f2937 100%);
  box-shadow: 0 6px 20px rgba(107, 114, 128, 0.4);
  transform: translateY(-1px);
}

.btn-accent {
  background: linear-gradient(135deg, #10b981 0%, #059669 100%);
  color: white;
  box-shadow: 0 4px 12px rgba(16, 185, 129, 0.3);
}

.btn-accent:hover {
  background: linear-gradient(135deg, #047857 0%, #065f46 100%);
  box-shadow: 0 6px 20px rgba(16, 185, 129, 0.4);
  transform: translateY(-1px);
}

.btn:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.6);
  backdrop-filter: blur(8px);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
  animation: fadeIn 0.2s ease-out;
}

@keyframes fadeIn {
  from { opacity: 0; }
  to { opacity: 1; }
}

@keyframes slideIn {
  from { 
    opacity: 0;
    transform: scale(0.9) translateY(-20px);
  }
  to { 
    opacity: 1;
    transform: scale(1) translateY(0);
  }
}

.modal-content {
  background: linear-gradient(135deg, #ffffff 0%, #f8fafc 100%);
  border-radius: 16px;
  padding: 32px;
  width: 90%;
  max-width: 520px;
  max-height: 90vh;
  overflow-y: auto;
  box-shadow: 
    0 20px 40px rgba(0, 0, 0, 0.15),
    0 8px 16px rgba(0, 0, 0, 0.1);
  border: 1px solid rgba(255, 255, 255, 0.2);
  animation: slideIn 0.3s cubic-bezier(0.4, 0, 0.2, 1);
}

.form-group {
  margin-bottom: 24px;
}

.form-group label {
  display: block;
  margin-bottom: 8px;
  font-weight: 600;
  color: #374151;
  font-size: 0.875rem;
  text-transform: uppercase;
  letter-spacing: 0.025em;
}

.form-actions {
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  margin-top: 32px;
}

.conflict-warning {
  margin-top: 24px;
  padding: 20px;
  background: linear-gradient(135deg, #fef3c7 0%, #fde68a 100%);
  border: 1px solid #f59e0b;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(245, 158, 11, 0.2);
}

.conflict-warning h3 {
  margin: 0 0 12px 0;
  color: #92400e;
  font-weight: 700;
}

.conflict-warning ul {
  margin: 0;
  padding-left: 20px;
}

.loading-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(255,255,255,0.8);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 2000;
}

.loading-spinner {
  width: 50px;
  height: 50px;
  border: 4px solid #e1e8ed;
  border-top: 4px solid #007bff;
  border-radius: 50%;
  animation: spin 1s linear infinite;
}

@keyframes spin {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(360deg); }
}

.error-toast {
  position: fixed;
  top: 20px;
  right: 20px;
  background: #dc3545;
  color: white;
  padding: 15px 20px;
  border-radius: 4px;
  cursor: pointer;
  z-index: 1500;
  animation: slideIn 0.3s ease;
}

@keyframes slideIn {
  from { transform: translateX(100%); }
  to { transform: translateX(0); }
}

@media (max-width: 768px) {
  .controls-section {
    flex-direction: column;
    gap: 20px;
  }
  
  .filters {
    flex-direction: column;
    width: 100%;
  }
  
  .optimization-content {
    grid-template-columns: 1fr;
  }
  
  .table-header, .table-row {
    grid-template-columns: 1fr;
  }
  
  .header-cell, .cell {
    border-right: none;
    border-bottom: 1px solid #e1e8ed;
  }
}
</style>
