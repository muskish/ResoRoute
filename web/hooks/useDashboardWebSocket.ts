'use client'
import { useEffect, useRef } from 'react'
import { useResoRouteStore } from '@/store/useResoRouteStore'

export function useDashboardWebSocket() {
  const { updateVolunteer, updateTask, addAILog, setWsConnected } = useResoRouteStore()
  const retryDelay = useRef(1000)

  useEffect(() => {
    let ws: WebSocket
    let destroyed = false

    const connect = () => {
      ws = new WebSocket(
        (process.env.NEXT_PUBLIC_WS_URL ?? 'ws://localhost:8000') + '/api/v1/ws/dashboard'
      )

      ws.onopen = () => {
        console.log('[WS] Dashboard connected')
        retryDelay.current = 1000  // Reset backoff
        setWsConnected(true)
      }

      ws.onmessage = (event) => {
        const payload = JSON.parse(event.data)
        switch (payload.event) {
          case 'volunteer_moved':
            updateVolunteer(payload.data)
            break
          case 'task_status_changed':
            updateTask(payload.data)
            break
          case 'ai_dispatch_complete':
            addAILog({
              id: crypto.randomUUID(),
              timestamp: new Date().toLocaleTimeString(),
              message: payload.data.ai_reasoning_log,
              task_id: payload.data.task_id,
              volunteer_id: payload.data.volunteer_id,
              status: 'pending',
            })
            updateTask({ id: payload.data.task_id, status: 'dispatched' })
            break
        }
      }

      ws.onerror = () => {
        console.warn('[WS] Connection error')
        setWsConnected(false)
      }

      ws.onclose = () => {
        setWsConnected(false)
        if (destroyed) return
        const delay = Math.min(retryDelay.current, 30_000)
        retryDelay.current = delay * 2
        console.log(`[WS] Reconnecting in ${delay}ms…`)
        setTimeout(connect, delay)
      }
    }

    connect()
    return () => {
      destroyed = true
      ws?.close()
    }
  }, []) // eslint-disable-line react-hooks/exhaustive-deps
}
