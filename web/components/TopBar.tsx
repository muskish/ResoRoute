'use client'
import { useDispatchStore } from '@/store/dispatchStore'

export function TopBar() {
  const volunteers = useDispatchStore((s) => s.volunteers)
  const tasks      = useDispatchStore((s) => s.tasks)

  const activeTasks = tasks.filter((t) => t.status === 'pending' || t.status === 'sos').length
  const onGround    = volunteers.filter((v) => v.status === 'active' || v.status === 'busy').length
  const critical    = tasks.filter((t) => t.priority === 'critical').length

  return (
    <header className="absolute top-4 left-1/2 -translate-x-1/2 z-20 flex items-center gap-6 px-6 py-2 pointer-events-auto glass-panel">
      {/* Logo */}
      <span className="font-mono font-bold tracking-widest text-sm select-none">
        <span className="text-primary">RESO</span>
        <span className="text-secondary">ROUTE</span>
      </span>

      <div className="w-px h-4 bg-white/10" />

      {/* Live stats */}
      <StatChip label="Active Tasks" value={activeTasks} color="text-secondary" />
      <StatChip label="On-Ground"    value={onGround}    color="text-primary" />
      {critical > 0 && (
        <StatChip label="Critical" value={critical} color="text-critical" />
      )}
    </header>
  )
}

function StatChip({ label, value, color }: { label: string; value: number; color: string }) {
  return (
    <div className="flex flex-col items-center">
      <span className={`font-mono font-bold text-base leading-none ${color}`}>{value}</span>
      <span className="text-white/40 text-[9px] uppercase tracking-wider">{label}</span>
    </div>
  )
}
