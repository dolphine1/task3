<template>
  <div class="schedule">
    <div class="header">
      <h1>Schedule Overview</h1>
      <div class="date-controls">
        <button class="btn btn-secondary" @click="previousWeek">← Previous</button>
        <span class="current-date">{{ currentWeek }}</span>
        <button class="btn btn-secondary" @click="nextWeek">Next →</button>
      </div>
    </div>

    <div class="timeline-container">
      <div class="timeline-header">
        <div class="vehicle-label">Vehicle</div>
        <div class="time-slots">
          <div v-for="hour in timeSlots" :key="hour" class="time-slot">
            {{ hour }}:00
          </div>
        </div>
      </div>

      <div class="timeline-body">
        <div v-for="vehicle in vehicles" :key="vehicle.id" class="timeline-row">
          <div class="vehicle-info">
            <h3>{{ vehicle.name }}</h3>
            <p>{{ vehicle.type }}</p>
          </div>
          <div class="schedule-slots">
            <div v-for="hour in timeSlots" :key="hour" class="slot" 
                 :class="getSlotStatus(vehicle.id, hour)"
                 @click="toggleSlot(vehicle.id, hour)">
              <span v-if="getSlotTask(vehicle.id, hour)" class="task-label">
                {{ getSlotTask(vehicle.id, hour) }}
              </span>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="schedule-stats">
      <div class="stat">
        <h3>Total Scheduled</h3>
        <div class="stat-value">{{ totalScheduled }}</div>
      </div>
      <div class="stat">
        <h3>Available Slots</h3>
        <div class="stat-value">{{ availableSlots }}</div>
      </div>
      <div class="stat">
        <h3>Utilization</h3>
        <div class="stat-value">{{ utilizationRate }}%</div>
      </div>
    </div>
  </div>
</template>

<script setup>
useHead({
  title: 'Schedule Overview - VSS'
})

const currentDate = ref(new Date())
const timeSlots = Array.from({ length: 12 }, (_, i) => 8 + i) // 8 AM to 7 PM

// Mock vehicles
const vehicles = ref([
  { id: 1, name: 'Truck A-001', type: 'Delivery Truck' },
  { id: 2, name: 'Van B-002', type: 'Service Van' },
  { id: 3, name: 'Truck C-003', type: 'Heavy Truck' },
  { id: 4, name: 'Van D-004', type: 'Service Van' }
])

// Mock schedule data
const scheduleData = ref({
  1: { 9: 'Delivery Route A', 10: 'Delivery Route A', 14: 'Pickup Service' },
  2: { 8: 'Maintenance', 11: 'Service Call', 15: 'Service Call' },
  3: { 13: 'Heavy Cargo', 14: 'Heavy Cargo', 16: 'Heavy Cargo' },
  4: { 9: 'Quick Delivery', 12: 'Lunch Break', 17: 'Return to Base' }
})

const currentWeek = computed(() => {
  const options = { 
    month: 'long', 
    day: 'numeric', 
    year: 'numeric' 
  }
  return currentDate.value.toLocaleDateString('en-US', options)
})

const totalScheduled = computed(() => {
  let count = 0
  Object.values(scheduleData.value).forEach(vehicleSchedule => {
    count += Object.keys(vehicleSchedule).length
  })
  return count
})

const availableSlots = computed(() => {
  const totalSlots = vehicles.value.length * timeSlots.length
  return totalSlots - totalScheduled.value
})

const utilizationRate = computed(() => {
  const totalSlots = vehicles.value.length * timeSlots.length
  return Math.round((totalScheduled.value / totalSlots) * 100)
})

const getSlotStatus = (vehicleId, hour) => {
  const vehicleSchedule = scheduleData.value[vehicleId]
  if (vehicleSchedule && vehicleSchedule[hour]) {
    return 'scheduled'
  }
  return 'available'
}

const getSlotTask = (vehicleId, hour) => {
  const vehicleSchedule = scheduleData.value[vehicleId]
  return vehicleSchedule?.[hour] || ''
}

const toggleSlot = (vehicleId, hour) => {
  if (!scheduleData.value[vehicleId]) {
    scheduleData.value[vehicleId] = {}
  }
  
  if (scheduleData.value[vehicleId][hour]) {
    delete scheduleData.value[vehicleId][hour]
  } else {
    scheduleData.value[vehicleId][hour] = 'New Task'
  }
}

