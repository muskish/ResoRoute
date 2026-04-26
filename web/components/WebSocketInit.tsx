'use client'
import { useEffect } from 'react'
import { useResoRouteStore } from '@/store/useResoRouteStore'
import { useDashboardWebSocket } from '@/hooks/useDashboardWebSocket'

export function WebSocketInit() {
  const setVolunteers = useResoRouteStore((s) => s.setVolunteers)
  const setTasks      = useResoRouteStore((s) => s.setTasks)

  useEffect(() => {
    const token = typeof window !== 'undefined' ? localStorage.getItem('token') : null
    const base  = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:8000'

    const headers: Record<string, string> = token
      ? { Authorization: `Bearer ${token}` }
      : {}

    const load = async () => {
      try {
        const [vRes, tRes] = await Promise.all([
          fetch(`${base}/api/v1/volunteers`, { headers }),
          fetch(`${base}/api/v1/tasks`,      { headers }),
        ])
        if (vRes.ok) {
          const vData = await vRes.json()
          if (vData.length > 0) setVolunteers(vData)
        }
        if (tRes.ok) {
          const tData = await tRes.json()
          if (tData.length > 0) setTasks(tData)
        }
      } catch {
        // Backend not running yet — expected during frontend-only dev
        console.warn('[WebSocketInit] Backend unreachable — skipping initial data load')
      }
    }

    load()
  }, [setVolunteers, setTasks])

  useDashboardWebSocket()
  return null
}
