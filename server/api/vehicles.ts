import type { Vehicle } from '../../types'

// Mock data 
const mockVehicles: Vehicle[] = [
  {
    id: '1',
    vehicleId: 'VH001',
    make: 'Ford',
    model: 'Transit',
    year: 2022,
    licensePlate: 'ABC-123',
    capacity: 15,
    fuelType: 'Diesel',
    status: 'active',
    lastMaintenance: new Date('2024-01-15'),
    nextMaintenance: new Date('2024-04-15'),
    odometerReading: 25000
  },
  {
    id: '2',
    vehicleId: 'VH002',
    make: 'Mercedes',
    model: 'Sprinter',
    year: 2023,
    licensePlate: 'DEF-456',
    capacity: 20,
    fuelType: 'Diesel',
    status: 'active',
    lastMaintenance: new Date('2024-02-01'),
    nextMaintenance: new Date('2024-05-01'),
    odometerReading: 18000
  }
]

export default defineEventHandler(async (event) => {
  const method = getMethod(event)

  switch (method) {
    case 'GET':
      return {
        success: true,
        data: mockVehicles,
        total: mockVehicles.length
      }

    case 'POST':
      const body = await readBody(event)
      const newVehicle: Vehicle = {
        id: Date.now().toString(),
        ...body,
        status: body.status || 'active'
      }
      mockVehicles.push(newVehicle)
      
      return {
        success: true,
        data: newVehicle,
        message: 'Vehicle created successfully'
      }

    default:
      throw createError({
        statusCode: 405,
        statusMessage: 'Method Not Allowed'
      })
  }
})
