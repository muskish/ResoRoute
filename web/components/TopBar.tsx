'use client'
import { useResoRouteStore } from '@/store/useResoRouteStore'
import { useState } from 'react'

export function TopBar() {
  const volunteers = useResoRouteStore((s) => s.volunteers)
  const tasks      = useResoRouteStore((s) => s.tasks)

  const activeTasks = tasks.filter((t) => t.status !== 'completed').length
  const onGround    = volunteers.filter((v) => v.status !== 'offline').length
  const critical    = tasks.filter((t) => t.priority === 'critical').length

  // Mock WS connection status
  const [isConnected] = useState(true)

  return (
    <header className="absolute top-4 left-1/2 -translate-x-1/2 z-20 flex flex-wrap justify-center items-center gap-4 md:gap-6 px-4 md:px-6 py-2 w-[95%] md:w-auto pointer-events-auto glass-panel">
      {/* Logo */}
      <span className="font-mono font-bold tracking-widest text-sm select-none">
        <span className="text-primary">RESO</span>
        <span className="text-secondary">ROUTE</span>
      </span>

      <div className="hidden md:block w-px h-4 bg-white/10" />

      {/* Live stats */}
      <StatChip label="Active Tasks" value={activeTasks} color="text-secondary" />
      <StatChip label="On-Ground"    value={onGround}    color="text-primary" />
      {critical > 0 && (
        <StatChip label="Critical" value={critical} color="text-critical" />
      )}

      <div className="hidden md:block w-px h-4 bg-white/10" />

      {/* WS Connection Dot */}
      <div className="flex items-center gap-2">
        <div className={`w-2 h-2 rounded-full ${isConnected ? 'bg-primary shadow-[0_0_8px_rgba(0,255,65,0.8)]' : 'bg-critical shadow-[0_0_8px_rgba(255,42,42,0.8)]'}`} />
        <span className="text-white/40 text-[9px] uppercase tracking-wider hidden md:inline">Live</span>
      </div>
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
