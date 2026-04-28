import Link from 'next/link';

export default function LandingPage() {
  return (
    <div className="relative min-h-screen bg-[#0B0C10] text-white overflow-x-hidden overflow-y-auto font-mono">
      {/* Background Grid & Glows */}
      <div 
        className="absolute inset-0 z-0 opacity-10 pointer-events-none"
        style={{
          backgroundSize: '40px 40px',
          backgroundImage: 'linear-gradient(to right, #00FF41 1px, transparent 1px), linear-gradient(to bottom, #00FF41 1px, transparent 1px)'
        }}
      />
      <div className="absolute top-[-20%] left-[-10%] w-[50%] h-[50%] bg-[#00FF41]/20 blur-[150px] rounded-full pointer-events-none" />
      <div className="absolute bottom-[-20%] right-[-10%] w-[50%] h-[50%] bg-[#64FFDA]/20 blur-[150px] rounded-full pointer-events-none" />

      {/* Navbar */}
      <nav className="relative z-20 flex items-center justify-between px-8 py-6 max-w-7xl mx-auto">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded bg-[#1F2833] border border-[#00FF41]/50 flex items-center justify-center shadow-[0_0_15px_rgba(0,255,65,0.2)]">
            <svg className="w-6 h-6 text-[#00FF41]" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 20l-5.447-2.724A1 1 0 013 16.382V5.618a1 1 0 011.447-.894L9 7m0 13l6-3m-6 3V7m6 10l4.553 2.276A1 1 0 0021 18.382V7.618a1 1 0 00-.553-.894L15 4m0 13V4m0 0L9 7" />
            </svg>
          </div>
          <span className="text-2xl font-bold text-[#00FF41] tracking-widest uppercase">ResoRoute</span>
        </div>
        <div className="flex items-center gap-6">
          <a href="#download" className="text-[#8B9DAE] hover:text-[#64FFDA] transition-colors text-sm tracking-widest hidden md:block">
            VOLUNTEER APP
          </a>
          <Link 
            href="/login" 
            className="px-6 py-2 rounded border border-[#00FF41] text-[#00FF41] hover:bg-[#00FF41] hover:text-black transition-all text-sm tracking-widest font-bold shadow-[0_0_10px_rgba(0,255,65,0.2)] hover:shadow-[0_0_20px_rgba(0,255,65,0.6)]"
          >
            ADMIN LOGIN
          </Link>
        </div>
      </nav>

      {/* Hero Section */}
      <main className="relative z-10 flex flex-col items-center justify-center pt-32 pb-20 px-4 text-center max-w-5xl mx-auto">
        <div className="inline-block px-4 py-1.5 mb-8 rounded-full border border-[#64FFDA]/30 bg-[#64FFDA]/10 backdrop-blur-sm text-[#64FFDA] text-xs tracking-widest uppercase shadow-[0_0_15px_rgba(100,255,218,0.1)]">
          System Status: Online & Active
        </div>
        
        <h1 className="text-5xl md:text-7xl font-black mb-6 tracking-tight">
          <span className="text-white">INTELLIGENT </span>
          <span className="text-transparent bg-clip-text bg-gradient-to-r from-[#00FF41] to-[#64FFDA]">
            DISPATCH
          </span>
          <br className="hidden md:block" />
          <span className="text-white"> & COORDINATION</span>
        </h1>
        
        <p className="text-[#8B9DAE] text-lg md:text-xl max-w-2xl mb-12 leading-relaxed">
          ResoRoute empowers disaster response teams with AI-driven task allocation, real-time map tracking, and seamless communication between command centers and on-ground volunteers.
        </p>

        <div className="flex flex-col sm:flex-row gap-6 w-full justify-center">
          <a 
            href="#download"
            className="px-8 py-4 bg-[#00FF41] text-black font-bold text-lg rounded hover:bg-[#00FF41]/90 transition-all tracking-wider shadow-[0_0_20px_rgba(0,255,65,0.4)] flex items-center justify-center gap-3"
          >
            <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4" /></svg>
            GET VOLUNTEER APP
          </a>
          <Link 
            href="/login"
            className="px-8 py-4 bg-[#1F2833] border border-[#8B9DAE]/30 text-white font-bold text-lg rounded hover:border-[#64FFDA] transition-all tracking-wider flex items-center justify-center gap-3 group"
          >
            COMMAND CENTER
            <svg className="w-5 h-5 group-hover:translate-x-1 transition-transform" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M14 5l7 7m0 0l-7 7m7-7H3" /></svg>
          </Link>
        </div>
      </main>

      {/* Features Showcase */}
      <section className="relative z-10 py-20 px-8 border-y border-[#1F2833]/50 bg-[#0B0C10]/80 backdrop-blur-md">
        <div className="max-w-7xl mx-auto grid grid-cols-1 md:grid-cols-3 gap-8">
          <div className="p-8 rounded-xl bg-[#1F2833]/40 border border-[#8B9DAE]/20 hover:border-[#00FF41]/50 transition-colors">
            <div className="w-12 h-12 bg-[#00FF41]/10 rounded flex items-center justify-center mb-6">
              <svg className="w-6 h-6 text-[#00FF41]" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M13 10V3L4 14h7v7l9-11h-7z" /></svg>
            </div>
            <h3 className="text-xl font-bold mb-3 text-white">AI Task Dispatch</h3>
            <p className="text-[#8B9DAE] text-sm leading-relaxed">
              Automatically assign emergency tasks to the most suitable volunteers based on location, skills, and current load.
            </p>
          </div>
          <div className="p-8 rounded-xl bg-[#1F2833]/40 border border-[#8B9DAE]/20 hover:border-[#64FFDA]/50 transition-colors">
            <div className="w-12 h-12 bg-[#64FFDA]/10 rounded flex items-center justify-center mb-6">
              <svg className="w-6 h-6 text-[#64FFDA]" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 20l-5.447-2.724A1 1 0 013 16.382V5.618a1 1 0 011.447-.894L9 7m0 13l6-3m-6 3V7m6 10l4.553 2.276A1 1 0 0021 18.382V7.618a1 1 0 00-.553-.894L15 4m0 13V4m0 0L9 7" /></svg>
            </div>
            <h3 className="text-xl font-bold mb-3 text-white">Live Tracking</h3>
            <p className="text-[#8B9DAE] text-sm leading-relaxed">
              Monitor volunteer movements and task statuses in real-time on the command center interactive map.
            </p>
          </div>
          <div className="p-8 rounded-xl bg-[#1F2833]/40 border border-[#8B9DAE]/20 hover:border-[#00FF41]/50 transition-colors">
            <div className="w-12 h-12 bg-[#00FF41]/10 rounded flex items-center justify-center mb-6">
              <svg className="w-6 h-6 text-[#00FF41]" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 8h2a2 2 0 012 2v6a2 2 0 01-2 2h-2v4l-4-4H9a1.994 1.994 0 01-1.414-.586m0 0L11 14h4a2 2 0 002-2V6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2v4l.586-.586z" /></svg>
            </div>
            <h3 className="text-xl font-bold mb-3 text-white">Instant Comms</h3>
            <p className="text-[#8B9DAE] text-sm leading-relaxed">
              Bi-directional activity feed ensures everyone stays in the loop during critical operations.
            </p>
          </div>
        </div>
      </section>

      {/* App Download Section */}
      <section id="download" className="relative z-10 py-32 px-8 max-w-6xl mx-auto flex flex-col md:flex-row items-center justify-between gap-16">
        <div className="flex-1">
          <div className="text-[#64FFDA] text-sm font-bold tracking-widest uppercase mb-4">For Volunteers</div>
          <h2 className="text-4xl md:text-5xl font-black mb-6">
            Join The <span className="text-transparent bg-clip-text bg-gradient-to-r from-[#00FF41] to-[#64FFDA]">Network</span>
          </h2>
          <p className="text-[#8B9DAE] text-lg mb-8 max-w-lg">
            Download the ResoRoute mobile app to receive immediate task assignments, navigate to crisis zones, and update mission statuses on the fly. Your help is just a tap away.
          </p>
          
          <div className="flex flex-col sm:flex-row gap-4">
            {/* Mock App Store Button */}
            <button className="flex items-center gap-4 bg-[#1F2833] border border-[#8B9DAE]/30 hover:border-white rounded-lg px-6 py-3 transition-colors group">
              <svg className="w-8 h-8 text-white" viewBox="0 0 24 24" fill="currentColor">
                <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13.03 6.64C13.78 5.75 14.28 4.5 14.15 3.25c-1.06.04-2.36.71-3.14 1.62-.7.81-1.3 2.09-1.14 3.32 1.18.09 2.41-.66 3.16-1.55z" />
              </svg>
              <div className="text-left">
                <div className="text-[10px] text-[#8B9DAE] uppercase tracking-wider">Download on the</div>
                <div className="text-xl font-semibold text-white">App Store</div>
              </div>
            </button>
            
            {/* Mock Play Store Button */}
            <button className="flex items-center gap-4 bg-[#1F2833] border border-[#8B9DAE]/30 hover:border-white rounded-lg px-6 py-3 transition-colors group">
              <svg className="w-8 h-8 text-white" viewBox="0 0 24 24" fill="currentColor">
                <path d="M17.523 15.3414L3.626 23.3642C2.96 23.7485 2.128 23.2678 2.128 22.4988V1.5012C2.128 0.7322 2.96 0.2515 3.626 0.6358L17.523 8.6586C18.17 9.0321 18.17 9.9679 17.523 10.3414L14.73 11.95L17.523 15.3414ZM4.128 20.2188L13.119 15.0294L9.049 11.5L4.128 20.2188ZM18.775 11.0655L21.374 12.5655C22.04 12.95 22.04 13.91 21.374 14.2945L18.775 15.7945L15.65 12.43L18.775 11.0655ZM4.128 3.7812L9.049 12.5L13.119 8.9706L4.128 3.7812Z" />
              </svg>
              <div className="text-left">
                <div className="text-[10px] text-[#8B9DAE] uppercase tracking-wider">GET IT ON</div>
                <div className="text-xl font-semibold text-white">Google Play</div>
              </div>
            </button>
          </div>
        </div>
        
        {/* Abstract Mobile App Mockup */}
        <div className="relative w-72 h-[500px] border-[6px] border-[#1F2833] rounded-[40px] bg-[#0B0C10] shadow-[0_0_50px_rgba(0,255,65,0.2)] overflow-hidden shrink-0 hidden md:block">
          {/* Notch */}
          <div className="absolute top-0 inset-x-0 h-6 bg-[#1F2833] rounded-b-3xl w-40 mx-auto z-20" />
          
          {/* Screen Content Mockup */}
          <div className="absolute inset-0 pt-12 pb-8 px-4 flex flex-col gap-4">
            <div className="flex justify-between items-center">
              <div className="w-10 h-10 rounded-full bg-[#1F2833]" />
              <div className="w-20 h-3 rounded bg-[#00FF41]/20" />
            </div>
            <div className="w-full h-32 rounded-xl bg-gradient-to-br from-[#1F2833] to-[#0B0C10] border border-[#64FFDA]/30 p-4 flex flex-col justify-end">
              <div className="w-16 h-2 bg-[#64FFDA] rounded mb-2" />
              <div className="w-32 h-2 bg-white/50 rounded" />
            </div>
            <div className="text-xs text-[#8B9DAE] uppercase tracking-widest mt-2">Active Tasks</div>
            <div className="w-full h-20 rounded-xl bg-[#1F2833] border border-[#00FF41]/30 flex items-center px-4 gap-4">
              <div className="w-8 h-8 rounded bg-[#00FF41]/20" />
              <div className="flex-1">
                <div className="w-24 h-2 bg-white/80 rounded mb-2" />
                <div className="w-16 h-2 bg-[#8B9DAE] rounded" />
              </div>
            </div>
            <div className="w-full h-20 rounded-xl bg-[#1F2833] border border-[#8B9DAE]/10 flex items-center px-4 gap-4">
              <div className="w-8 h-8 rounded bg-white/5" />
              <div className="flex-1">
                <div className="w-20 h-2 bg-white/30 rounded mb-2" />
                <div className="w-16 h-2 bg-[#8B9DAE]/50 rounded" />
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* Footer */}
      <footer className="border-t border-[#1F2833] py-8 text-center text-[#8B9DAE] text-xs uppercase tracking-widest flex flex-col gap-2">
        <p>&copy; {new Date().getFullYear()} ResoRoute Command Center. All Access Logged.</p>
        <p className="text-[#64FFDA] mt-2 font-bold tracking-widest text-[10px]">
          TEAM: RAUNAK GUPTA | MUSKAN SHAIKH | ANANYA DHIMAN | TYRA JAVED
        </p>
      </footer>
    </div>
  );
}
