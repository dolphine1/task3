<template>
  <div class="schedule-timeline">
    <div class="timeline-header">
      <h2>Schedule Timeline - {{ formatDate(selectedDate) }}</h2>
      <div class="timeline-controls">
        <button @click="previousPeriod" class="nav-btn">‹</button>
        <button @click="today" class="nav-btn">Today</button>
        <button @click="nextPeriod" class="nav-btn">›</button>
      </div>
    </div>

    <div class="timeline-container" ref="timelineContainer">
      <!-- Time scale -->
      <div class="time-scale">
        <div class="vehicle-column"></div>
        <div class="time-grid">
          <div 
            v-for="hour in hours" 
            :key="hour" 
            class="time-slot"
            :style="{ width: `${slotWidth}px` }"
          >
            {{ formatHour(hour) }}
          </div>
        </div>
      </div>

      <!-- Vehicle rows -->
      <div class="vehicle-rows">
        <div 
          v-for="vehicleData in timelineData" 
          :key="vehicleData.vehicleId"
          class="vehicle-row"
        >
          <!-- Vehicle label -->
          <div class="vehicle-label">
            <div class="vehicle-id">{{ vehicleData.vehicleId }}</div>
            <div class="vehicle-stats">
              {{ vehicleData.schedules.length }} schedules
            </div>
          </div>

          <!-- Timeline slots -->
          <div 
            class="timeline-slots"
            @click="handleTimelineClick($event, vehicleData.vehicleId)"
            @drop="handleDrop($event, vehicleData.vehicleId)"
            @dragover="handleDragOver"
          >
            <!-- Background grid -->
            <div class="time-grid-bg">
              <div 
                v-for="hour in hours" 
                :key="hour"
                class="time-slot-bg"
                :style="{ width: `${slotWidth}px` }"
              ></div>
            </div>

            <!-- Schedule blocks -->
            <div
              v-for="schedule in vehicleData.schedules"
              :key="schedule.id"
              class="schedule-block"
              :class="[
                `status-${schedule.status}`,
                { 'dragging': draggingSchedule?.id === schedule.id }
              ]"
              :style="getScheduleStyle(schedule)"
              :draggable="true"
              @dragstart="handleDragStart($event, schedule)"
              @dragend="handleDragEnd"
              @click.stop="handleScheduleClick(schedule)"
              :title="getScheduleTooltip(schedule)"
            >
              <div class="schedule-content">
                <div class="schedule-time">
                  {{ formatTime(schedule.startTime) }} - {{ formatTime(schedule.endTime) }}
                </div>
                <div class="schedule-route">{{ schedule.route }}</div>
                <div class="schedule-driver">{{ schedule.driverId || 'Unassigned' }}</div>
              </div>
              
              <!-- Resize handles -->
              <div 
                class="resize-handle resize-left"
                @mousedown.stop="startResize($event, schedule, 'left')"
              ></div>
              <div 
                class="resize-handle resize-right"
                @mousedown.stop="startResize($event, schedule, 'right')"
              ></div>
            </div>

            <!-- Drop zone indicator -->
            <div 
              v-if="dropZone.show && dropZone.vehicleId === vehicleData.vehicleId"
              class="drop-zone"
              :style="getDropZoneStyle()"
            ></div>
          </div>
        </div>
      </div>
    </div>

    <!-- Legend -->
    <div class="timeline-legend">
      <div class="legend-item">
        <span class="legend-color status-scheduled"></span>
        Scheduled
      </div>
      <div class="legend-item">
        <span class="legend-color status-active"></span>
        Active
      </div>
      <div class="legend-item">
        <span class="legend-color status-completed"></span>
        Completed
      </div>
      <div class="legend-item">
        <span class="legend-color status-cancelled"></span>
        Cancelled
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, nextTick, onMounted, onUnmounted } from 'vue'
import type { TimeSlot } from '../../types'

// Props
interface Props {
  timelineData: Array<{
    vehicleId: string
    schedules: TimeSlot[]
  }>
  selectedDate: Date
  viewMode: 'day' | 'week' | 'month'
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  'slot-click': [schedule: TimeSlot]
  'slot-drag': [schedule: TimeSlot, newStartTime: Date, newEndTime: Date]
  'create-slot': [vehicleId: string, startTime: Date, endTime: Date]
}>()

// Refs
const timelineContainer = ref<HTMLElement>()

// State
const slotWidth = ref(60) // Width per hour in pixels
const draggingSchedule = ref<TimeSlot | null>(null)
const resizing = ref<{
  schedule: TimeSlot
  side: 'left' | 'right'
  startX: number
  originalStart: Date
  originalEnd: Date
} | null>(null)

