import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
// El navegador solo conoce /api; el proxy lo reenvía al servidor FastAPI (las credenciales de la BD quedan en el servidor)
export default defineConfig({
  plugins: [react()],
  server: { port: 5173, proxy: { '/api': process.env.API_URL || 'http://localhost:8001' } },
})
