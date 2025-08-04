<template>
  <div class="min-h-screen bg-gray-50">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <!-- Header -->
      <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between mb-8">
        <div>
          <h1 class="text-3xl font-bold text-gray-900">Vehicle Management</h1>
          <p class="mt-2 text-sm text-gray-600">Manage your fleet, track maintenance, and monitor vehicle status</p>
        </div>
        <div class="mt-4 sm:mt-0">
          <UButton 
            color="primary" 
            size="lg"
            icon="i-heroicons-plus"
            @click="isAddModalOpen = true"
          >
            Add Vehicle
          </UButton>
        </div>
      </div>

      <!-- Stats -->
      <div class="grid grid-cols-1 gap-5 sm:grid-cols-3 mb-8">
        <div class="bg-white overflow-hidden shadow rounded-lg">
          <div class="p-5">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <UIcon name="i-heroicons-truck" class="h-6 w-6 text-gray-400" />
              </div>
              <div class="ml-5 w-0 flex-1">
                <dl>
                  <dt class="text-sm font-medium text-gray-500 truncate">Total Vehicles</dt>
                  <dd class="text-lg font-medium text-gray-900">{{ vehicles.length }}</dd>
                </dl>
              </div>
            </div>
          </div>
        </div>

        <div class="bg-white overflow-hidden shadow rounded-lg">
          <div class="p-5">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <UIcon name="i-heroicons-check-circle" class="h-6 w-6 text-green-400" />
              </div>
              <div class="ml-5 w-0 flex-1">
                <dl>
                  <dt class="text-sm font-medium text-gray-500 truncate">Active</dt>
                  <dd class="text-lg font-medium text-green-600">{{ activeVehicles }}</dd>
                </dl>
              </div>
            </div>
          </div>
        </div>

        <div class="bg-white overflow-hidden shadow rounded-lg">
          <div class="p-5">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <UIcon name="i-heroicons-wrench-screwdriver" class="h-6 w-6 text-orange-400" />
              </div>
              <div class="ml-5 w-0 flex-1">
                <dl>
                  <dt class="text-sm font-medium text-gray-500 truncate">Maintenance</dt>
                  <dd class="text-lg font-medium text-orange-600">{{ maintenanceVehicles }}</dd>
                </dl>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Search and Filters -->
      <UCard class="mb-6">
        <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div class="flex-1">
            <UInput
              v-model="searchTerm"
              placeholder="Search vehicles..."
              icon="i-heroicons-magnifying-glass"
              size="lg"
            />
          </div>
          <div class="flex gap-3">
            <USelect
              v-model="statusFilter"
              :options="statusOptions"
              placeholder="Filter by status"
              size="lg"
            />
            <UButton 
              variant="outline" 
              size="lg"
              icon="i-heroicons-funnel"
              :disabled="!hasActiveFilters"
              @click="clearFilters"
            >
              Clear Filters
            </UButton>
          </div>
        </div>
      </UCard>

      <!-- Vehicle Grid -->
      <div v-if="filteredVehicles.length === 0" class="text-center py-12">
        <UIcon name="i-heroicons-truck" class="mx-auto h-12 w-12 text-gray-400" />
        <h3 class="mt-2 text-sm font-medium text-gray-900">No vehicles found</h3>
        <p class="mt-1 text-sm text-gray-500">
          {{ searchTerm ? 'Try adjusting your search terms' : 'Get started by adding your first vehicle' }}
        </p>
        <div class="mt-6" v-if="!searchTerm">
          <UButton color="primary" @click="isAddModalOpen = true">
            Add Vehicle
          </UButton>
        </div>
      </div>

      <div v-else class="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
        <UCard 
          v-for="vehicle in filteredVehicles" 
          :key="vehicle.id"
          class="hover:shadow-lg transition-shadow"
        >
          <template #header>
            <div class="flex items-start justify-between">
              <div>
                <h3 class="text-lg font-semibold text-gray-900">{{ vehicle.vehicleId }}</h3>
                <p class="text-sm text-gray-600">{{ vehicle.make }} {{ vehicle.model }} ({{ vehicle.year }})</p>
              </div>
              <UBadge 
                :color="getStatusColor(vehicle.status)" 
                variant="subtle"
                size="xs"
              >
                {{ vehicle.status }}
              </UBadge>
            </div>
          </template>

          <div class="space-y-3">
            <div class="flex items-center text-sm text-gray-600">
              <UIcon name="i-heroicons-identification" class="h-4 w-4 mr-2" />
              {{ vehicle.licensePlate }}
            </div>
            <div class="flex items-center text-sm text-gray-600">
              <UIcon name="i-heroicons-users" class="h-4 w-4 mr-2" />
              {{ vehicle.capacity }} capacity
            </div>
            <div class="flex items-center text-sm text-gray-600">
              <UIcon name="i-heroicons-beaker" class="h-4 w-4 mr-2" />
              {{ vehicle.fuelType }}
            </div>
            <div v-if="vehicle.odometerReading" class="flex items-center text-sm text-gray-600">
              <UIcon name="i-heroicons-calculator" class="h-4 w-4 mr-2" />
              {{ vehicle.odometerReading?.toLocaleString() }} km
            </div>
          </div>

          <template #footer>
            <div class="flex gap-2">
              <UButton 
                size="sm" 
                color="primary" 
                variant="outline"
                @click="scheduleVehicle(vehicle)"
              >
                Schedule
              </UButton>
              <UButton 
                size="sm" 
                color="gray" 
                variant="outline"
                @click="editVehicle(vehicle)"
              >
                Edit
              </UButton>
              <UDropdown :items="getVehicleActions(vehicle)">
                <UButton 
                  size="sm" 
                  color="gray" 
                  variant="ghost" 
                  icon="i-heroicons-ellipsis-vertical"
                />
              </UDropdown>
            </div>
          </template>
        </UCard>
      </div>
    </div>

    <!-- Add Vehicle Modal -->
    <UModal v-model="isAddModalOpen">
      <UCard :ui="{ ring: '', divide: 'divide-y divide-gray-100 dark:divide-gray-800' }">
        <template #header>
          <div class="flex items-center justify-between">
            <h3 class="text-base font-semibold leading-6 text-gray-900">
              Add New Vehicle
            </h3>
            <UButton color="gray" variant="ghost" icon="i-heroicons-x-mark-20-solid" @click="isAddModalOpen = false" />
          </div>
        </template>

        <div class="space-y-4">
          <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <UFormGroup label="Vehicle ID" required>
              <UInput v-model="newVehicle.vehicleId" placeholder="VH001" />
            </UFormGroup>
            <UFormGroup label="License Plate" required>
              <UInput v-model="newVehicle.licensePlate" placeholder="ABC-123" />
            </UFormGroup>
          </div>
          
          <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <UFormGroup label="Make" required>
              <UInput v-model="newVehicle.make" placeholder="Ford" />
            </UFormGroup>
            <UFormGroup label="Model" required>
              <UInput v-model="newVehicle.model" placeholder="Transit" />
            </UFormGroup>
            <UFormGroup label="Year" required>
              <UInput v-model="newVehicle.year" type="number" placeholder="2023" />
            </UFormGroup>
          </div>

          <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <UFormGroup label="Capacity">
              <UInput v-model="newVehicle.capacity" type="number" placeholder="15" />
            </UFormGroup>
            <UFormGroup label="Fuel Type">
              <USelect 
                v-model="newVehicle.fuelType" 
                :options="fuelTypes"
                placeholder="Select fuel type"
              />
            </UFormGroup>
          </div>
        </div>

        <template #footer>
          <div class="flex justify-end gap-3">
            <UButton color="gray" variant="outline" @click="isAddModalOpen = false">
              Cancel
            </UButton>
            <UButton color="primary" @click="addVehicle" :loading="adding">
              Add Vehicle
            </UButton>
          </div>
        </template>
      </UCard>
    </UModal>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import type { Vehicle } from '../types'

