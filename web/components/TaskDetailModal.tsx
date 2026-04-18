'use client'
import { Task } from '@/store/useResoRouteStore'
import { PriorityBadge } from './PriorityBadge'

interface Props {
  task: Task | null
  onClose: () => void
  onOverride: (taskId: string) => void
}

export function TaskDetailModal({ task, onClose, onOverride }: Props) {
  if (!task) return null

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-sm pointer-events-auto">
      <div className="glass-panel w-full max-w-md p-6 flex flex-col gap-4">
        {/* Header */}
        <div className="flex items-start justify-between gap-3">
          <div className="flex flex-col gap-1">
            <PriorityBadge priority={task.priority} />
            <h2 className="text-white font-semibold text-lg leading-tight mt-1">{task.title}</h2>
          </div>
          <button
            onClick={onClose}
            className="text-white/40 hover:text-white text-xl leading-none transition-colors"
          >
            ✕
          </button>
        </div>

        {/* Status */}
        <div className="flex items-center gap-2">
          <span className="text-white/40 text-xs uppercase tracking-wider">Status</span>
          <span className="text-secondary font-mono text-xs">{task.status}</span>
        </div>

        {/* AI Reasoning placeholder */}
        <div className="bg-background/60 rounded-lg p-3 border border-primary/10">
          <p className="text-primary/60 text-[10px] font-mono uppercase tracking-wider mb-1">
            AI Reasoning
          </p>
          <p className="text-white/70 text-xs leading-relaxed">
            {task.assigned_volunteer_id
              ? `Dispatched to volunteer ${task.assigned_volunteer_id.slice(0, 8)}…`
              : 'Awaiting AI dispatch…'}
          </p>
        </div>

        {/* Actions */}
        <button
          onClick={() => onOverride(task.id)}
          className="
            mt-2 w-full py-2 rounded-lg border border-warning/60
            text-warning font-mono text-sm tracking-wider
            hover:bg-warning/10 transition-colors
          "
        >
          ⚡ Override AI Assignment
        </button>
      </div>
    </div>
  )
}
