<template>
  <div class="min-h-screen bg-gray-50">
    <!-- Header Section -->
    <div class="bg-white shadow-sm">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <div class="text-center">
          <h1 class="text-4xl font-bold text-gray-900 sm:text-5xl md:text-6xl">
            Vehicle Scheduling System
          </h1>
          <p class="mt-3 max-w-md mx-auto text-base text-gray-500 sm:text-lg md:mt-5 md:text-xl md:max-w-3xl">
            An efficient vehicle scheduling system that manages time slots and prevents double-booking using BST data structures
          </p>
        </div>
      </div>
    </div>

    <!-- Main Content -->
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      <!-- Quick Actions -->
      <div class="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
        <UCard class="hover:shadow-lg transition-shadow">
          <template #header>
            <div class="flex items-center space-x-3">
              <UIcon name="i-heroicons-truck" class="w-8 h-8 text-primary-500" />
              <h3 class="text-lg font-semibold text-gray-900">Vehicle Management</h3>
            </div>
          </template>
          
          <p class="text-gray-600 mb-4">
            Manage your fleet, view vehicle status, and track maintenance schedules.
          </p>
          
          <template #footer>
            <UButton 
              to="/vehicles" 
              color="primary" 
              variant="solid" 
              size="sm"
              block
            >
              Manage Vehicles
            </UButton>
          </template>
        </UCard>

        <UCard class="hover:shadow-lg transition-shadow">
          <template #header>
            <div class="flex items-center space-x-3">
              <UIcon name="i-heroicons-calendar-days" class="w-8 h-8 text-green-500" />
              <h3 class="text-lg font-semibold text-gray-900">Schedule Overview</h3>
            </div>
          </template>
          
          <p class="text-gray-600 mb-4">
            View and manage vehicle schedules, track time slots, and optimize routes.
          </p>
          
          <template #footer>
            <UButton 
              to="/schedule" 
              color="green" 
              variant="solid" 
              size="sm"
              block
            >
              View Schedule
            </UButton>
          </template>
        </UCard>

        <UCard class="hover:shadow-lg transition-shadow">
          <template #header>
            <div class="flex items-center space-x-3">
              <UIcon name="i-heroicons-chart-bar" class="w-8 h-8 text-blue-500" />
              <h3 class="text-lg font-semibold text-gray-900">Analytics</h3>
            </div>
          </template>
          
          <p class="text-gray-600 mb-4">
            Monitor performance metrics, utilization rates, and optimization suggestions.
          </p>
          
          <template #footer>
            <UButton 
              to="/analytics" 
              color="blue" 
              variant="solid" 
              size="sm"
              block
              disabled
            >
              Coming Soon
            </UButton>
          </template>
        </UCard>
      </div>

      <!-- Stats Overview -->
      <div class="mt-12">
        <h2 class="text-2xl font-bold text-gray-900 mb-6">System Overview</h2>
        <div class="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-4">
          <div class="bg-white overflow-hidden shadow rounded-lg">
            <div class="p-5">
              <div class="flex items-center">
                <div class="flex-shrink-0">
                  <UIcon name="i-heroicons-truck" class="h-6 w-6 text-gray-400" />
                </div>
                <div class="ml-5 w-0 flex-1">
                  <dl>
                    <dt class="text-sm font-medium text-gray-500 truncate">Total Vehicles</dt>
                    <dd class="text-lg font-medium text-gray-900">{{ stats.totalVehicles }}</dd>
                  </dl>
                </div>
              </div>
            </div>
          </div>

          <div class="bg-white overflow-hidden shadow rounded-lg">
            <div class="p-5">
              <div class="flex items-center">
                <div class="flex-shrink-0">
                  <UIcon name="i-heroicons-calendar" class="h-6 w-6 text-gray-400" />
                </div>
                <div class="ml-5 w-0 flex-1">
                  <dl>
                    <dt class="text-sm font-medium text-gray-500 truncate">Active Schedules</dt>
                    <dd class="text-lg font-medium text-gray-900">{{ stats.activeSchedules }}</dd>
                  </dl>
                </div>
              </div>
            </div>
          </div>

          <div class="bg-white overflow-hidden shadow rounded-lg">
            <div class="p-5">
              <div class="flex items-center">
                <div class="flex-shrink-0">
                  <UIcon name="i-heroicons-clock" class="h-6 w-6 text-gray-400" />
                </div>
                <div class="ml-5 w-0 flex-1">
                  <dl>
                    <dt class="text-sm font-medium text-gray-500 truncate">Today's Trips</dt>
                    <dd class="text-lg font-medium text-gray-900">{{ stats.todaysTrips }}</dd>
                  </dl>
                </div>
              </div>
            </div>
          </div>

          <div class="bg-white overflow-hidden shadow rounded-lg">
            <div class="p-5">
              <div class="flex items-center">
                <div class="flex-shrink-0">
                  <UIcon name="i-heroicons-chart-pie" class="h-6 w-6 text-gray-400" />
                </div>
                <div class="ml-5 w-0 flex-1">
                  <dl>
                    <dt class="text-sm font-medium text-gray-500 truncate">Fleet Utilization</dt>
                    <dd class="text-lg font-medium text-gray-900">{{ stats.utilization }}%</dd>
                  </dl>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Recent Activity -->
      <div class="mt-12">
        <div class="flex items-center justify-between mb-6">
          <h2 class="text-2xl font-bold text-gray-900">Recent Activity</h2>
          <UButton 
            to="/schedule" 
            variant="outline" 
            size="sm"
          >
            View All
          </UButton>
        </div>
        
        <UCard v-if="recentActivity.length === 0">
          <div class="text-center py-8">
            <UIcon name="i-heroicons-inbox" class="mx-auto h-12 w-12 text-gray-400" />
            <h3 class="mt-2 text-sm font-medium text-gray-900">No recent activity</h3>
            <p class="mt-1 text-sm text-gray-500">Get started by scheduling your first vehicle.</p>
            <div class="mt-6">
              <UButton to="/schedule" color="primary" size="sm">
                Create Schedule
              </UButton>
            </div>
          </div>
        </UCard>

        <div v-else class="space-y-3">
          <UCard 
            v-for="activity in recentActivity" 
            :key="activity.id"
            class="hover:bg-gray-50 transition-colors"
          >
            <div class="flex items-center justify-between">
              <div class="flex items-center space-x-3">
                <UIcon 
                  :name="getActivityIcon(activity.type)" 
                  :class="getActivityIconClass(activity.type)"
                  class="h-5 w-5"
                />
                <div>
                  <p class="text-sm font-medium text-gray-900">{{ activity.description }}</p>
                  <p class="text-xs text-gray-500">{{ formatTime(activity.timestamp) }}</p>
                </div>
              </div>
              <UBadge 
                :color="getActivityBadgeColor(activity.type)" 
                variant="subtle"
                size="xs"
              >
                {{ activity.type }}
              </UBadge>
            </div>
          </UCard>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'