const previousWeek = () => {
  currentDate.value = new Date(currentDate.value.getTime() - 7 * 24 * 60 * 60 * 1000)
}

const nextWeek = () => {
  currentDate.value = new Date(currentDate.value.getTime() + 7 * 24 * 60 * 60 * 1000)
}
</script>

<style scoped>
.schedule {
  max-width: 1400px;
  margin: 0 auto;
}

.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 2rem;
}

.header h1 {
  margin: 0;
  color: #1a1a1a;
  font-size: 2rem;
  font-weight: 700;
}

.date-controls {
  display: flex;
  align-items: center;
  gap: 1rem;
}

.current-date {
  font-weight: 600;
  color: #333;
  min-width: 200px;
  text-align: center;
}

.timeline-container {
  background: white;
  border-radius: 8px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  overflow: hidden;
  margin-bottom: 2rem;
}

.timeline-header {
  display: grid;
  grid-template-columns: 200px 1fr;
  background: #f8f9fa;
  border-bottom: 1px solid #e1e5e9;
}

.vehicle-label {
  padding: 1rem;
  font-weight: 600;
  color: #333;
  border-right: 1px solid #e1e5e9;
}

.time-slots {
  display: grid;
  grid-template-columns: repeat(12, 1fr);
}

.time-slot {
  padding: 1rem 0.5rem;
  text-align: center;
  font-size: 0.875rem;
  font-weight: 500;
  color: #666;
  border-right: 1px solid #e1e5e9;
}

.timeline-body {
  display: flex;
  flex-direction: column;
}

.timeline-row {
  display: grid;
  grid-template-columns: 200px 1fr;
  border-bottom: 1px solid #e1e5e9;
}

.timeline-row:last-child {
  border-bottom: none;
}

.vehicle-info {
  padding: 1rem;
  border-right: 1px solid #e1e5e9;
  background: #fafafa;
}

.vehicle-info h3 {
  margin: 0 0 0.25rem;
  font-size: 0.875rem;
  font-weight: 600;
  color: #333;
}

.vehicle-info p {
  margin: 0;
  font-size: 0.75rem;
  color: #666;
}

.schedule-slots {
  display: grid;
  grid-template-columns: repeat(12, 1fr);
}

.slot {
  height: 60px;
  border-right: 1px solid #e1e5e9;
  cursor: pointer;
  transition: all 0.2s;
  display: flex;
  align-items: center;
  justify-content: center;
  position: relative;
}

.slot.available {
  background: #f8f9fa;
}

.slot.available:hover {
  background: #e9ecef;
}

.slot.scheduled {
  background: #e3f2fd;
  border-left: 3px solid #2196f3;
}

.slot.scheduled:hover {
  background: #bbdefb;
}

.task-label {
  font-size: 0.75rem;
  font-weight: 500;
  color: #1976d2;
  text-align: center;
  padding: 0 0.25rem;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.schedule-stats {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 1.5rem;
}

.stat {
  background: white;
  padding: 1.5rem;
  border-radius: 8px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
  text-align: center;
}

.stat h3 {
  margin: 0 0 0.5rem;
  color: #666;
  font-size: 0.875rem;
  font-weight: 600;
  text-transform: uppercase;
}

.stat-value {
  font-size: 2rem;
  font-weight: 700;
  color: #1a1a1a;
}

.btn {
  padding: 0.5rem 1rem;
  border: none;
  border-radius: 4px;
  font-weight: 500;
  cursor: pointer;
  transition: all 0.2s;
}

.btn-secondary {
  background: #f8f9fa;
  color: #666;
  border: 1px solid #e1e5e9;
}

.btn-secondary:hover {
  background: #e9ecef;
}

@media (max-width: 768px) {
  .header {
    flex-direction: column;
    gap: 1rem;
    align-items: stretch;
  }
  
  .timeline-header,
  .timeline-row {
    grid-template-columns: 150px 1fr;
  }
  
  .vehicle-label,
  .vehicle-info {
    padding: 0.75rem;
  }
  
  .time-slots {
    grid-template-columns: repeat(6, 1fr);
  }
  
  .schedule-slots {
    grid-template-columns: repeat(6, 1fr);
  }
  
  .time-slot {
    padding: 0.5rem 0.25rem;
    font-size: 0.75rem;
  }
  
  .slot {
    height: 50px;
  }
}
</style>
