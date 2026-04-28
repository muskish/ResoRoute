import { create } from 'zustand';
import { immer } from 'zustand/middleware/immer';

export type Task = {
  task_id: string;
  status: 'pending' | 'dispatched' | 'sos';
  priority: 'critical' | 'high' | 'medium' | 'low';
  description: string;
  ai_agent_reasoning: string;
  assigned_volunteer_id: string | null;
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
      { task_id: "T-9982", status: "sos", priority: "critical", description: "Medical supplies needed at Sector 4", ai_agent_reasoning: "High density of SOS signals detected. Routing closest available medic.", assigned_volunteer_id: "vol_alpha7", location: { lat: 19.076, lng: 72.877 } },
      { task_id: "T-9983", status: "pending", priority: "high", description: "Evacuation assistance at Block 7", ai_agent_reasoning: "Flood risk zone detected. Dispatching nearest logistics volunteer.", assigned_volunteer_id: "vol_gamma1", location: { lat: 19.082, lng: 72.881 } },
      { task_id: "T-9984", status: "dispatched", priority: "low", description: "Food distribution at Camp B", ai_agent_reasoning: "Routine task. Assigning available low-priority volunteer.", assigned_volunteer_id: "vol_beta3", location: { lat: 19.071, lng: 72.869 } },
      { task_id: "T-9985", status: "dispatched", priority: "critical", description: "Building collapse near Main St. Heavy lifting required.", ai_agent_reasoning: "Critical trauma risk. Cross-referencing volunteers with 'heavy lifting' and 'medical' skills. V-112 is 2km away with 90% battery.", assigned_volunteer_id: "vol_delta4", location: { lat: 19.090, lng: 72.865 } },
      { task_id: "T-9986", status: "pending", priority: "high", description: "Power lines down, live wire exposed.", ai_agent_reasoning: "Requires electrical safety gear. Scanning available personnel. Found match: V-115.", assigned_volunteer_id: "vol_omega9", location: { lat: 19.065, lng: 72.885 } },
      { task_id: "T-9987", status: "sos", priority: "critical", description: "Trapped individuals in submerged vehicle.", ai_agent_reasoning: "Immediate aquatic rescue needed. Dispatching Rescue Diver (V-201) and nearest Medic (V-205).", assigned_volunteer_id: "vol_zeta2", location: { lat: 19.102, lng: 72.895 } },
      { task_id: "T-9988", status: "dispatched", priority: "medium", description: "Transporting elderly to safe zone.", ai_agent_reasoning: "Matches transport vehicle requirement. Volunteer V-099 has a transport van and is currently idle.", assigned_volunteer_id: "vol_sigma6", location: { lat: 19.075, lng: 72.850 } }
    ],
    volunteers: [
      { id: 'vol_alpha7', name: 'Alex Vance', skills: ['medical', 'driving'], status: 'busy', lat: 19.081, lng: 72.881 },
      { id: 'vol_beta3', name: 'Sarah Connor', skills: ['heavy lifting', 'first aid'], status: 'active', lat: 19.085, lng: 72.875 },
      { id: 'vol_gamma1', name: 'John Doe', skills: ['comms', 'logistics'], status: 'resting', lat: 19.070, lng: 72.890 },
      { id: 'vol_delta4', name: 'Marcus Fenix', skills: ['heavy lifting', 'rescue'], status: 'busy', lat: 19.088, lng: 72.866 },
      { id: 'vol_omega9', name: 'Nikola Tesla', skills: ['electrical', 'engineering'], status: 'active', lat: 19.068, lng: 72.882 },
      { id: 'vol_zeta2', name: 'Arthur Curry', skills: ['swimming', 'rescue', 'medical'], status: 'busy', lat: 19.100, lng: 72.890 },
      { id: 'vol_sigma6', name: 'Furiosa', skills: ['driving', 'logistics', 'combat'], status: 'busy', lat: 19.077, lng: 72.852 },
      { id: 'vol_epsilon5', name: 'Dr. House', skills: ['medical', 'diagnostics'], status: 'resting', lat: 19.080, lng: 72.870 }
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