const dropZone = ref({
  show: false,
  vehicleId: '',
  startTime: new Date(),
  endTime: new Date()
})

// Computed
const hours = computed(() => {
  const hoursArray: number[] = []
  for (let i = 0; i < 24; i++) {
    hoursArray.push(i)
  }
  return hoursArray
})

const startOfDay = computed(() => {
  const date = new Date(props.selectedDate)
  date.setHours(0, 0, 0, 0)
  return date
})

const endOfDay = computed(() => {
  const date = new Date(props.selectedDate)
  date.setHours(23, 59, 59, 999)
  return date
})

// Methods
const formatDate = (date: Date): string => {
  return date.toLocaleDateString('en-US', { 
    weekday: 'long', 
    year: 'numeric', 
    month: 'long', 
    day: 'numeric' 
  })
}

const formatHour = (hour: number): string => {
  return `${hour.toString().padStart(2, '0')}:00`
}

const formatTime = (date: Date): string => {
  return date.toLocaleTimeString('en-US', { 
    hour: '2-digit', 
    minute: '2-digit',
    hour12: false 
  })
}

const getScheduleStyle = (schedule: TimeSlot) => {
  const startHour = schedule.startTime.getHours() + schedule.startTime.getMinutes() / 60
  const endHour = schedule.endTime.getHours() + schedule.endTime.getMinutes() / 60
  const duration = endHour - startHour
  
  return {
    left: `${startHour * slotWidth.value}px`,
    width: `${duration * slotWidth.value}px`,
    zIndex: draggingSchedule.value?.id === schedule.id ? 1000 : 10
  }
}

const getScheduleTooltip = (schedule: TimeSlot): string => {
  return `${schedule.route}\n${formatTime(schedule.startTime)} - ${formatTime(schedule.endTime)}\nDriver: ${schedule.driverId || 'Unassigned'}\nStatus: ${schedule.status}`
}

const handleScheduleClick = (schedule: TimeSlot) => {
  emit('slot-click', schedule)
}

const handleTimelineClick = (event: MouseEvent, vehicleId: string) => {
  const rect = (event.currentTarget as HTMLElement).getBoundingClientRect()
  const x = event.clientX - rect.left
  const hourFloat = x / slotWidth.value
  const hour = Math.floor(hourFloat)
  const minute = Math.round((hourFloat - hour) * 60)
  
  const startTime = new Date(startOfDay.value)
  startTime.setHours(hour, minute, 0, 0)
  
  const endTime = new Date(startTime)
  endTime.setHours(hour + 2, minute, 0, 0) // Default 2-hour duration
  
  emit('create-slot', vehicleId, startTime, endTime)
}

const handleDragStart = (event: DragEvent, schedule: TimeSlot) => {
  draggingSchedule.value = schedule
  event.dataTransfer!.effectAllowed = 'move'
  event.dataTransfer!.setData('text/plain', schedule.id)
}

const handleDragEnd = () => {
  draggingSchedule.value = null
  dropZone.value.show = false
}

const handleDragOver = (event: DragEvent) => {
  event.preventDefault()
  event.dataTransfer!.dropEffect = 'move'
  
  if (draggingSchedule.value) {
    const rect = (event.currentTarget as HTMLElement).getBoundingClientRect()
    const x = event.clientX - rect.left
    const hourFloat = x / slotWidth.value
    const hour = Math.floor(hourFloat)
    const minute = Math.round((hourFloat - hour) * 60)
    
    const newStartTime = new Date(startOfDay.value)
    newStartTime.setHours(hour, minute, 0, 0)
    
    const duration = draggingSchedule.value.endTime.getTime() - draggingSchedule.value.startTime.getTime()
    const newEndTime = new Date(newStartTime.getTime() + duration)
    
    dropZone.value = {
      show: true,
      vehicleId: '', // Will be set in handleDrop
      startTime: newStartTime,
      endTime: newEndTime
    }
  }
}

const handleDrop = (event: DragEvent, vehicleId: string) => {
  event.preventDefault()
  
  if (draggingSchedule.value) {
    const rect = (event.currentTarget as HTMLElement).getBoundingClientRect()
    const x = event.clientX - rect.left
    const hourFloat = x / slotWidth.value
    const hour = Math.floor(hourFloat)
    const minute = Math.round((hourFloat - hour) * 60)
    
    const newStartTime = new Date(startOfDay.value)
    newStartTime.setHours(hour, minute, 0, 0)
    
    const duration = draggingSchedule.value.endTime.getTime() - draggingSchedule.value.startTime.getTime()
    const newEndTime = new Date(newStartTime.getTime() + duration)
    
    emit('slot-drag', draggingSchedule.value, newStartTime, newEndTime)
  }
  
  dropZone.value.show = false
}

