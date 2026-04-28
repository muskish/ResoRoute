'use client';
import { useEffect, useState } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import Link from 'next/link';
import { auth } from '@/lib/firebase';
import { onAuthStateChanged, User } from 'firebase/auth';
import { LayoutDashboard, Users, CheckSquare, LogOut } from 'lucide-react';

export default function AppLayout({ children }: { children: React.ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, (currentUser) => {
      // Temporarily bypass auth for demo
      setUser({ uid: 'demo-user', email: 'admin@resoroute.local' } as User);
      setLoading(false);
    });
    return () => unsubscribe();
  }, [pathname, router]);

  if (loading) return <div className="h-screen w-screen flex items-center justify-center bg-[#0B0C10] text-[#64FFDA] font-mono">INITIALIZING...</div>;

  if (pathname === '/login') {
    return <div className="h-screen w-screen flex flex-col">{children}</div>;
  }

  if (pathname === '/') {
    return <div className="min-h-screen w-screen flex flex-col overflow-x-hidden">{children}</div>;
  }

  if (!user) return null; // Wait for redirect to happen

  return (
    <div className="h-screen w-screen flex bg-[#0B0C10] text-white overflow-hidden">
      <aside className="w-64 bg-[#1F2833]/80 backdrop-blur-md border-r border-[#00FF41]/20 flex flex-col pt-6">
        <div className="px-6 mb-8">
          <h1 className="text-[#00FF41] font-bold text-2xl tracking-widest uppercase">ResoRoute</h1>
          <p className="text-[#8B9DAE] text-xs font-mono mt-1">Command Center</p>
        </div>
        <nav className="flex-1 flex flex-col gap-2 px-4">
          <NavLink href="/dashboard" icon={<LayoutDashboard size={18} />} label="Dashboard" active={pathname === '/dashboard'} />
          <NavLink href="/tasks" icon={<CheckSquare size={18} />} label="Task Queue" active={pathname === '/tasks'} />
          <NavLink href="/volunteers" icon={<Users size={18} />} label="Volunteer Roster" active={pathname === '/volunteers'} />
        </nav>
        <div className="p-4 border-t border-[#00FF41]/20 flex flex-col gap-4">
          <div className="flex items-center gap-3 px-2">
            <div className="w-10 h-10 rounded-full bg-[#00FF41]/10 border border-[#00FF41]/30 flex items-center justify-center shrink-0">
              <span className="text-[#00FF41] font-bold text-lg">A</span>
            </div>
            <div className="flex flex-col overflow-hidden">
              <span className="text-white text-sm font-semibold truncate" title={user.email || 'admin@resoroute.local'}>
                {user.email || 'admin@resoroute.local'}
              </span>
              <span className="text-[#64FFDA] text-[10px] uppercase tracking-widest font-mono mt-0.5">System Admin</span>
            </div>
          </div>
          <button
            onClick={() => auth.signOut()}
            className="flex items-center gap-3 w-full px-4 py-2 text-[#8B9DAE] hover:text-[#FF2A2A] transition-colors rounded-lg text-sm font-mono hover:bg-[#FF2A2A]/10"
          >
            <LogOut size={18} /> SIGN OUT
          </button>
        </div>
      </aside>
      <main className="flex-1 overflow-auto relative">
        {children}
      </main>
    </div>
  );
}

function NavLink({ href, icon, label, active }: { href: string, icon: React.ReactNode, label: string, active: boolean }) {
  return (
    <Link
      href={href}
      className={`flex items-center gap-3 px-4 py-3 rounded-lg text-sm font-mono transition-all ${active
          ? 'bg-[#64FFDA]/10 text-[#64FFDA] shadow-[inset_2px_0_0_#64FFDA]'
          : 'text-[#8B9DAE] hover:bg-white/5 hover:text-white'
        }`}
    >
      {icon}
      {label}
    </Link>
  );
}
