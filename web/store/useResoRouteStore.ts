import { create } from 'zustand'

export interface Volunteer {
  id: string
  name: string
  lat: number
  lng: number
  status: 'available' | 'en_route' | 'busy' | 'offline'
  battery_level: number
  skills: string[]
}

export interface Task {
  id: string
  title: string
  priority: 'critical' | 'high' | 'medium' | 'low'
  lat: number
  lng: number
  status: 'pending' | 'dispatched' | 'in_progress' | 'completed'
  assigned_volunteer_id: string | null
}

export interface AILogEntry {
  id: string
  timestamp: string
  message: string
  task_id: string
  volunteer_id: string
}

interface ResoRouteStore {
  volunteers: Volunteer[]
  tasks: Task[]
  aiLogs: AILogEntry[]
  setVolunteers:   (volunteers: Volunteer[]) => void
  setTasks:        (tasks: Task[]) => void
  updateVolunteer: (data: Partial<Volunteer> & { id: string }) => void
  updateTask:      (data: Partial<Task> & { id: string }) => void
  addAILog:        (log: AILogEntry) => void
}

export const useResoRouteStore = create<ResoRouteStore>((set) => ({
  volunteers: [],
  tasks: [],
  aiLogs: [],

  setVolunteers: (volunteers) => set({ volunteers }),
  setTasks:      (tasks) => set({ tasks }),

  updateVolunteer: (data) =>
    set((state) => ({
      volunteers: state.volunteers.map((v) => v.id === data.id ? { ...v, ...data } : v),
    })),

  updateTask: (data) =>
    set((state) => ({
      tasks: state.tasks.map((t) => t.id === data.id ? { ...t, ...data } : t),
    })),

  addAILog: (log) =>
    set((state) => ({ aiLogs: [log, ...state.aiLogs].slice(0, 100) })),
}))
