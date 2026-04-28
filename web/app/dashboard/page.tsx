'use client';
import { WebSocketInit } from '@/components/WebSocketInit';
import { TopBar } from '@/components/TopBar';
import { LiveMap } from '@/components/LiveMap';
import { AgentActivityFeed } from '@/components/AgentActivityFeed';


export default function DashboardPage() {

  return (
    <div className="relative w-full h-full bg-[#0B0C10] flex flex-col overflow-hidden">
      <WebSocketInit />
      <TopBar />
      <div className="flex-1 flex w-full relative overflow-hidden">
        <div className="flex-1 w-0 h-full relative overflow-hidden">
          <div className="absolute inset-0">
             <LiveMap />
          </div>
        </div>
        <div className="w-96 shrink-0 relative hidden lg:block">
          {/* Using AgentActivityFeed. Since it has absolute, we render it. We provide a w-96 wrapper in flex row. */}
          <AgentActivityFeed />
        </div>
      </div>
    </div>
  );
}
