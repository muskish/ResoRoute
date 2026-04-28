import Link from 'next/link';
import { ArrowRight, Download, Activity, Globe, MessageSquare, ShieldAlert } from 'lucide-react';

export default function LandingPage() {
  return (
    <div className="relative min-h-screen bg-[#0B0C10] text-white overflow-x-hidden overflow-y-auto font-mono">
      {/* Dynamic Background Grid & Glows */}
      <div 
        className="fixed inset-0 z-0 opacity-[0.15] pointer-events-none"
        style={{
          backgroundSize: '40px 40px',
          backgroundImage: 'linear-gradient(to right, #00FF41 1px, transparent 1px), linear-gradient(to bottom, #00FF41 1px, transparent 1px)',
          maskImage: 'linear-gradient(to bottom, black 40%, transparent 100%)',
          WebkitMaskImage: 'linear-gradient(to bottom, black 40%, transparent 100%)'
        }}
      />
      <div className="absolute top-[-20%] left-[-10%] w-[60%] h-[60%] bg-[#00FF41]/20 blur-[180px] rounded-full pointer-events-none mix-blend-screen" />
      <div className="absolute bottom-[10%] right-[-10%] w-[50%] h-[50%] bg-[#64FFDA]/10 blur-[150px] rounded-full pointer-events-none mix-blend-screen" />

      {/* Top Incident Ticker */}
      <div className="w-full bg-[#1F2833]/90 border-b border-[#00FF41]/30 overflow-hidden relative z-30 h-8 flex items-center shadow-[0_0_15px_rgba(0,255,65,0.1)]">
        <div className="absolute left-0 top-0 bottom-0 w-24 bg-gradient-to-r from-[#1F2833] to-transparent z-10" />
        <div className="whitespace-nowrap flex animate-marquee text-[10px] text-[#00FF41] font-bold tracking-[0.2em] uppercase">
          <span className="mx-8">🚨 ACTIVE INCIDENT: MEDICAL EMERGENCY IN SECTOR 4</span>
          <span className="mx-8 text-[#FFD700]">⚠️ ALERT: FLOOD RISK HIGH IN BLOCK 7</span>
          <span className="mx-8 text-[#64FFDA]">✓ UPDATE: VOLUNTEERS DISPATCHED TO MAIN ST</span>
          <span className="mx-8">🚨 ACTIVE INCIDENT: POWER LINES DOWN, LIVE WIRE EXPOSED</span>
          {/* Duplicate for seamless loop */}
          <span className="mx-8">🚨 ACTIVE INCIDENT: MEDICAL EMERGENCY IN SECTOR 4</span>
          <span className="mx-8 text-[#FFD700]">⚠️ ALERT: FLOOD RISK HIGH IN BLOCK 7</span>
          <span className="mx-8 text-[#64FFDA]">✓ UPDATE: VOLUNTEERS DISPATCHED TO MAIN ST</span>
          <span className="mx-8">🚨 ACTIVE INCIDENT: POWER LINES DOWN, LIVE WIRE EXPOSED</span>
        </div>
        <div className="absolute right-0 top-0 bottom-0 w-24 bg-gradient-to-l from-[#1F2833] to-transparent z-10" />
      </div>

      {/* Navbar */}
      <nav className="relative z-20 flex items-center justify-between px-6 py-5 max-w-7xl mx-auto w-full">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-lg bg-[#1F2833] border border-[#00FF41]/50 flex items-center justify-center shadow-[0_0_20px_rgba(0,255,65,0.2)]">
            <Globe className="w-6 h-6 text-[#00FF41]" />
          </div>
          <span className="text-xl md:text-2xl font-bold text-[#00FF41] tracking-[0.2em] uppercase">ResoRoute</span>
        </div>
        <div className="flex items-center gap-4 md:gap-6">
          <a href="https://drive.google.com/uc?export=download&id=1eTr7YslapwDc2_UAvlMfO1RpadXEdSBk" target="_blank" rel="noopener noreferrer" className="text-[#8B9DAE] hover:text-[#64FFDA] transition-colors text-xs md:text-sm tracking-widest hidden md:flex items-center gap-2">
            <Download size={14} /> APP
          </a>
          <Link 
            href="/login" 
            className="px-5 py-2 md:px-6 md:py-2.5 rounded border border-[#00FF41] text-[#00FF41] hover:bg-[#00FF41] hover:text-black transition-all text-xs md:text-sm tracking-widest font-bold shadow-[0_0_10px_rgba(0,255,65,0.2)] hover:shadow-[0_0_20px_rgba(0,255,65,0.6)]"
          >
            COMMAND LOGIN
          </Link>
        </div>
      </nav>

      {/* Hero Section */}
      <main className="relative z-10 flex flex-col items-center justify-center pt-24 pb-16 md:pt-32 md:pb-24 px-4 text-center max-w-5xl mx-auto min-h-[70vh]">
        <div className="inline-flex items-center gap-2 px-4 py-2 mb-8 rounded-full border border-[#64FFDA]/30 bg-[#64FFDA]/10 backdrop-blur-md text-[#64FFDA] text-[10px] md:text-xs tracking-widest uppercase shadow-[0_0_15px_rgba(100,255,218,0.1)]">
          <span className="relative flex h-2 w-2">
            <span className="animate-ping-slow absolute inline-flex h-full w-full rounded-full bg-[#64FFDA] opacity-75"></span>
            <span className="relative inline-flex rounded-full h-2 w-2 bg-[#64FFDA]"></span>
          </span>
          System Status: Online & Active
        </div>
        
        <h1 className="text-5xl sm:text-6xl md:text-8xl font-black mb-6 tracking-tighter leading-[1.1]">
          <span className="text-white block drop-shadow-lg">INTELLIGENT</span>
          <span className="text-transparent bg-clip-text bg-gradient-to-r from-[#00FF41] via-[#64FFDA] to-[#00FF41] drop-shadow-[0_0_30px_rgba(0,255,65,0.3)] bg-[length:200%_auto] animate-pulse">
            DISPATCH
          </span>
          <span className="text-white block text-4xl sm:text-5xl md:text-7xl mt-2 drop-shadow-lg">
            & COORDINATION
          </span>
        </h1>
        
        <p className="text-[#8B9DAE] text-base md:text-xl max-w-3xl mb-12 leading-relaxed px-4">
          ResoRoute empowers disaster response teams with AI-driven task allocation, real-time map tracking, and seamless communication between command centers and on-ground heroes.
        </p>

        <div className="flex flex-col sm:flex-row gap-4 w-full justify-center px-4">
          <a 
            href="https://drive.google.com/uc?export=download&id=1eTr7YslapwDc2_UAvlMfO1RpadXEdSBk" 
            target="_blank" 
            rel="noopener noreferrer"
            className="w-full sm:w-auto px-8 py-4 bg-[#00FF41] text-black font-bold text-sm md:text-base rounded-lg hover:bg-[#00FF41]/90 hover:scale-105 transition-all tracking-wider shadow-[0_0_20px_rgba(0,255,65,0.3)] hover:shadow-[0_0_30px_rgba(0,255,65,0.5)] flex items-center justify-center gap-3"
          >
            <Download className="w-5 h-5" />
            VOLUNTEER APP
          </a>
          <Link 
            href="/login"
            className="w-full sm:w-auto px-8 py-4 bg-[#1F2833]/80 backdrop-blur-md border border-[#8B9DAE]/30 text-white font-bold text-sm md:text-base rounded-lg hover:border-[#64FFDA] hover:bg-[#1F2833] transition-all tracking-wider flex items-center justify-center gap-3 group"
          >
            COMMAND CENTER
            <ArrowRight className="w-5 h-5 group-hover:translate-x-1 transition-transform text-[#64FFDA]" />
          </Link>
        </div>
      </main>

      {/* Features Showcase */}
      <section className="relative z-10 py-24 px-6 md:px-12 border-y border-[#1F2833] bg-[#0B0C10]/80 backdrop-blur-xl">
        <div className="max-w-7xl mx-auto">
          <div className="text-center mb-16">
            <h2 className="text-3xl md:text-4xl font-bold text-white tracking-widest uppercase mb-4 drop-shadow-md">Crisis Control Arsenal</h2>
            <p className="text-[#8B9DAE] text-sm md:text-base max-w-2xl mx-auto">Powerful tools designed for rapid response and optimal resource allocation.</p>
          </div>
          
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6 md:gap-8">
            {/* Card 1 */}
            <div className="group p-8 rounded-2xl bg-[#1F2833]/40 border border-[#8B9DAE]/10 hover:border-[#00FF41]/50 hover:bg-[#1F2833]/60 transition-all shadow-lg hover:shadow-[0_0_30px_rgba(0,255,65,0.1)]">
              <div className="w-14 h-14 bg-[#00FF41]/10 rounded-xl flex items-center justify-center mb-6 group-hover:scale-110 transition-transform">
                <Activity className="w-7 h-7 text-[#00FF41]" />
              </div>
              <h3 className="text-xl font-bold mb-3 text-white tracking-wide">AI Task Dispatch</h3>
              <p className="text-[#8B9DAE] text-sm leading-relaxed">
                Automatically assign emergency tasks to the most suitable volunteers based on location, skills, and current load.
              </p>
            </div>
            {/* Card 2 */}
            <div className="group p-8 rounded-2xl bg-[#1F2833]/40 border border-[#8B9DAE]/10 hover:border-[#64FFDA]/50 hover:bg-[#1F2833]/60 transition-all shadow-lg hover:shadow-[0_0_30px_rgba(100,255,218,0.1)]">
              <div className="w-14 h-14 bg-[#64FFDA]/10 rounded-xl flex items-center justify-center mb-6 group-hover:scale-110 transition-transform">
                <Globe className="w-7 h-7 text-[#64FFDA]" />
              </div>
              <h3 className="text-xl font-bold mb-3 text-white tracking-wide">Live Tracking</h3>
              <p className="text-[#8B9DAE] text-sm leading-relaxed">
                Monitor volunteer movements and task statuses in real-time on the command center interactive map.
              </p>
            </div>
            {/* Card 3 */}
            <div className="group p-8 rounded-2xl bg-[#1F2833]/40 border border-[#8B9DAE]/10 hover:border-[#FFD700]/50 hover:bg-[#1F2833]/60 transition-all shadow-lg hover:shadow-[0_0_30px_rgba(255,215,0,0.1)]">
              <div className="w-14 h-14 bg-[#FFD700]/10 rounded-xl flex items-center justify-center mb-6 group-hover:scale-110 transition-transform">
                <MessageSquare className="w-7 h-7 text-[#FFD700]" />
              </div>
              <h3 className="text-xl font-bold mb-3 text-white tracking-wide">Instant Comms</h3>
              <p className="text-[#8B9DAE] text-sm leading-relaxed">
                Bi-directional activity feed ensures everyone stays in the loop during critical operations.
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* App Download Section */}
      <section id="download" className="relative z-10 py-24 md:py-32 px-6 max-w-6xl mx-auto flex flex-col md:flex-row items-center justify-between gap-16">
        <div className="flex-1 text-center md:text-left">
          <div className="inline-flex items-center gap-2 text-[#64FFDA] text-xs font-bold tracking-widest uppercase mb-4 bg-[#64FFDA]/10 px-3 py-1 rounded-full border border-[#64FFDA]/20">
            <ShieldAlert size={14} /> For Volunteers
          </div>
          <h2 className="text-4xl md:text-5xl lg:text-6xl font-black mb-6 leading-tight">
            Join The <span className="text-transparent bg-clip-text bg-gradient-to-r from-[#00FF41] to-[#64FFDA]">Network</span>
          </h2>
          <p className="text-[#8B9DAE] text-base md:text-lg mb-10 max-w-lg mx-auto md:mx-0">
            Download the ResoRoute mobile app to receive immediate task assignments, navigate to crisis zones, and update mission statuses on the fly. Your help is just a tap away.
          </p>
          
          <div className="flex flex-col sm:flex-row gap-4 justify-center md:justify-start">
            {/* Mock App Store Button */}
            <a href="https://drive.google.com/uc?export=download&id=1eTr7YslapwDc2_UAvlMfO1RpadXEdSBk" target="_blank" rel="noopener noreferrer" className="flex items-center justify-center sm:justify-start gap-4 bg-[#1F2833] border border-[#8B9DAE]/30 hover:border-[#00FF41]/50 hover:bg-[#1F2833]/80 rounded-xl px-6 py-3 transition-all group shadow-lg">
              <svg className="w-8 h-8 text-white group-hover:text-[#00FF41] transition-colors" viewBox="0 0 24 24" fill="currentColor">
                <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13.03 6.64C13.78 5.75 14.28 4.5 14.15 3.25c-1.06.04-2.36.71-3.14 1.62-.7.81-1.3 2.09-1.14 3.32 1.18.09 2.41-.66 3.16-1.55z" />
              </svg>
              <div className="text-left">
                <div className="text-[10px] text-[#8B9DAE] uppercase tracking-wider">Download on the</div>
                <div className="text-lg font-semibold text-white">App Store</div>
              </div>
            </a>
            
            {/* Mock Play Store Button */}
            <a href="https://drive.google.com/uc?export=download&id=1eTr7YslapwDc2_UAvlMfO1RpadXEdSBk" target="_blank" rel="noopener noreferrer" className="flex items-center justify-center sm:justify-start gap-4 bg-[#1F2833] border border-[#8B9DAE]/30 hover:border-[#64FFDA]/50 hover:bg-[#1F2833]/80 rounded-xl px-6 py-3 transition-all group shadow-lg">
              <svg className="w-8 h-8 text-white group-hover:text-[#64FFDA] transition-colors" viewBox="0 0 24 24" fill="currentColor">
                <path d="M17.523 15.3414L3.626 23.3642C2.96 23.7485 2.128 23.2678 2.128 22.4988V1.5012C2.128 0.7322 2.96 0.2515 3.626 0.6358L17.523 8.6586C18.17 9.0321 18.17 9.9679 17.523 10.3414L14.73 11.95L17.523 15.3414ZM4.128 20.2188L13.119 15.0294L9.049 11.5L4.128 20.2188ZM18.775 11.0655L21.374 12.5655C22.04 12.95 22.04 13.91 21.374 14.2945L18.775 15.7945L15.65 12.43L18.775 11.0655ZM4.128 3.7812L9.049 12.5L13.119 8.9706L4.128 3.7812Z" />
              </svg>
              <div className="text-left">
                <div className="text-[10px] text-[#8B9DAE] uppercase tracking-wider">GET IT ON</div>
                <div className="text-lg font-semibold text-white">Google Play</div>
              </div>
            </a>
          </div>
        </div>
        
        {/* Abstract Mobile App Mockup */}
        <div className="relative w-80 h-[560px] border-[8px] border-[#1F2833] rounded-[48px] bg-[#0B0C10] shadow-[0_0_60px_rgba(0,255,65,0.15)] overflow-hidden shrink-0 hidden lg:block transform rotate-[-2deg] transition-transform hover:rotate-0 duration-500">
          {/* Notch */}
          <div className="absolute top-0 inset-x-0 h-6 bg-[#1F2833] rounded-b-3xl w-40 mx-auto z-20" />
          
          {/* Screen Content Mockup */}
          <div className="absolute inset-0 pt-14 pb-8 px-5 flex flex-col gap-5">
            <div className="flex justify-between items-center bg-[#1F2833]/50 p-3 rounded-2xl backdrop-blur-sm">
              <div className="w-10 h-10 rounded-full bg-gradient-to-tr from-[#00FF41] to-[#64FFDA] p-[2px]">
                <div className="w-full h-full bg-[#1F2833] rounded-full" />
              </div>
              <div className="w-24 h-3 rounded bg-[#00FF41]/30 animate-pulse" />
            </div>
            
            <div className="w-full h-40 rounded-2xl bg-gradient-to-br from-[#1F2833] to-[#0B0C10] border border-[#64FFDA]/30 p-5 flex flex-col justify-end shadow-inner relative overflow-hidden">
              <div className="absolute top-0 right-0 w-32 h-32 bg-[#64FFDA]/10 blur-3xl rounded-full" />
              <div className="w-20 h-2 bg-[#64FFDA] rounded mb-3" />
              <div className="w-40 h-2 bg-white/70 rounded mb-2" />
              <div className="w-24 h-2 bg-white/40 rounded" />
            </div>
            
            <div className="text-xs text-[#8B9DAE] uppercase tracking-widest mt-2 font-bold">Active Missions</div>
            
            <div className="w-full p-4 rounded-xl bg-[#1F2833] border border-[#00FF41]/40 flex items-center gap-4 relative overflow-hidden">
              <div className="absolute left-0 top-0 bottom-0 w-1 bg-[#00FF41]" />
              <div className="w-10 h-10 rounded-lg bg-[#00FF41]/20 flex items-center justify-center animate-pulse">
                <div className="w-4 h-4 bg-[#00FF41] rounded-full" />
              </div>
              <div className="flex-1">
                <div className="w-24 h-2 bg-white rounded mb-2" />
                <div className="w-16 h-2 bg-[#8B9DAE] rounded" />
              </div>
            </div>
            
            <div className="text-xs text-[#8B9DAE] uppercase tracking-widest mt-2 font-bold">Pending</div>
            
            <div className="w-full p-4 rounded-xl bg-[#1F2833] border border-[#8B9DAE]/10 flex items-center gap-4 opacity-70">
              <div className="w-10 h-10 rounded-lg bg-white/5 flex items-center justify-center">
                 <div className="w-4 h-4 bg-white/30 rounded-full" />
              </div>
              <div className="flex-1">
                <div className="w-20 h-2 bg-white/50 rounded mb-2" />
                <div className="w-16 h-2 bg-[#8B9DAE]/50 rounded" />
              </div>
            </div>
          </div>
          
          <div className="absolute bottom-5 left-1/2 -translate-x-1/2 w-1/3 h-1 bg-white/20 rounded-full" />
        </div>
      </section>

      {/* Footer */}
      <footer className="border-t border-[#1F2833] py-10 bg-[#0B0C10] relative z-20">
        <div className="max-w-7xl mx-auto px-6 text-center flex flex-col items-center gap-4">
          <div className="w-8 h-8 rounded bg-[#1F2833] border border-[#00FF41]/50 flex items-center justify-center mb-2 shadow-[0_0_10px_rgba(0,255,65,0.2)]">
            <Globe className="w-4 h-4 text-[#00FF41]" />
          </div>
          <p className="text-[#8B9DAE] text-xs uppercase tracking-widest">
            &copy; {new Date().getFullYear()} ResoRoute Command Center. All Access Logged.
          </p>
          <div className="w-16 h-[1px] bg-[#1F2833] my-2" />
          <p className="text-[#64FFDA] font-bold tracking-widest text-[10px] opacity-70">
            ENGINEERED BY: RAUNAK GUPTA | MUSKAN SHAIKH | ANANYA DHIMAN | TYRA JAVED
          </p>
        </div>
      </footer>
    </div>
  );
}
