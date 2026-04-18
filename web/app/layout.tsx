import type { Metadata } from 'next'
import './globals.css'

export const metadata: Metadata = {
  title: 'ResoRoute — Crisis Command Center',
  description: 'AI-powered real-time volunteer dispatch and resource coordination platform.',
}

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  )
}
