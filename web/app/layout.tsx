import type { Metadata } from 'next'
import './globals.css'
import AppLayout from '@/components/AppLayout'

export const metadata: Metadata = {
  title: 'ResoRoute — Crisis Command Center',
  description: 'AI-powered real-time volunteer dispatch and resource coordination platform.',
}

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>
        <AppLayout>{children}</AppLayout>
      </body>
    </html>
  )
}
