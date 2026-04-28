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
  status: 'pending' | 'accepted' | 'rejected'
  admin_override_volunteer_id?: string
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
  updateAILogStatus: (id: string, status: 'pending' | 'accepted' | 'rejected') => void
  updateAILogOverride: (id: string, volId: string) => void
  executeAIAssignment: (taskId: string, volunteerId: string) => void
  wsConnected:     boolean
  setWsConnected:  (status: boolean) => void
}

export const useResoRouteStore = create<ResoRouteStore>((set) => ({
  volunteers: [
    { id: 'vol_alpha7', name: 'Alex Vance', skills: ['medical', 'driving'], status: 'busy', lat: 19.081, lng: 72.881, battery_level: 80 },
    { id: 'vol_beta3', name: 'Sarah Connor', skills: ['heavy lifting', 'first aid'], status: 'available', lat: 19.085, lng: 72.875, battery_level: 95 },
    { id: 'vol_gamma1', name: 'John Doe', skills: ['comms', 'logistics'], status: 'offline', lat: 19.070, lng: 72.890, battery_level: 10 },
    { id: 'vol_delta4', name: 'Marcus Fenix', skills: ['heavy lifting', 'rescue'], status: 'available', lat: 19.088, lng: 72.866, battery_level: 90 },
    { id: 'vol_omega9', name: 'Nikola Tesla', skills: ['electrical', 'engineering'], status: 'available', lat: 19.068, lng: 72.882, battery_level: 100 },
    { id: 'vol_zeta2', name: 'Arthur Curry', skills: ['swimming', 'rescue', 'medical'], status: 'busy', lat: 19.100, lng: 72.890, battery_level: 85 },
    { id: 'vol_sigma6', name: 'Furiosa', skills: ['driving', 'logistics', 'combat'], status: 'available', lat: 19.077, lng: 72.852, battery_level: 60 },
    { id: 'vol_epsilon5', name: 'Dr. House', skills: ['medical', 'diagnostics'], status: 'offline', lat: 19.080, lng: 72.870, battery_level: 5 }
  ],
  tasks: [
    { id: "T-9982", status: "pending", priority: "critical", title: "Medical supplies needed at Sector 4", assigned_volunteer_id: "vol_alpha7", lat: 19.076, lng: 72.877 },
    { id: "T-9983", status: "pending", priority: "high", title: "Evacuation assistance at Block 7", assigned_volunteer_id: "vol_gamma1", lat: 19.082, lng: 72.881 },
    { id: "T-9984", status: "pending", priority: "low", title: "Food distribution at Camp B", assigned_volunteer_id: null, lat: 19.071, lng: 72.869 },
    { id: "T-9985", status: "pending", priority: "critical", title: "Building collapse near Main St. Heavy lifting required.", assigned_volunteer_id: null, lat: 19.090, lng: 72.865 },
    { id: "T-9986", status: "pending", priority: "high", title: "Power lines down, live wire exposed.", assigned_volunteer_id: "vol_omega9", lat: 19.065, lng: 72.885 },
    { id: "T-9987", status: "pending", priority: "critical", title: "Trapped individuals in submerged vehicle.", assigned_volunteer_id: "vol_zeta2", lat: 19.102, lng: 72.895 },
    { id: "T-9988", status: "pending", priority: "medium", title: "Transporting elderly to safe zone.", assigned_volunteer_id: null, lat: 19.075, lng: 72.850 }
  ],
  aiLogs: [
    { id: 'log_1', timestamp: new Date(Date.now() - 300000).toLocaleTimeString(), message: 'ResoRoute AI → Assigned vol_delta4 (Marcus Fenix) to "Building collapse near Main St." — 2km ETA, 90% battery, skills matched [heavy lifting, rescue]', task_id: 'T-9985', volunteer_id: 'vol_delta4', status: 'pending' },
    { id: 'log_2', timestamp: new Date(Date.now() - 150000).toLocaleTimeString(), message: 'ResoRoute AI → Assigned vol_beta3 (Sarah Connor) to "Food distribution at Camp B" — 1.5km ETA, 95% battery, low priority task matched to available unit.', task_id: 'T-9984', volunteer_id: 'vol_beta3', status: 'pending' },
    { id: 'log_3', timestamp: new Date().toLocaleTimeString(), message: 'ResoRoute AI → Assigned vol_sigma6 (Furiosa) to "Transporting elderly to safe zone" — 3.2km ETA, 60% battery, skills matched [driving, logistics]', task_id: 'T-9988', volunteer_id: 'vol_sigma6', status: 'pending' }
  ],
  wsConnected: false,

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

  updateAILogStatus: (id, status) =>
    set((state) => ({
      aiLogs: state.aiLogs.map((log) => log.id === id ? { ...log, status } : log)
    })),

  updateAILogOverride: (id, admin_override_volunteer_id) =>
    set((state) => ({
      aiLogs: state.aiLogs.map((log) => log.id === id ? { ...log, admin_override_volunteer_id } : log)
    })),

  executeAIAssignment: (taskId, volunteerId) =>
    set((state) => ({
      tasks: state.tasks.map(t => t.id === taskId ? { ...t, status: 'dispatched', assigned_volunteer_id: volunteerId } : t),
      volunteers: state.volunteers.map(v => v.id === volunteerId ? { ...v, status: 'busy' } : v)
    })),
  
  setWsConnected: (status) => set({ wsConnected: status }),
}))
