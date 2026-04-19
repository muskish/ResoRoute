import { NextRequest, NextResponse } from 'next/server'
import nodemailer from 'nodemailer'
import jwt from 'jsonwebtoken'

const RESET_SECRET  = process.env.RESET_TOKEN_SECRET ?? 'resoroute-reset-secret'

function createTransporter() {
  return nodemailer.createTransport({
    host:   process.env.SMTP_HOST   ?? 'smtp.gmail.com',
    port:   Number(process.env.SMTP_PORT ?? 587),
    secure: false,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  })
}

export async function POST(req: NextRequest) {
  try {
    const { email } = await req.json()
    if (!email) {
      return NextResponse.json({ error: 'Email is required' }, { status: 400 })
    }

    // Ask FastAPI backend if user exists
    const backendUrl = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:8000'
    const checkRes = await fetch(`${backendUrl}/api/v1/auth/check-email`, {
      method:  'POST',
      headers: { 'Content-Type': 'application/json' },
      body:    JSON.stringify({ email }),
    })

    let volunteer_id = 'fake-id-prevent-enum'
    if (checkRes.ok) {
      const data = await checkRes.json()
      volunteer_id = data.volunteer_id
    }

    // Generate 6-digit OTP
    const otp = Math.floor(100000 + Math.random() * 900000).toString()

    // Sign a temporary token holding the OTP securely (expires in 15 mins)
    const token = jwt.sign(
      { volunteer_id, email, otp, purpose: 'otp_reset' },
      RESET_SECRET,
      { expiresIn: '15m' }
    )

    // Only actually send the email if the user is real
    if (checkRes.ok) {
      const transporter = createTransporter()
      await transporter.sendMail({
        from:    `"ResoRoute Ops" <${process.env.SMTP_USER}>`,
        to:      email,
        subject: 'ResoRoute — Password Reset OTP',
        html: `
          <div style="background:#0B0C10;color:#C5C6C7;font-family:monospace;padding:40px 20px;">
            <div style="max-width:400px;margin:0 auto;background:#1F2833;padding:32px;border-radius:12px;border:1px solid rgba(0,255,65,0.15);">
              <h2 style="color:#00FF41;margin:0 0 16px;">Password Reset</h2>
              <p>You requested a password reset. Here is your 6-digit confirmation code:</p>
              <div style="background:#0B0C10;border:1px dashed #64FFDA;padding:16px;text-align:center;font-size:32px;font-weight:bold;color:#00FF41;letter-spacing:8px;margin:24px 0;">
                ${otp}
              </div>
              <p style="font-size:12px;">This OTP will expire in 15 minutes. Do not share it with anyone.</p>
            </div>
          </div>
        `,
      })
    }

    // Return the secure token to the UI (so UI can send it back with user's OTP input)
    return NextResponse.json({ message: 'OTP sent', token })
  } catch (err) {
    console.error('[ForgotPassword]', err)
    return NextResponse.json({ error: 'Failed to process request' }, { status: 500 })
  }
}
