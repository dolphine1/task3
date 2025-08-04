import type { TimeSlot, BSTStatistics, ScheduleOptimizations } from '../types'

export { TimeSlot } from '../types'

export class ScheduleNode {
  timeSlot: TimeSlot
  left: ScheduleNode | null = null
  right: ScheduleNode | null = null

  constructor(timeSlot: TimeSlot) {
    this.timeSlot = timeSlot
  }
}

export class VehicleScheduleBST {
  private root: ScheduleNode | null = null

  /**
   * Insert a time slot into the BST
   * Returns false if there's a conflict
   */
  insert(timeSlot: TimeSlot): boolean {
    // Check for conflicts before inserting
    const conflicts = this.findConflicts(timeSlot)
    if (conflicts.length > 0) {
      return false
    }

    this.root = this.insertNode(this.root, timeSlot)
    return true
  }

  private insertNode(node: ScheduleNode | null, timeSlot: TimeSlot): ScheduleNode {
    if (node === null) {
      return new ScheduleNode(timeSlot)
    }

    // Compare by start time for BST ordering
    if (timeSlot.startTime < node.timeSlot.startTime) {
      node.left = this.insertNode(node.left, timeSlot)
    } else {
      node.right = this.insertNode(node.right, timeSlot)
    }

    return node
  }

  /**
   * Search for time slots within a date range
   */
  search(startTime: Date, endTime: Date): TimeSlot[] {
    const results: TimeSlot[] = []
    this.searchRange(this.root, startTime, endTime, results)
    return results
  }

  private searchRange(
    node: ScheduleNode | null,
    startTime: Date,
    endTime: Date,
    results: TimeSlot[]
  ): void {
    if (node === null) return

    // Check if current node's time slot overlaps with search range
    if (this.timeOverlaps(
      node.timeSlot.startTime,
      node.timeSlot.endTime,
      startTime,
      endTime
    )) {
      results.push(node.timeSlot)
    }

    // Search left subtree if there might be overlapping slots
    if (node.timeSlot.startTime >= startTime) {
      this.searchRange(node.left, startTime, endTime, results)
    }

    // Search right subtree if there might be overlapping slots
    if (node.timeSlot.startTime <= endTime) {
      this.searchRange(node.right, startTime, endTime, results)
    }
  }

  /**
   * Find conflicting time slots for a new slot
   */
  findConflicts(newSlot: TimeSlot): TimeSlot[] {
    const conflicts: TimeSlot[] = []
    this.findConflictsRecursive(this.root, newSlot, conflicts)
    return conflicts.filter(slot => slot.vehicleId === newSlot.vehicleId)
  }

  private findConflictsRecursive(
    node: ScheduleNode | null,
    newSlot: TimeSlot,
    conflicts: TimeSlot[]
  ): void {
    if (node === null) return

    // Check if current slot conflicts with new slot
    if (
      node.timeSlot.vehicleId === newSlot.vehicleId &&
      node.timeSlot.id !== newSlot.id &&
      this.timeOverlaps(
        node.timeSlot.startTime,
        node.timeSlot.endTime,
        newSlot.startTime,
        newSlot.endTime
      )
    ) {
      conflicts.push(node.timeSlot)
    }

    // Recursively check subtrees
    this.findConflictsRecursive(node.left, newSlot, conflicts)
    this.findConflictsRecursive(node.right, newSlot, conflicts)
  }

  /**
   * Delete a time slot by ID
   */
  deleteTimeSlot(id: string): boolean {
    const initialSize = this.inOrderTraversal().length
    this.root = this.deleteNode(this.root, id)
    return this.inOrderTraversal().length < initialSize
  }

  private deleteNode(node: ScheduleNode | null, id: string): ScheduleNode | null {
    if (node === null) return null

    if (node.timeSlot.id === id) {
      // Node to delete found
      if (node.left === null && node.right === null) {
        return null
      }
      if (node.left === null) {
        return node.right
      }
      if (node.right === null) {
        return node.left
      }

      // Node has two children - find inorder successor
      const successor = this.findMin(node.right)
      node.timeSlot = successor.timeSlot
      node.right = this.deleteNode(node.right, successor.timeSlot.id)
    } else {
      node.left = this.deleteNode(node.left, id)
      node.right = this.deleteNode(node.right, id)
    }

    return node
  }

  private findMin(node: ScheduleNode): ScheduleNode {
    while (node.left !== null) {
      node = node.left
    }
    return node
  }

