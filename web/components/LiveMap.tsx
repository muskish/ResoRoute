'use client'
import { useEffect, useRef, useState } from 'react'
import { Loader } from '@googlemaps/js-api-loader'
import { useResoRouteStore } from '@/store/useResoRouteStore'

const API_KEY = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY ?? ''

// ── Map placeholder (no API key configured) ───────────────
function MapPlaceholder() {
  return (
    <div
      style={{
        width: '100vw',
        height: '100vh',
        background: 'radial-gradient(ellipse at center, #0d1821 0%, #0B0C10 70%)',
        backgroundImage: `
          linear-gradient(rgba(0,255,65,0.04) 1px, transparent 1px),
          linear-gradient(90deg, rgba(0,255,65,0.04) 1px, transparent 1px)
        `,
        backgroundSize: '48px 48px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 16 }}>
        <div style={{ position: 'relative', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div style={{ width: 16, height: 16, borderRadius: '50%', background: '#00FF41', zIndex: 1 }} />
          <div style={{
            position: 'absolute', width: 16, height: 16, borderRadius: '50%',
            background: '#00FF41', opacity: 0.3,
            animation: 'ping 1.5s cubic-bezier(0,0,0.2,1) infinite',
          }} />
        </div>
        <p style={{ fontFamily: 'monospace', color: 'rgba(0,255,65,0.4)', fontSize: 11, letterSpacing: 3, textTransform: 'uppercase' }}>
          Map — set NEXT_PUBLIC_GOOGLE_MAPS_API_KEY in .env.local
        </p>
      </div>
    </div>
  )
}

// ── Marker color SVGs ──────────────────────────────────────
const markerSVG = (color: string) =>
  `data:image/svg+xml;charset=UTF-8,${encodeURIComponent(
    `<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16">
      <circle cx="8" cy="8" r="7" fill="${color}" stroke="#0B0C10" stroke-width="2"/>
    </svg>`
  )}`

const COLORS: Record<string, string> = {
  available: '#00FF41',
  en_route:  '#FFD700',
  busy:      '#64FFDA',
  offline:   '#555555',
  critical:  '#FF2A2A',
  low:       '#64FFDA',
}

// Dark map style — matches #0B0C10 palette
const DARK_STYLE: google.maps.MapTypeStyle[] = [
  { elementType: 'geometry',            stylers: [{ color: '#0B0C10' }] },
  { elementType: 'labels.text.fill',    stylers: [{ color: '#64FFDA' }] },
  { elementType: 'labels.text.stroke',  stylers: [{ color: '#0B0C10' }] },
  { featureType: 'road', elementType: 'geometry',        stylers: [{ color: '#1F2833' }] },
  { featureType: 'road', elementType: 'geometry.stroke', stylers: [{ color: '#212a37' }] },
  { featureType: 'water', elementType: 'geometry',       stylers: [{ color: '#0B1929' }] },
  { featureType: 'poi',     stylers: [{ visibility: 'off' }] },
  { featureType: 'transit', stylers: [{ visibility: 'off' }] },
]

export function LiveMap() {
  // Render placeholder when no key is set
  if (!API_KEY) return <MapPlaceholder />

  return <LiveMapWithKey />
}

function LiveMapWithKey() {
  const mapRef   = useRef<HTMLDivElement>(null)
  const mapObj   = useRef<google.maps.Map | null>(null)
  const vMarkers = useRef<Map<string, google.maps.Marker>>(new Map())
  const tMarkers = useRef<Map<string, google.maps.Marker>>(new Map())
  const infoWindowRef = useRef<google.maps.InfoWindow | null>(null)

  const { volunteers, tasks } = useResoRouteStore()

  const [overridePrompt, setOverridePrompt] = useState<{volunteerId: string, volunteerName: string, taskId: string, taskTitle: string} | null>(null)
  const [isOverriding, setIsOverriding] = useState(false)
  const [mapLoaded, setMapLoaded] = useState(false)

  // ── Init map once ──────────────────────────────────────────
  useEffect(() => {
    if (!mapRef.current || mapObj.current) return
    const loader = new Loader({
      apiKey: API_KEY,
      version: 'weekly',
      libraries: ['geometry'],
    })
    loader.load().then(() => {
      mapObj.current = new google.maps.Map(mapRef.current!, {
        center: { lat: 19.0760, lng: 72.8777 },
        zoom: 13,
        styles: DARK_STYLE,
        disableDefaultUI: true,
        zoomControl: true,
      })
      infoWindowRef.current = new google.maps.InfoWindow({ disableAutoPan: true })
      setMapLoaded(true)
    })
  }, [])

  // ── Sync volunteer markers ─────────────────────────────────
  useEffect(() => {
    if (!mapObj.current) return
    volunteers.forEach((v) => {
      const pos  = { lat: v.lat, lng: v.lng }
      const icon = { url: markerSVG(COLORS[v.status] ?? '#555'), scaledSize: new google.maps.Size(16, 16) }
      if (vMarkers.current.has(v.id)) {
        const m = vMarkers.current.get(v.id)!
        m.setPosition(pos)
        m.setIcon(icon)
      } else {
        const marker = new google.maps.Marker({ position: pos, map: mapObj.current!, icon, draggable: true })
        
        marker.addListener('mouseover', () => {
          infoWindowRef.current?.setContent(`
            <div style="font-family: monospace; color: #fff; width: max-content; padding: 2px;">
              <div style="color: #00FF41; font-weight: bold; font-size: 14px; margin-bottom: 4px;">${v.name}</div>
              <div style="font-size: 11px; color: #8B9DAE;">STATUS: <span style="color: ${COLORS[v.status] ?? '#fff'}">${v.status.toUpperCase()}</span></div>
              <div style="font-size: 11px; color: #8B9DAE;">BATTERY: <span style="color: #fff">${v.battery_level}%</span></div>
              <div style="font-size: 11px; color: #8B9DAE; margin-top: 4px;">SKILLS: ${v.skills.join(', ')}</div>
            </div>
          `);
          infoWindowRef.current?.open(mapObj.current, marker);
        });
        marker.addListener('mouseout', () => {
          infoWindowRef.current?.close();
        });

        marker.addListener('dragend', () => {
          const dropPos = marker.getPosition()!
          tasks.forEach((task) => {
            const taskPos = new google.maps.LatLng(task.lat, task.lng)
            const dist = google.maps.geometry.spherical.computeDistanceBetween(dropPos, taskPos)
            if (dist < 100) {
              setOverridePrompt({ volunteerId: v.id, volunteerName: v.name, taskId: task.id, taskTitle: task.title })
            }
          })
        })
        vMarkers.current.set(v.id, marker)
      }
    })
  }, [volunteers, tasks, mapLoaded])

  // ── Sync task markers ──────────────────────────────────────
  useEffect(() => {
    if (!mapObj.current) return
    tasks.forEach((t) => {
      if (t.status === 'completed') {
        tMarkers.current.get(t.id)?.setMap(null)
        tMarkers.current.delete(t.id)
        return
      }
      const pos   = { lat: t.lat, lng: t.lng }
      const color = t.priority === 'critical' ? COLORS.critical : COLORS.low
      const icon  = { url: markerSVG(color), scaledSize: new google.maps.Size(20, 20) }
      if (!tMarkers.current.has(t.id)) {
        const marker = new google.maps.Marker({ position: pos, map: mapObj.current!, icon })
        
        marker.addListener('mouseover', () => {
          infoWindowRef.current?.setContent(`
            <div style="font-family: monospace; color: #fff; max-width: 200px; padding: 2px;">
              <div style="color: ${color}; font-weight: bold; font-size: 12px; margin-bottom: 4px;">[${t.priority.toUpperCase()}] TASK</div>
              <div style="font-size: 12px; color: #fff; line-height: 1.4; white-space: pre-wrap;">${t.title}</div>
              <div style="font-size: 10px; color: #8B9DAE; margin-top: 6px;">STATUS: <span style="color: #64FFDA">${t.status.toUpperCase()}</span></div>
            </div>
          `);
          infoWindowRef.current?.open(mapObj.current, marker);
        });
        marker.addListener('mouseout', () => {
          infoWindowRef.current?.close();
        });
        
        tMarkers.current.set(t.id, marker)
      } else {
        const m = tMarkers.current.get(t.id)!
        m.setPosition(pos)
        m.setIcon(icon)
      }
    })
  }, [tasks, mapLoaded])

  const confirmOverride = async () => {
    if (!overridePrompt) return
    setIsOverriding(true)
    try {
      const res = await fetch(`${process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:8000'}/api/v1/tasks/${overridePrompt.taskId}/override`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${localStorage.getItem('token')}`,
        },
        body: JSON.stringify({ volunteer_id: overridePrompt.volunteerId }),
      })
      if (!res.ok) throw new Error('Override failed')
      // TODO: need toast notification later
    } catch (e) {
      console.error('Failed to override AI assignment:', e)
      // TODO: need toast notification later
    } finally {
      setIsOverriding(false)
      setOverridePrompt(null)
    }
  }

  return (
    <>
      <div ref={mapRef} style={{ width: '100vw', height: '100vh' }} />
      
      {overridePrompt && (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm pointer-events-auto">
          <div className="glass-panel max-w-sm w-full p-6 flex flex-col gap-4">
            <h3 className="text-white text-lg font-semibold leading-tight">Override AI Assignment?</h3>
            <p className="text-white/70 text-sm">
              Are you sure you want to manually assign <strong>{overridePrompt.volunteerName}</strong> to <strong>{overridePrompt.taskTitle}</strong>?
            </p>
            <div className="flex gap-3 justify-end mt-2">
              <button
                className="px-4 py-2 rounded text-white/60 hover:text-white transition-colors text-sm"
                onClick={() => setOverridePrompt(null)}
                disabled={isOverriding}
              >
                Cancel
              </button>
              <button
                className="px-4 py-2 rounded bg-warning text-black font-semibold hover:bg-warning/80 transition-colors text-sm disabled:opacity-50"
                onClick={confirmOverride}
                disabled={isOverriding}
              >
                {isOverriding ? 'Confirming...' : 'Confirm Override'}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  )
}
