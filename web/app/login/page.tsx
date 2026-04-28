'use client';
import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { auth } from '@/lib/firebase';
import { signInWithEmailAndPassword, signInWithPopup, GoogleAuthProvider } from 'firebase/auth';

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const router = useRouter();

  const handleEmailLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      await signInWithEmailAndPassword(auth, email, password);
      router.push('/dashboard');
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Login failed');
    }
  };

  const handleGoogleLogin = async () => {
    try {
      const provider = new GoogleAuthProvider();
      await signInWithPopup(auth, provider);
      router.push('/dashboard');
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Google login failed');
    }
  };

  return (
    <div className="flex-1 flex flex-col items-center justify-center relative overflow-hidden bg-[#0B0C10]">
      {/* Subtle animated grid background */}
      <div 
        className="absolute inset-0 z-0 opacity-20 pointer-events-none"
        style={{
          backgroundSize: '40px 40px',
          backgroundImage: 'linear-gradient(to right, #00FF41 1px, transparent 1px), linear-gradient(to bottom, #00FF41 1px, transparent 1px)'
        }}
      />
      
      <div className="z-10 bg-[#1F2833]/80 backdrop-blur-xl p-10 rounded-2xl w-full max-w-md border border-[#00FF41]/30 shadow-[0_0_40px_rgba(0,255,65,0.1)]">
        <div className="text-center mb-8">
          <h1 className="text-3xl font-bold text-[#00FF41] tracking-widest uppercase mb-2">ResoRoute</h1>
          <h2 className="text-[#64FFDA] font-mono text-sm tracking-widest">COMMAND CENTER</h2>
        </div>

        {error && <div className="mb-4 p-3 bg-red-500/20 text-[#FF2A2A] text-xs font-mono rounded border border-[#FF2A2A]/50">{error}</div>}

        <form onSubmit={handleEmailLogin} className="flex flex-col gap-4">
          <div>
            <input 
              type="email" 
              placeholder="OPERATIVE EMAIL" 
              className="w-full bg-[#0B0C10] border border-[#8B9DAE]/30 focus:border-[#64FFDA] focus:ring-1 focus:ring-[#64FFDA] rounded-lg px-4 py-3 text-white font-mono text-sm transition-all outline-none"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
          </div>
          <div>
            <input 
              type="password" 
              placeholder="ACCESS CODE" 
              className="w-full bg-[#0B0C10] border border-[#8B9DAE]/30 focus:border-[#64FFDA] focus:ring-1 focus:ring-[#64FFDA] rounded-lg px-4 py-3 text-white font-mono text-sm transition-all outline-none"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
          </div>
          <button 
            type="submit" 
            className="w-full mt-2 bg-[#00FF41] hover:bg-[#00FF41]/90 text-black font-bold py-3 rounded-lg font-mono tracking-wider transition-all hover:shadow-[0_0_15px_rgba(0,255,65,0.6)]"
          >
            ACCESS COMMAND CENTER
          </button>
        </form>

        <div className="mt-6 flex flex-col items-center gap-4">
          <div className="flex items-center gap-4 w-full">
            <div className="h-px bg-[#8B9DAE]/30 flex-1" />
            <span className="text-[#8B9DAE] text-xs font-mono">OR</span>
            <div className="h-px bg-[#8B9DAE]/30 flex-1" />
          </div>
          <button 
            onClick={handleGoogleLogin}
            className="w-full flex items-center justify-center gap-3 bg-white text-black font-semibold py-2.5 rounded-lg text-sm hover:bg-gray-100 transition-colors"
          >
            <svg className="w-5 h-5" viewBox="0 0 24 24">
              <path d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" fill="#4285F4"/>
              <path d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" fill="#34A853"/>
              <path d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z" fill="#FBBC05"/>
              <path d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z" fill="#EA4335"/>
            </svg>
            Sign in with Google
          </button>
        </div>

        <p className="mt-8 text-center text-[#8B9DAE] text-[10px] uppercase font-mono tracking-widest">
          Authorized Personnel Only
        </p>
      </div>
    </div>
  );
}