const getDropZoneStyle = () => {
  const startHour = dropZone.value.startTime.getHours() + dropZone.value.startTime.getMinutes() / 60
  const endHour = dropZone.value.endTime.getHours() + dropZone.value.endTime.getMinutes() / 60
  const duration = endHour - startHour
  
  return {
    left: `${startHour * slotWidth.value}px`,
    width: `${duration * slotWidth.value}px`
  }
}

const startResize = (event: MouseEvent, schedule: TimeSlot, side: 'left' | 'right') => {
  event.preventDefault()
  
  resizing.value = {
    schedule,
    side,
    startX: event.clientX,
    originalStart: new Date(schedule.startTime),
    originalEnd: new Date(schedule.endTime)
  }
  
  document.addEventListener('mousemove', handleResize)
  document.addEventListener('mouseup', stopResize)
}

const handleResize = (event: MouseEvent) => {
  if (!resizing.value) return
  
  const deltaX = event.clientX - resizing.value.startX
  const deltaHours = deltaX / slotWidth.value
  const deltaMs = deltaHours * 60 * 60 * 1000
  
  let newStartTime = new Date(resizing.value.originalStart)
  let newEndTime = new Date(resizing.value.originalEnd)
  
  if (resizing.value.side === 'left') {
    newStartTime = new Date(resizing.value.originalStart.getTime() + deltaMs)
    // Ensure minimum 30-minute duration
    if (newStartTime.getTime() >= newEndTime.getTime() - 30 * 60 * 1000) {
      newStartTime = new Date(newEndTime.getTime() - 30 * 60 * 1000)
    }
  } else {
    newEndTime = new Date(resizing.value.originalEnd.getTime() + deltaMs)
    // Ensure minimum 30-minute duration
    if (newEndTime.getTime() <= newStartTime.getTime() + 30 * 60 * 1000) {
      newEndTime = new Date(newStartTime.getTime() + 30 * 60 * 1000)
    }
  }
  
  emit('slot-drag', resizing.value.schedule, newStartTime, newEndTime)
}

const stopResize = () => {
  resizing.value = null
  document.removeEventListener('mousemove', handleResize)
  document.removeEventListener('mouseup', stopResize)
}

const previousPeriod = () => {
  const newDate = new Date(props.selectedDate)
  newDate.setDate(newDate.getDate() - 1)
  emit('slot-click', { selectedDate: newDate } as any) // Temporary hack for date change
}

const nextPeriod = () => {
  const newDate = new Date(props.selectedDate)
  newDate.setDate(newDate.getDate() + 1)
  emit('slot-click', { selectedDate: newDate } as any) // Temporary hack for date change
}

const today = () => {
  emit('slot-click', { selectedDate: new Date() } as any) // Temporary hack for date change
}

// Cleanup on unmount
onUnmounted(() => {
  document.removeEventListener('mousemove', handleResize)
  document.removeEventListener('mouseup', stopResize)
})
</script>