// Reactive state
const vehicles = ref<Vehicle[]>([])
const searchTerm = ref('')
const statusFilter = ref('')
const isAddModalOpen = ref(false)
const adding = ref(false)

// New vehicle form
const newVehicle = ref({
  vehicleId: '',
  licensePlate: '',
  make: '',
  model: '',
  year: new Date().getFullYear(),
  capacity: 15,
  fuelType: ''
})

// Options
const statusOptions = [
  { label: 'All Statuses', value: '' },
  { label: 'Active', value: 'active' },
  { label: 'Maintenance', value: 'maintenance' },
  { label: 'Inactive', value: 'inactive' }
]

const fuelTypes = [
  { label: 'Diesel', value: 'Diesel' },
  { label: 'Gasoline', value: 'Gasoline' },
  { label: 'Electric', value: 'Electric' },
  { label: 'Hybrid', value: 'Hybrid' }
]

// Computed
const filteredVehicles = computed(() => {
  let filtered = vehicles.value

  if (searchTerm.value) {
    const search = searchTerm.value.toLowerCase()
    filtered = filtered.filter(vehicle => 
      vehicle.vehicleId.toLowerCase().includes(search) ||
      vehicle.make.toLowerCase().includes(search) ||
      vehicle.model.toLowerCase().includes(search) ||
      vehicle.licensePlate.toLowerCase().includes(search)
    )
  }

  if (statusFilter.value) {
    filtered = filtered.filter(vehicle => vehicle.status === statusFilter.value)
  }

  return filtered
})

