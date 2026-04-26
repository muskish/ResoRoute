import { Volunteer } from '@/store/dispatchStore';
export function VolunteerCard({ volunteer }: { volunteer: Volunteer }) {
  const statusColor = volunteer.status === 'active' ? '#00FF41' : 
                      volunteer.status === 'busy' ? '#FFC300' : '#8B9DAE';

  return (
    <div className="bg-[#1F2833]/70 backdrop-blur-md rounded-2xl p-5 flex flex-col gap-3 hover:shadow-[0_0_15px_rgba(100,255,218,0.2)] transition-shadow">
      <div className="flex items-center gap-4">
        <div 
          className="w-12 h-12 rounded-full flex items-center justify-center text-black font-bold text-lg"
          style={{ backgroundColor: statusColor }}
        >
          {volunteer.name.split(' ').map(n => n[0]).join('').substring(0, 2).toUpperCase()}
        </div>
        <div className="flex-1">
          <h3 className="text-[#64FFDA] font-semibold text-lg">{volunteer.name}</h3>
          <p className="text-[#64FFDA]/70 text-sm font-mono">{volunteer.id}</p>
        </div>
        <span className={`px-2 py-0.5 rounded text-[10px] font-mono font-bold ${
          volunteer.status === 'active' ? 'bg-[#00FF41] text-black' :
          volunteer.status === 'busy' ? 'bg-[#FFC300] text-black' :
          'bg-[#8B9DAE] text-black'
        }`}>
          {volunteer.status.toUpperCase()}
        </span>
      </div>
      <div className="flex flex-wrap gap-2 mt-2">
        {volunteer.skills.map(s => (
          <span key={s} className="px-2 py-1 bg-[#0B0C10] border border-[#64FFDA] text-[#64FFDA] rounded-full text-xs font-mono">
            {s}
          </span>
        ))}
      </div>
      <div className="mt-2 text-[#8B9DAE] text-xs font-mono flex justify-between items-center">
        <span>{volunteer.lat.toFixed(4)}, {volunteer.lng.toFixed(4)}</span>
        <button className="bg-transparent border border-[#64FFDA] text-[#64FFDA] px-3 py-1 rounded hover:scale-105 hover:shadow-[0_0_8px_rgba(100,255,218,0.5)] transition-all">
          View on Map
        </button>
      </div>
    </div>
  );
}