<style scoped>
.schedule-timeline {
  background: linear-gradient(135deg, #ffffff 0%, #f8f9fa 100%);
  border-radius: 12px;
  padding: 24px;
  margin-bottom: 30px;
  box-shadow: 
    0 4px 12px rgba(0, 0, 0, 0.05),
    0 1px 3px rgba(0, 0, 0, 0.1);
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.timeline-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 24px;
  padding-bottom: 16px;
  border-bottom: 2px solid #f1f3f4;
}

.timeline-header h2 {
  margin: 0;
  color: #1a202c;
  font-size: 1.75rem;
  font-weight: 700;
  background: linear-gradient(135deg, #2d3748 0%, #4a5568 100%);
  -webkit-background-clip: text;
  -webkit-text-fill-color: transparent;
  background-clip: text;
}

.timeline-controls {
  display: flex;
  gap: 8px;
  background: rgba(255, 255, 255, 0.8);
  backdrop-filter: blur(8px);
  padding: 6px;
  border-radius: 12px;
  border: 1px solid rgba(0, 0, 0, 0.06);
}

.nav-btn {
  padding: 10px 16px;
  border: none;
  background: linear-gradient(135deg, #ffffff 0%, #f7fafc 100%);
  cursor: pointer;
  border-radius: 8px;
  transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
  font-weight: 600;
  color: #4a5568;
  box-shadow: 
    0 1px 3px rgba(0, 0, 0, 0.1),
    0 1px 2px rgba(0, 0, 0, 0.06);
  border: 1px solid rgba(0, 0, 0, 0.05);
}

.nav-btn:hover {
  background: linear-gradient(135deg, #edf2f7 0%, #e2e8f0 100%);
  transform: translateY(-1px);
  box-shadow: 
    0 4px 6px rgba(0, 0, 0, 0.1),
    0 2px 4px rgba(0, 0, 0, 0.06);
}

.nav-btn:active {
  transform: translateY(0);
  box-shadow: 
    0 1px 3px rgba(0, 0, 0, 0.1),
    0 1px 2px rgba(0, 0, 0, 0.06);
}

.timeline-container {
  border: 1px solid #e2e8f0;
  border-radius: 12px;
  overflow: hidden;
  background: #ffffff;
  box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.06);
}

.time-scale {
  display: flex;
  background: linear-gradient(135deg, #f7fafc 0%, #edf2f7 100%);
  border-bottom: 2px solid #e2e8f0;
  position: sticky;
  top: 0;
  z-index: 100;
}

.vehicle-column {
  width: 150px;
  min-width: 150px;
  border-right: 1px solid #e2e8f0;
  background: linear-gradient(135deg, #ffffff 0%, #f7fafc 100%);
}

.time-grid {
  display: flex;
  flex: 1;
}

.time-slot {
  border-right: 1px solid #f1f3f4;
  padding: 12px 8px;
  text-align: center;
  font-size: 0.75rem;
  font-weight: 700;
  color: #4a5568;
  background: linear-gradient(180deg, transparent 0%, rgba(0, 0, 0, 0.02) 100%);
  letter-spacing: 0.5px;
}

.vehicle-rows {
  min-height: 400px;
}

.vehicle-row {
  display: flex;
  border-bottom: 1px solid #f1f3f4;
  min-height: 90px;
  transition: background-color 0.2s ease;
}

.vehicle-row:hover {
  background: linear-gradient(90deg, rgba(237, 242, 247, 0.3) 0%, rgba(247, 250, 252, 0.3) 100%);
}

.vehicle-label {
  width: 150px;
  min-width: 150px;
  padding: 18px;
  border-right: 1px solid #e2e8f0;
  background: linear-gradient(135deg, #f7fafc 0%, #edf2f7 100%);
  display: flex;
  flex-direction: column;
  justify-content: center;
  transition: all 0.2s ease;
}

.vehicle-row:hover .vehicle-label {
  background: linear-gradient(135deg, #edf2f7 0%, #e2e8f0 100%);
  transform: translateX(2px);
}

.vehicle-id {
  font-weight: 700;
  color: #2d3748;
  margin-bottom: 6px;
  font-size: 0.95rem;
  letter-spacing: 0.5px;
}

.vehicle-stats {
  font-size: 0.75rem;
  color: #718096;
  font-weight: 500;
  background: rgba(255, 255, 255, 0.7);
  padding: 2px 8px;
  border-radius: 12px;
  display: inline-block;
  border: 1px solid rgba(0, 0, 0, 0.05);
}

.timeline-slots {
  flex: 1;
  position: relative;
  cursor: crosshair;
}

.time-grid-bg {
  display: flex;
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
}

.time-slot-bg {
  border-right: 1px solid #f0f0f0;
  height: 100%;
}

.schedule-block {
  position: absolute;
  top: 12px;
  bottom: 12px;
  border-radius: 8px;
  cursor: move;
  transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
  border: 2px solid transparent;
  user-select: none;
  backdrop-filter: blur(8px);
  overflow: hidden;
}

.schedule-block::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 2px;
  background: linear-gradient(90deg, rgba(255, 255, 255, 0.8) 0%, rgba(255, 255, 255, 0.3) 100%);
}

.schedule-block:hover {
  transform: translateY(-2px) scale(1.02);
  box-shadow: 
    0 8px 16px rgba(0, 0, 0, 0.15),
    0 4px 8px rgba(0, 0, 0, 0.1);
  border-color: rgba(255, 255, 255, 0.5);
  z-index: 20;
}

.schedule-block.dragging {
  opacity: 0.85;
  transform: rotate(3deg) scale(1.05);
  z-index: 1000;
  box-shadow: 
    0 12px 24px rgba(0, 0, 0, 0.2),
    0 6px 12px rgba(0, 0, 0, 0.15);
}

.schedule-content {
  padding: 8px;
  height: 100%;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  overflow: hidden;
}

.schedule-time {
  font-weight: 600;
  font-size: 0.8rem;
  color: inherit;
}

.schedule-route {
  font-size: 0.75rem;
  opacity: 0.9;
  margin: 2px 0;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.schedule-driver {
  font-size: 0.7rem;
  opacity: 0.8;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

/* Status colors with enhanced gradients and shadows */
.status-scheduled {
  background: linear-gradient(135deg, #e3f2fd 0%, #bbdefb 50%, #90caf9 100%);
  color: #1976d2;
  border: 1px solid rgba(25, 118, 210, 0.2);
  box-shadow: 0 2px 8px rgba(25, 118, 210, 0.15);
}

.status-active {
  background: linear-gradient(135deg, #e8f5e8 0%, #c8e6c9 50%, #a5d6a7 100%);
  color: #2e7d32;
  border: 1px solid rgba(46, 125, 50, 0.2);
  box-shadow: 0 2px 8px rgba(46, 125, 50, 0.15);
}

.status-completed {
  background: linear-gradient(135deg, #f3e5f5 0%, #e1bee7 50%, #ce93d8 100%);
  color: #7b1fa2;
  border: 1px solid rgba(123, 31, 162, 0.2);
  box-shadow: 0 2px 8px rgba(123, 31, 162, 0.15);
}

.status-cancelled {
  background: linear-gradient(135deg, #ffebee 0%, #ffcdd2 50%, #ef9a9a 100%);
  color: #c62828;
  border: 1px solid rgba(198, 40, 40, 0.2);
  box-shadow: 0 2px 8px rgba(198, 40, 40, 0.15);
}

.resize-handle {
  position: absolute;
  top: 0;
  bottom: 0;
  width: 6px;
  cursor: ew-resize;
  opacity: 0;
  transition: opacity 0.2s;
}

.schedule-block:hover .resize-handle {
  opacity: 1;
}

.resize-left {
  left: -3px;
  background: linear-gradient(to right, rgba(0,0,0,0.3), transparent);
}

.resize-right {
  right: -3px;
  background: linear-gradient(to left, rgba(0,0,0,0.3), transparent);
}

.drop-zone {
  position: absolute;
  top: 12px;
  bottom: 12px;
  background: linear-gradient(135deg, rgba(59, 130, 246, 0.15) 0%, rgba(147, 197, 253, 0.25) 100%);
  border: 2px dashed #3b82f6;
  border-radius: 8px;
  pointer-events: none;
  z-index: 50;
  backdrop-filter: blur(4px);
  animation: pulse 2s infinite;
}

@keyframes pulse {
  0%, 100% {
    opacity: 0.6;
    transform: scale(1);
  }
  50% {
    opacity: 1;
    transform: scale(1.02);
  }
}

.timeline-legend {
  display: flex;
  gap: 24px;
  margin-top: 20px;
  padding-top: 20px;
  border-top: 2px solid #f1f3f4;
  align-items: center;
  justify-content: center;
}

.legend-item {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.875rem;
  color: #4a5568;
  font-weight: 600;
  padding: 8px 12px;
  background: rgba(255, 255, 255, 0.7);
  border-radius: 8px;
  border: 1px solid rgba(0, 0, 0, 0.05);
  transition: all 0.2s ease;
}

.legend-item:hover {
  background: rgba(255, 255, 255, 0.9);
  transform: translateY(-1px);
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
}

.legend-color {
  width: 18px;
  height: 18px;
  border-radius: 4px;
  box-shadow: 0 1px 3px rgba(0, 0, 0, 0.2);
}

/* Responsive */
@media (max-width: 768px) {
  .timeline-header {
    flex-direction: column;
    gap: 15px;
    align-items: flex-start;
  }
  
  .vehicle-column,
  .vehicle-label {
    width: 100px;
    min-width: 100px;
  }
  
  .vehicle-id {
    font-size: 0.8rem;
  }
  
  .vehicle-stats {
    font-size: 0.7rem;
  }
  
  .time-slot {
    padding: 5px;
    font-size: 0.7rem;
  }
  
  .timeline-legend {
    flex-wrap: wrap;
    gap: 10px;
  }
  
  .legend-item {
    font-size: 0.8rem;
  }
}

/* Accessibility */
.schedule-block:focus {
  outline: 2px solid #007bff;
  outline-offset: 2px;
}

.nav-btn:focus,
.timeline-slots:focus {
  outline: 2px solid #007bff;
  outline-offset: 2px;
}

/* Print styles */
@media print {
  .timeline-controls {
    display: none;
  }
  
  .schedule-block {
    break-inside: avoid;
  }
}
</style>
