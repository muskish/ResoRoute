import { NextRequest, NextResponse } from 'next/server'
import jwt from 'jsonwebtoken'

const RESET_SECRET = process.env.RESET_TOKEN_SECRET ?? 'resoroute-reset-secret'

export async function POST(req: NextRequest) {
  try {
    const { token, otp, new_password } = await req.json()
    if (!token || !otp || !new_password) {
      return NextResponse.json({ error: 'Token, OTP, and new password are required' }, { status: 400 })
    }

    // Decode and verify token
    let payload: { volunteer_id: string; email: string; otp: string; purpose: string }
    try {
      payload = jwt.verify(token, RESET_SECRET) as typeof payload
    } catch {
      return NextResponse.json({ error: 'Session expired or invalid. Try again.' }, { status: 401 })
    }

    // Check purpose and OTP correctly
    if (payload.purpose !== 'otp_reset') {
      return NextResponse.json({ error: 'Invalid token structure' }, { status: 401 })
    }

    if (payload.otp !== otp.toString().trim()) {
      return NextResponse.json({ error: 'Incorrect OTP' }, { status: 401 })
    }

    // Catch the 'fake' id from our enumeration prevention
    if (payload.volunteer_id === 'fake-id-prevent-enum') {
      return NextResponse.json({ error: 'Incorrect OTP' }, { status: 401 }) // Keep error identical to enum
    }

    // Forward the real reset to the FastAPI backend
    const backendUrl = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:8000'
    const res = await fetch(`${backendUrl}/api/v1/auth/reset-password`, {
      method:  'POST',
      headers: { 'Content-Type': 'application/json' },
      body:    JSON.stringify({
        volunteer_id: payload.volunteer_id,
        new_password,
      }),
    })

    if (!res.ok) {
      const err = await res.json()
      return NextResponse.json({ error: err.detail ?? 'Backend reset failed' }, { status: 400 })
    }

    return NextResponse.json({ message: 'Password updated successfully' })
  } catch (err) {
    console.error('[ResetPasswordOTP]', err)
    return NextResponse.json({ error: 'Server error' }, { status: 500 })
  }
}
