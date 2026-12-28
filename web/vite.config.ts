import { fileURLToPath, URL } from 'node:url';
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// Configuración de Vite con alias @ y proxy /api para evitar CORS en desarrollo.
export default defineConfig({
  plugins: [react()],
  resolve: { alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) } },
  server: {
    proxy: {
      '/api': { target: 'https://colportando-app.apps.isdapps.uk', changeOrigin: true, secure: false },
    },
  },
});
