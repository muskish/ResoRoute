'use client'
import { useState } from 'react'
import Link from 'next/link'

export default function ForgotPasswordOTPPage() {
  const [step, setStep]         = useState<1 | 2>(1)
  const [email, setEmail]       = useState('')
  const [token, setToken]       = useState('')
  
  const [otp, setOtp]           = useState('')
  const [password, setPassword] = useState('')
  const [confirm, setConfirm]   = useState('')

  const [loading, setLoading]   = useState(false)
  const [error, setError]       = useState('')
  const [done, setDone]         = useState(false)

  // Step 1: Request OTP
  async function handleSendOTP(e: React.FormEvent) {
    e.preventDefault()
    setLoading(true); setError('')
    try {
      const res = await fetch('/api/auth/forgot-password', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email }),
      })
      const data = await res.json()
      if (!res.ok) { setError(data.error); return }
      
      setToken(data.token)
      setStep(2) // Move to OTP screen
    } catch {
      setError('Network error. Please try again.')
    } finally {
      setLoading(false)
    }
  }

  // Step 2: Verify OTP and Reset
  async function handleReset(e: React.FormEvent) {
    e.preventDefault()
    if (password !== confirm) { setError("Passwords don't match"); return }
    if (password.length < 8)  { setError("Password must be at least 8 characters"); return }

    setLoading(true); setError('')
    try {
      const res = await fetch('/api/auth/reset-password', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token, otp, new_password: password }),
      })
      const data = await res.json()
      if (!res.ok) { setError(data.error); return }
      
      setDone(true) // Success!
    } catch {
      setError('Network error. Please try again.')
    } finally {
      setLoading(false)
    }
  }

  return (
    <main style={styles.root}>
      <div style={styles.card}>
        <p style={{ ...styles.logoLine, color: '#00FF41' }}>RESO</p>
        <p style={{ ...styles.logoLine, color: '#64FFDA', marginBottom: 4 }}>ROUTE</p>
        
        {done ? (
          <div style={styles.successBox}>
            <span style={{ fontSize: 28 }}>✅</span>
            <p style={styles.successText}>Password updated successfully!</p>
            <Link href="/" style={styles.link}>Sign in →</Link>
          </div>
        ) : step === 1 ? (
          <>
            <p style={styles.subtitle}>Forgot Password</p>
            <form onSubmit={handleSendOTP} style={styles.form}>
              <label style={styles.label}>Email Address</label>
              <input
                type="email"
                value={email}
                onChange={e => setEmail(e.target.value)}
                required
                placeholder="you@example.com"
                style={styles.input}
              />
              {error && <p style={styles.error}>⚠ {error}</p>}
              <button type="submit" disabled={loading} style={styles.btn}>
                {loading ? 'Sending Code…' : 'SEND OTP CODE'}
              </button>
            </form>
          </>
        ) : (
          <>
            <p style={styles.subtitle}>Enter OTP & New Password</p>
            <p style={{ color: '#C5C6C7', fontSize: 11, marginBottom: 16 }}>
              We sent a 6-digit code to <strong>{email}</strong>. It expires in 15 minutes.
            </p>
            <form onSubmit={handleReset} style={styles.form}>
              <label style={styles.label}>6-Digit OTP</label>
              <input
                type="text"
                value={otp}
                onChange={e => setOtp(e.target.value)}
                required
                maxLength={6}
                placeholder="123456"
                style={{ ...styles.input, fontSize: 20, textAlign: 'center', letterSpacing: 8 }}
              />

              <label style={styles.label}>New Password</label>
              <input
                type="password"
                value={password}
                onChange={e => setPassword(e.target.value)}
                required
                minLength={8}
                placeholder="Min. 8 characters"
                style={styles.input}
              />

              <label style={styles.label}>Confirm Password</label>
              <input
                type="password"
                value={confirm}
                onChange={e => setConfirm(e.target.value)}
                required
                placeholder="Repeat password"
                style={styles.input}
              />

              {error && <p style={styles.error}>⚠ {error}</p>}
              <button type="submit" disabled={loading} style={styles.btn}>
                {loading ? 'Verifying…' : 'UPDATE PASSWORD'}
              </button>
            </form>
          </>
        )}

        {!done && (
          <Link href="/" style={styles.backLink}>← Back to sign in</Link>
        )}
      </div>
    </main>
  )
}

const styles: Record<string, React.CSSProperties> = {
  root: {
    minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center',
    background: '#0B0C10', fontFamily: 'monospace', padding: 16,
  },
  card: {
    width: '100%', maxWidth: 400, background: '#1F2833',
    border: '1px solid rgba(0,255,65,0.15)', borderRadius: 14, padding: '36px 32px',
  },
  logoLine: { margin: 0, fontSize: 32, fontWeight: 900, letterSpacing: 6, lineHeight: 1 },
  subtitle: { color: 'rgba(197,198,199,0.5)', fontSize: 12, letterSpacing: 2, marginTop: 6, marginBottom: 24 },
  form: { display: 'flex', flexDirection: 'column', gap: 12 },
  label: { color: '#C5C6C7', fontSize: 11, letterSpacing: 1.5 },
  input: {
    background: '#0B0C10', border: '1px solid rgba(0,255,65,0.2)',
    borderRadius: 8, padding: '12px 14px', color: '#fff', fontSize: 14,
    fontFamily: 'monospace', outline: 'none',
  },
  error: { color: '#FF2A2A', fontSize: 12, margin: 0 },
  btn: {
    marginTop: 8, padding: 14, background: '#00FF41', color: '#0B0C10',
    border: 'none', borderRadius: 8, fontWeight: 700, fontSize: 13,
    letterSpacing: 2, fontFamily: 'monospace', cursor: 'pointer',
  },
  successBox: { textAlign: 'center', padding: '24px 0', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 12 },
  successText: { color: '#C5C6C7', fontSize: 13, lineHeight: 1.7, textAlign: 'center' },
  backLink: { display: 'block', marginTop: 24, textAlign: 'center', color: 'rgba(100,255,218,0.6)', fontSize: 12, textDecoration: 'none', letterSpacing: 1 },
  link: { color: 'rgba(100,255,218,0.7)', fontSize: 14, letterSpacing: 1, textDecoration: 'none' },
}
