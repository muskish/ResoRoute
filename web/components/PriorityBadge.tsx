const COLORS: Record<string, string> = {
  critical: 'bg-critical/20 text-critical border-critical/60',
  high:     'bg-orange-500/20 text-orange-400 border-orange-500/60',
  medium:   'bg-warning/20 text-yellow-400 border-warning/60',
  low:      'bg-secondary/20 text-secondary border-secondary/60',
}

export function PriorityBadge({ priority }: { priority: string }) {
  return (
    <span className={`px-2 py-0.5 rounded text-[10px] font-mono font-semibold border ${COLORS[priority] ?? COLORS.low}`}>
      {priority.toUpperCase()}
    </span>
  )
}
