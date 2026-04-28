'use client'
import { useState } from 'react'
import { useResoRouteStore, AILogEntry } from '@/store/useResoRouteStore'
import { Check, X, Edit2, ChevronDown } from 'lucide-react'

export function AgentActivityFeed() {
  const { aiLogs, volunteers, updateAILogStatus, updateAILogOverride, executeAIAssignment } = useResoRouteStore()
  const [editingLogId, setEditingLogId] = useState<string | null>(null)
  const [selectedVolId, setSelectedVolId] = useState<string>('')

  const handleAccept = (log: AILogEntry) => {
    updateAILogStatus(log.id, 'accepted')
    executeAIAssignment(log.task_id, log.volunteer_id)
  }

  const handleReject = (log: AILogEntry) => {
    updateAILogStatus(log.id, 'rejected')
  }

  const handleEditConfirm = (log: AILogEntry) => {
    if (!selectedVolId) return;
    updateAILogStatus(log.id, 'accepted')
    updateAILogOverride(log.id, selectedVolId)
    executeAIAssignment(log.task_id, selectedVolId)
    setEditingLogId(null)
  }

  return (
    <aside
      className="
        absolute right-4 top-20 bottom-4 w-full md:w-[350px] z-20
        hidden md:flex flex-col gap-2 overflow-y-auto
        pointer-events-auto
      "
    >
      <p className="text-[#00FF41]/60 text-xs font-mono uppercase tracking-widest mb-1 px-1">
        AI Dispatch Queue
      </p>

      {aiLogs.length === 0 && (
        <div className="glass-panel p-4 text-[#8B9DAE] text-sm text-center opacity-50 font-mono">
          Awaiting dispatches...
        </div>
      )}

      {aiLogs.map((log) => (
        <div key={log.id} className="glass-panel p-3 animate-slide-in flex flex-col gap-2">
          <div className="flex justify-between items-start">
            <p className="text-[#64FFDA] text-[10px] font-mono">{log.timestamp}</p>
            {log.status === 'accepted' && <span className="text-[#00FF41] text-[10px] uppercase font-mono tracking-widest flex items-center gap-1"><Check size={10} /> Accepted</span>}
            {log.status === 'rejected' && <span className="text-[#FF2A2A] text-[10px] uppercase font-mono tracking-widest flex items-center gap-1"><X size={10} /> Rejected</span>}
          </div>
          
          <p className="text-white/90 text-xs leading-relaxed font-mono">
            {log.message}
          </p>

          {log.admin_override_volunteer_id && (
            <div className="mt-2 p-2 bg-[#FFD700]/10 border border-[#FFD700]/30 rounded">
              <span className="text-[#FFD700] text-[10px] font-bold tracking-widest uppercase block mb-1">
                Admin Override Applied
              </span>
              <span className="text-white/80 text-xs font-mono">
                Task manually assigned to: <strong className="text-white">{volunteers.find(v => v.id === log.admin_override_volunteer_id)?.name || 'Unknown'}</strong>
              </span>
            </div>
          )}

          {log.status === 'pending' && editingLogId !== log.id && (
            <div className="flex gap-2 mt-1">
              <button onClick={() => handleAccept(log)} className="flex-1 bg-[#00FF41]/10 hover:bg-[#00FF41]/20 text-[#00FF41] border border-[#00FF41]/30 py-1.5 rounded text-[10px] uppercase font-bold tracking-widest transition-colors flex justify-center items-center gap-1">
                <Check size={12} /> Accept
              </button>
              <button onClick={() => { setEditingLogId(log.id); setSelectedVolId(''); }} className="flex-1 bg-[#64FFDA]/10 hover:bg-[#64FFDA]/20 text-[#64FFDA] border border-[#64FFDA]/30 py-1.5 rounded text-[10px] uppercase font-bold tracking-widest transition-colors flex justify-center items-center gap-1">
                <Edit2 size={12} /> Edit
              </button>
              <button onClick={() => handleReject(log)} className="flex-1 bg-[#FF2A2A]/10 hover:bg-[#FF2A2A]/20 text-[#FF2A2A] border border-[#FF2A2A]/30 py-1.5 rounded text-[10px] uppercase font-bold tracking-widest transition-colors flex justify-center items-center gap-1">
                <X size={12} /> Reject
              </button>
            </div>
          )}

          {log.status === 'pending' && editingLogId === log.id && (
            <div className="flex flex-col gap-2 mt-1 p-2 bg-black/30 rounded border border-[#64FFDA]/20">
              <label className="text-[10px] text-[#8B9DAE] uppercase font-mono">Select Alternative Volunteer:</label>
              <div className="relative">
                <select 
                  className="w-full bg-[#1F2833] border border-[#8B9DAE]/30 rounded text-xs text-white p-2 appearance-none outline-none focus:border-[#64FFDA]"
                  value={selectedVolId}
                  onChange={(e) => setSelectedVolId(e.target.value)}
                >
                  <option value="" disabled>-- Choose Volunteer --</option>
                  {volunteers.filter(v => v.status === 'available').map(v => (
                    <option key={v.id} value={v.id}>{v.name} (Bat: {v.battery_level}%, Skills: {v.skills.join(',')})</option>
                  ))}
                </select>
                <ChevronDown size={14} className="absolute right-2 top-2.5 text-[#8B9DAE] pointer-events-none" />
              </div>
              <div className="flex gap-2">
                <button onClick={() => handleEditConfirm(log)} disabled={!selectedVolId} className="flex-1 bg-[#00FF41] text-black py-1.5 rounded text-[10px] uppercase font-bold tracking-widest disabled:opacity-50 transition-colors">
                  Confirm
                </button>
                <button onClick={() => setEditingLogId(null)} className="flex-1 bg-transparent border border-[#8B9DAE]/50 text-[#8B9DAE] py-1.5 rounded text-[10px] uppercase font-bold tracking-widest hover:text-white transition-colors">
                  Cancel
                </button>
              </div>
            </div>
          )}
        </div>
      ))}
    </aside>
  )
}