// Define activity type
interface Activity {
  id: string
  type: 'schedule_created' | 'schedule_updated' | 'schedule_deleted' | 'vehicle_added' | 'maintenance'
  description: string
  timestamp: Date
}

// Reactive data
const stats = ref({
  totalVehicles: 0,
  activeSchedules: 0,
  todaysTrips: 0,
  utilization: 0
})

const recentActivity = ref<Activity[]>([])

// Helper functions
const getActivityIcon = (type: Activity['type']) => {
  const icons = {
    'schedule_created': 'i-heroicons-plus-circle',
    'schedule_updated': 'i-heroicons-pencil-square',
    'schedule_deleted': 'i-heroicons-trash',
    'vehicle_added': 'i-heroicons-truck',
    'maintenance': 'i-heroicons-wrench-screwdriver'
  }
  return icons[type] || 'i-heroicons-information-circle'
}

const getActivityIconClass = (type: Activity['type']) => {
  const classes = {
    'schedule_created': 'text-green-500',
    'schedule_updated': 'text-blue-500',
    'schedule_deleted': 'text-red-500',
    'vehicle_added': 'text-purple-500',
    'maintenance': 'text-orange-500'
  }
  return classes[type] || 'text-gray-500'
}

const getActivityBadgeColor = (type: Activity['type']) => {
  const colors = {
    'schedule_created': 'green',
    'schedule_updated': 'blue',
    'schedule_deleted': 'red',
    'vehicle_added': 'purple',
    'maintenance': 'orange'
  }
  return colors[type] || 'gray'
}

const formatTime = (timestamp: Date) => {
  return new Intl.RelativeTimeFormat('en', { numeric: 'auto' })
    .format(Math.ceil((timestamp.getTime() - Date.now()) / (1000 * 60 * 60 * 24)), 'day')
}

// Load dashboard data
const loadDashboardData = async () => {
  try {
    // Mock data for now - replace with actual API calls
    stats.value = {
      totalVehicles: 24,
      activeSchedules: 156,
      todaysTrips: 42,
      utilization: 78
    }
    
    recentActivity.value = []
  } catch (error) {
    console.error('Failed to load dashboard data:', error)
  }
}

onMounted(() => {
  loadDashboardData()
})
</script>