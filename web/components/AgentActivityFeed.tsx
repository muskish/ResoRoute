'use client'
import { useDispatchStore } from '@/store/dispatchStore'

export function AgentActivityFeed() {
  const tasks = useDispatchStore((s) => s.tasks)

  return (
    <aside
      className="
        absolute right-4 top-20 bottom-4 w-80 z-20
        flex flex-col gap-2 overflow-y-auto
        pointer-events-auto
      "
    >
      <p className="text-primary/60 text-xs font-mono uppercase tracking-widest mb-1 px-1">
        AI Dispatch Log
      </p>

      {tasks.length === 0 && (
        <div className="glass-panel p-4 text-surface text-sm text-center opacity-50">
          Awaiting first dispatch…
        </div>
      )}

      {tasks.map((task) => (
        <div
          key={task.task_id}
          className="glass-panel p-3 animate-slide-in"
        >
          <p className="text-[#64FFDA] text-[10px] font-mono mb-1">{task.task_id.toUpperCase()}</p>
          <p className="text-white/90 text-xs leading-relaxed">{task.ai_agent_reasoning || 'Analyzing situation...'}</p>
        </div>
      ))}
    </aside>
  )
}
