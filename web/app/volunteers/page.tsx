'use client';
import { useDispatchStore } from '@/store/dispatchStore';
import { VolunteerCard } from '@/components/VolunteerCard';

export default function VolunteersPage() {
  const volunteers = useDispatchStore(s => s.volunteers);
  const activeCount = volunteers.filter(v => v.status === 'active').length;
  const busyCount = volunteers.filter(v => v.status === 'busy').length;

  return (
    <div className="p-8 bg-[#0B0C10] min-h-full">
      <div className="flex flex-col md:flex-row md:items-center justify-between mb-8 gap-4">
        <h1 className="text-[#64FFDA] text-2xl font-bold uppercase tracking-widest">VOLUNTEER ROSTER</h1>
        <div className="flex gap-4">
          <div className="bg-[#1F2833]/50 backdrop-blur border border-[#00FF41]/50 px-4 py-2 rounded-lg text-[#00FF41] text-sm font-mono font-bold shadow-[0_0_10px_rgba(0,255,65,0.2)]">
            {activeCount} ACTIVE
          </div>
          <div className="bg-[#1F2833]/50 backdrop-blur border border-[#FFC300]/50 px-4 py-2 rounded-lg text-[#FFC300] text-sm font-mono font-bold shadow-[0_0_10px_rgba(255,195,0,0.2)]">
            {busyCount} BUSY
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
        {volunteers.map(v => (
          <VolunteerCard key={v.id} volunteer={v} />
        ))}
      </div>
    </div>
  );
}