  /**
   * Get available time slots for a given date and duration
   */
  getAvailableSlots(date: Date, duration: number): TimeSlot[] {
    const startOfDay = new Date(date)
    startOfDay.setHours(0, 0, 0, 0)
    
    const endOfDay = new Date(date)
    endOfDay.setHours(23, 59, 59, 999)

    const existingSlots = this.search(startOfDay, endOfDay)
    const availableSlots: TimeSlot[] = []

    // Sort existing slots by start time
    existingSlots.sort((a, b) => a.startTime.getTime() - b.startTime.getTime())

    // Find gaps between existing slots
    let currentTime = new Date(startOfDay)
    currentTime.setHours(6, 0, 0, 0) // Start at 6 AM

    for (const slot of existingSlots) {
      if (slot.startTime.getTime() - currentTime.getTime() >= duration * 60 * 1000) {
        const endTime = new Date(currentTime.getTime() + duration * 60 * 1000)
        availableSlots.push({
          id: `available-${currentTime.getTime()}`,
          vehicleId: '',
          startTime: new Date(currentTime),
          endTime,
          route: 'Available',
          status: 'scheduled'
        })
      }
      currentTime = new Date(slot.endTime.getTime())
    }

    // Check for availability after last slot
    const endTime = new Date(currentTime.getTime() + duration * 60 * 1000)
    if (endTime.getHours() <= 22) { // End by 10 PM
      availableSlots.push({
        id: `available-${currentTime.getTime()}`,
        vehicleId: '',
        startTime: new Date(currentTime),
        endTime,
        route: 'Available',
        status: 'scheduled'
      })
    }

    return availableSlots
  }

  /**
   * In-order traversal to get all time slots sorted by start time
   */
  inOrderTraversal(): TimeSlot[] {
    const result: TimeSlot[] = []
    this.inOrderHelper(this.root, result)
    return result
  }

  private inOrderHelper(node: ScheduleNode | null, result: TimeSlot[]): void {
    if (node !== null) {
      this.inOrderHelper(node.left, result)
      result.push(node.timeSlot)
      this.inOrderHelper(node.right, result)
    }
  }

  /**
   * Balance the BST for optimal performance
   */
  balanceTree(): void {
    const sortedSlots = this.inOrderTraversal()
    this.root = null
    this.buildBalancedTree(sortedSlots, 0, sortedSlots.length - 1)
  }

  private buildBalancedTree(slots: TimeSlot[], start: number, end: number): ScheduleNode | null {
    if (start > end) return null

    const mid = Math.floor((start + end) / 2)
    const node = new ScheduleNode(slots[mid])

    node.left = this.buildBalancedTree(slots, start, mid - 1)
    node.right = this.buildBalancedTree(slots, mid + 1, end)

    if (this.root === null) {
      this.root = node
    }

    return node
  }

  /**
   * Check if two time ranges overlap
   */
  private timeOverlaps(
    start1: Date,
    end1: Date,
    start2: Date,
    end2: Date
  ): boolean {
    return start1 < end2 && start2 < end1
  }

  /**
   * Get tree statistics
   */
  getStats(): BSTStatistics {
    const slots = this.inOrderTraversal()
    const vehicles = new Set(slots.map(slot => slot.vehicleId))
    
    return {
      totalSlots: slots.length,
      height: this.getHeight(this.root),
      vehicles
    }
  }

  private getHeight(node: ScheduleNode | null): number {
    if (node === null) return 0
    return Math.max(this.getHeight(node.left), this.getHeight(node.right)) + 1
  }

  /**
   * Batch insert with conflict detection
   */
  batchInsert(timeSlots: TimeSlot[]): { inserted: TimeSlot[]; conflicts: TimeSlot[] } {
    const inserted: TimeSlot[] = []
    const conflicts: TimeSlot[] = []

    for (const slot of timeSlots) {
      if (this.insert(slot)) {
        inserted.push(slot)
      } else {
        conflicts.push(slot)
      }
    }

    return { inserted, conflicts }
  }

  /**
   * Find optimal schedule suggestions
   */
  getScheduleOptimizations(): ScheduleOptimizations {
    const slots = this.inOrderTraversal()
    const vehicleUtilization = new Map<string, number>()

    // Calculate utilization per vehicle
    slots.forEach(slot => {
      const duration = slot.endTime.getTime() - slot.startTime.getTime()
      const currentUtil = vehicleUtilization.get(slot.vehicleId) || 0
      vehicleUtilization.set(slot.vehicleId, currentUtil + duration)
    })

    const avgUtilization = Array.from(vehicleUtilization.values())
      .reduce((sum, util) => sum + util, 0) / vehicleUtilization.size

    const underutilized: string[] = []
    const overutilized: string[] = []

    vehicleUtilization.forEach((util, vehicleId) => {
      if (util < avgUtilization * 0.7) {
        underutilized.push(vehicleId)
      } else if (util > avgUtilization * 1.3) {
        overutilized.push(vehicleId)
      }
    })

    const suggestions = [
      ...underutilized.map(v => `Consider assigning more routes to vehicle ${v}`),
      ...overutilized.map(v => `Consider redistributing routes from vehicle ${v}`)
    ]

    return {
      underutilizedVehicles: underutilized,
      overutilizedVehicles: overutilized,
      suggestions
    }
  }
}
