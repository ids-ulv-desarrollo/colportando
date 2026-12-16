import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import { initThemeMode } from './core/theme/use-theme-mode'
import App from './App.tsx'

initThemeMode()

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
