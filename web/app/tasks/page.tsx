'use client';
import { useState } from 'react';
import { useDispatchStore, Task } from '@/store/dispatchStore';
import { PriorityBadge } from '@/components/PriorityBadge';
import { TaskDetailModal } from '@/components/TaskDetailModal';

export default function TasksPage() {
  const tasks = useDispatchStore(s => s.tasks);
  const [filter, setFilter] = useState<'ALL' | 'pending' | 'dispatched' | 'sos'>('ALL');
  const [selectedTask, setSelectedTask] = useState<Task | null>(null);

  const filteredTasks = tasks.filter(t => filter === 'ALL' || t.status === filter);

  return (
    <div className="p-8 bg-[#0B0C10] min-h-full">
      <div className="flex flex-col md:flex-row md:items-center justify-between mb-8 gap-4">
        <h1 className="text-[#64FFDA] text-2xl font-bold uppercase tracking-widest">TASK QUEUE</h1>
        
        <div className="flex gap-2">
          {(['ALL', 'pending', 'dispatched', 'sos'] as const).map(f => (
            <button
              key={f}
              onClick={() => setFilter(f)}
              className={`px-4 py-2 rounded-lg text-xs font-mono font-bold transition-all border ${
                filter === f 
                  ? 'bg-[#64FFDA]/20 border-[#64FFDA] text-[#64FFDA]' 
                  : 'border-[#8B9DAE]/30 text-[#8B9DAE] hover:border-[#64FFDA]/50 hover:text-[#64FFDA]/80'
              }`}
            >
              {f.toUpperCase()}
            </button>
          ))}
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {filteredTasks.map(task => (
          <div 
            key={task.task_id}
            onClick={() => setSelectedTask(task)}
            className="bg-[#1F2833]/70 backdrop-blur-md rounded-xl p-5 border border-[#8B9DAE]/10 cursor-pointer hover:border-[#64FFDA]/50 hover:shadow-[0_0_15px_rgba(100,255,218,0.1)] transition-all flex flex-col gap-3"
          >
            <div className="flex justify-between items-start">
              <span className="text-[#8B9DAE] font-mono text-xs">{task.task_id.substring(0, 8).toUpperCase()}</span>
              <div className="flex gap-2">
                <span className={`px-2 py-0.5 rounded text-[10px] font-mono font-semibold border ${
                  task.status === 'sos' ? 'border-[#FF2A2A] text-[#FF2A2A] bg-[#FF2A2A]/20' :
                  task.status === 'dispatched' ? 'border-[#00FF41] text-[#00FF41] bg-[#00FF41]/20' :
                  'border-[#FFC300] text-[#FFC300] bg-[#FFC300]/20'
                }`}>
                  {task.status.toUpperCase()}
                </span>
                <PriorityBadge priority={task.priority} />
              </div>
            </div>
            
            <p className="text-white text-sm mt-1 line-clamp-2">{task.description}</p>
            
            <div className="mt-auto pt-4 border-t border-[#8B9DAE]/10 flex justify-between items-center text-xs font-mono">
              <span className="text-[#8B9DAE]">ASSIGNED:</span>
              <span className={task.assigned_volunteer_id ? 'text-[#64FFDA]' : 'text-[#8B9DAE]/50'}>
                {task.assigned_volunteer_id ? task.assigned_volunteer_id.substring(0, 8).toUpperCase() : 'UNASSIGNED'}
              </span>
            </div>
          </div>
        ))}
      </div>

      {selectedTask && (
        <TaskDetailModal 
          task={{
            id: selectedTask.task_id,
            title: selectedTask.description,
            priority: selectedTask.priority as 'critical' | 'high' | 'medium' | 'low',
            status: selectedTask.status as 'pending' | 'dispatched' | 'in_progress' | 'completed',
            lat: selectedTask.location.lat,
            lng: selectedTask.location.lng,
            assigned_volunteer_id: selectedTask.assigned_volunteer_id || null
          }}
          onClose={() => setSelectedTask(null)} 
        />
      )}
    </div>
  );
}
