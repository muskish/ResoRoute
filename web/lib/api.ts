const BASE = process.env.NEXT_PUBLIC_API_URL ?? 'http://localhost:8000'

function getToken(): string {
  return typeof window !== 'undefined' ? (localStorage.getItem('token') ?? '') : ''
}

async function request<T>(path: string, options: RequestInit = {}): Promise<T> {
  const res = await fetch(`${BASE}${path}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${getToken()}`,
      ...options.headers,
    },
  })
  if (!res.ok) throw new Error(`API ${res.status}: ${await res.text()}`)
  return res.json()
}

export const api = {
  get:    <T>(path: string) => request<T>(path),
  post:   <T>(path: string, body: unknown) => request<T>(path, { method: 'POST',  body: JSON.stringify(body) }),
  patch:  <T>(path: string, body: unknown) => request<T>(path, { method: 'PATCH', body: JSON.stringify(body) }),

  overrideTask: (taskId: string, newVolunteerId: string, reason: string) =>
    api.post(`/api/v1/tasks/${taskId}/override`, { new_volunteer_id: newVolunteerId, reason }),

  updateTaskStatus: (taskId: string, status: string) =>
    api.patch(`/api/v1/tasks/${taskId}/status`, { status }),
}