const activeVehicles = computed(() => 
  vehicles.value.filter(v => v.status === 'active').length
)

const maintenanceVehicles = computed(() => 
  vehicles.value.filter(v => v.status === 'maintenance').length
)

const hasActiveFilters = computed(() => 
  searchTerm.value || statusFilter.value
)

// Methods
const getStatusColor = (status: Vehicle['status']) => {
  const colors = {
    active: 'green',
    maintenance: 'orange',
    inactive: 'red'
  }
  return colors[status] || 'gray'
}

const getVehicleActions = (vehicle: Vehicle) => [
  [{
    label: 'View Details',
    icon: 'i-heroicons-eye',
    click: () => viewVehicle(vehicle)
  }],
  [{
    label: 'Maintenance',
    icon: 'i-heroicons-wrench-screwdriver',
    click: () => scheduleMainenance(vehicle)
  }],
  [{
    label: 'Delete',
    icon: 'i-heroicons-trash',
    click: () => deleteVehicle(vehicle)
  }]
]

const scheduleVehicle = (vehicle: Vehicle) => {
  console.log('Schedule vehicle:', vehicle.id)
  // Will be implemented when navigation is available
}

const editVehicle = (vehicle: Vehicle) => {
  // Implement edit functionality
  console.log('Edit vehicle:', vehicle)
}

const viewVehicle = (vehicle: Vehicle) => {
  console.log('View vehicle:', vehicle.id)
  // Will be implemented when navigation is available
}

const scheduleMainenance = (vehicle: Vehicle) => {
  // Implement maintenance scheduling
  console.log('Schedule maintenance:', vehicle)
}

const deleteVehicle = (vehicle: Vehicle) => {
  // Implement delete functionality
  console.log('Delete vehicle:', vehicle)
}

const addVehicle = async () => {
  adding.value = true
  try {
    const response = await $fetch('/api/vehicles', {
      method: 'POST',
      body: newVehicle.value
    }) as { success: boolean; data: Vehicle }
    
    if (response.success) {
      vehicles.value.push(response.data)
      isAddModalOpen.value = false
      // Reset form
      newVehicle.value = {
        vehicleId: '',
        licensePlate: '',
        make: '',
        model: '',
        year: new Date().getFullYear(),
        capacity: 15,
        fuelType: ''
      }
    }
  } catch (error) {
    console.error('Failed to add vehicle:', error)
  } finally {
    adding.value = false
  }
}

const clearFilters = () => {
  searchTerm.value = ''
  statusFilter.value = ''
}

const fetchVehicles = async () => {
  try {
    const response = await $fetch('/api/vehicles') as { success: boolean; data: Vehicle[] }
    if (response.success) {
      vehicles.value = response.data
    }
  } catch (error) {
    console.error('Failed to fetch vehicles:', error)
  }
}

onMounted(() => {
  fetchVehicles()
})
</script>
