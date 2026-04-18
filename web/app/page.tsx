import { LiveMap }           from '@/components/LiveMap'
import { AgentActivityFeed } from '@/components/AgentActivityFeed'
import { TopBar }            from '@/components/TopBar'
import { WebSocketInit }     from '@/components/WebSocketInit'

export default function DashboardPage() {
  return (
    <main className="relative w-screen h-screen overflow-hidden bg-background">
      {/* Base layer — full-screen map */}
      <LiveMap />

      {/* Floating UI layers */}
      <div className="absolute inset-0 z-10 pointer-events-none">
        <TopBar />
        <AgentActivityFeed />
      </div>

      {/* Mounts WebSocket + REST data hydration — renders nothing */}
      <WebSocketInit />
    </main>
  )
}
