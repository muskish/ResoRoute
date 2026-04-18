'use client'
import { useEffect, useRef } from 'react'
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

  const { volunteers, tasks } = useResoRouteStore()

  // ── Init map once ──────────────────────────────────────────
  useEffect(() => {
    if (!mapRef.current || mapObj.current) return
    const script = document.createElement('script')
    script.src = `https://maps.googleapis.com/maps/api/js?key=${API_KEY}&libraries=geometry`
    script.async = true
    script.onload = () => {
      mapObj.current = new google.maps.Map(mapRef.current!, {
        center: { lat: 19.0760, lng: 72.8777 },
        zoom: 13,
        styles: DARK_STYLE,
        disableDefaultUI: true,
        zoomControl: true,
      })
    }
    document.head.appendChild(script)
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
        marker.addListener('dragend', () => {
          const dropPos = marker.getPosition()!
          tasks.forEach((task) => {
            const taskPos = new google.maps.LatLng(task.lat, task.lng)
            const dist = google.maps.geometry.spherical.computeDistanceBetween(dropPos, taskPos)
            if (dist < 100) console.log(`Override: volunteer ${v.id} → task ${task.id}`)
          })
        })
        vMarkers.current.set(v.id, marker)
      }
    })
  }, [volunteers, tasks])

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
        tMarkers.current.set(t.id, marker)
      }
    })
  }, [tasks])

  return <div ref={mapRef} style={{ width: '100vw', height: '100vh' }} />
}
