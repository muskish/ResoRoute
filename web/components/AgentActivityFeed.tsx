'use client'
import { useResoRouteStore } from '@/store/useResoRouteStore'

export function AgentActivityFeed() {
  const aiLogs = useResoRouteStore((s) => s.aiLogs)

  return (
    <aside
      className="
        absolute right-4 top-20 bottom-4 w-full md:w-80 z-20
        hidden md:flex flex-col gap-2 overflow-y-auto
        pointer-events-auto
      "
    >
      <p className="text-primary/60 text-xs font-mono uppercase tracking-widest mb-1 px-1">
        AI Dispatch Log
      </p>

      {aiLogs.length === 0 && (
        <div className="glass-panel p-4 text-surface text-sm text-center opacity-50">
          Awaiting first dispatch…
        </div>
      )}

      {aiLogs.map((log) => (
        <div
          key={log.id}
          className="glass-panel p-3 animate-slide-in"
        >
          <p className="text-[#64FFDA] text-[10px] font-mono mb-1">{log.timestamp}</p>
          <p className="text-white/90 text-xs leading-relaxed">{log.message}</p>
        </div>
      ))}
    </aside>
  )
}
