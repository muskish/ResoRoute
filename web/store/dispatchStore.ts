import { create } from 'zustand';
import { immer } from 'zustand/middleware/immer';

export type Task = {
  task_id: string;
  status: 'pending' | 'dispatched' | 'sos';
  priority: 'critical' | 'high' | 'low';
  description: string;
  ai_agent_reasoning: string;
  assigned_volunteer_id: string;
  location: { lat: number; lng: number };
};

export type Volunteer = {
  id: string;
  name: string;
  skills: string[];
  status: 'active' | 'busy' | 'resting';
  lat: number;
  lng: number;
};

type DispatchState = {
  tasks: Task[];
  volunteers: Volunteer[];
  activeTaskId: string | null;
};

type DispatchActions = {
  setTasks: (tasks: Task[]) => void;
  updateTask: (taskId: string, update: Partial<Task>) => void;
  setVolunteers: (volunteers: Volunteer[]) => void;
  updateVolunteerLocation: (id: string, lat: number, lng: number) => void;
  setActiveTask: (taskId: string | null) => void;
};

export const useDispatchStore = create<DispatchState & DispatchActions>()(
  immer((set) => ({
    tasks: [
      { task_id: "T-9982", status: "sos", priority: "critical", description: "Medical supplies needed at Sector 4", ai_agent_reasoning: "High density of SOS signals detected. Routing closest available medic.", assigned_volunteer_id: "V-102", location: { lat: 19.076, lng: 72.877 } },
      { task_id: "T-9983", status: "pending", priority: "high", description: "Evacuation assistance at Block 7", ai_agent_reasoning: "Flood risk zone detected. Dispatching nearest logistics volunteer.", assigned_volunteer_id: "V-105", location: { lat: 19.082, lng: 72.881 } },
      { task_id: "T-9984", status: "dispatched", priority: "low", description: "Food distribution at Camp B", ai_agent_reasoning: "Routine task. Assigning available low-priority volunteer.", assigned_volunteer_id: "V-108", location: { lat: 19.071, lng: 72.869 } }
    ],
    volunteers: [
      { id: 'vol_alpha7', name: 'Alex Vance', skills: ['medical', 'driving'], status: 'busy', lat: 19.081, lng: 72.881 },
      { id: 'vol_beta3', name: 'Sarah Connor', skills: ['heavy lifting', 'first aid'], status: 'active', lat: 19.085, lng: 72.875 },
      { id: 'vol_gamma1', name: 'John Doe', skills: ['comms', 'logistics'], status: 'resting', lat: 19.070, lng: 72.890 }
    ],
    activeTaskId: null,
    setTasks: (tasks) => set((state) => { state.tasks = tasks; }),
    updateTask: (taskId, update) => set((state) => {
      const idx = state.tasks.findIndex((t) => t.task_id === taskId);
      if (idx !== -1) {
        state.tasks[idx] = { ...state.tasks[idx], ...update };
      }
    }),
    setVolunteers: (volunteers) => set((state) => { state.volunteers = volunteers; }),
    updateVolunteerLocation: (id, lat, lng) => set((state) => {
      const idx = state.volunteers.findIndex((v) => v.id === id);
      if (idx !== -1) {
        state.volunteers[idx].lat = lat;
        state.volunteers[idx].lng = lng;
      }
    }),
    setActiveTask: (taskId) => set((state) => { state.activeTaskId = taskId; }),
  }))
);
