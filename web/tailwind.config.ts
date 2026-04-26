import type { Config } from 'tailwindcss'

const config: Config = {
  content: [
    './app/**/*.{ts,tsx}',
    './components/**/*.{ts,tsx}',
    './hooks/**/*.{ts,tsx}',
    './store/**/*.{ts,tsx}',
  ],
  theme: {
    extend: {
      colors: {
        background: '#0B0C10',
        surface:    '#1F2833',
        primary:    '#00FF41',   // Green — Available
        secondary:  '#64FFDA',   // Cyan — Info / Low priority
        critical:   '#FF2A2A',   // Red — Critical alert
        warning:    '#FFD700',   // Gold — En route
        dispatch: {
          bg: '#0B0C10',
          surface: '#1F2833',
          green: '#00FF41',
          cyan: '#64FFDA',
          red: '#FF2A2A',
          yellow: '#FFC300',
          textMain: '#FFFFFF',
          textMuted: '#8B9DAE'
        }
      },
      fontFamily: {
        sans: ['Inter', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
      animation: {
        'pulse-ring': 'pulse-ring 1.5s cubic-bezier(0.4, 0, 0.6, 1) infinite',
        'slide-in':   'slide-in 0.3s ease-out',
      },
      keyframes: {
        'pulse-ring': {
          '0%, 100%': { opacity: '1' },
          '50%':       { opacity: '0.4' },
        },
        'slide-in': {
          from: { transform: 'translateX(100%)', opacity: '0' },
          to:   { transform: 'translateX(0)',    opacity: '1' },
        },
      },
    },
  },
  plugins: [],
}
export default config
