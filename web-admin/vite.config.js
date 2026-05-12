import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  server: {
    host: process.env.HOST || '127.0.0.1',
    port: 5173,
    proxy: {
      '/api': {
        // 💡 修正代理目标：指向本地 3000 端口，避开 VPN 路由干扰
        target: 'http://127.0.0.1:3000',
        changeOrigin: true
      },
      '/uploads': {
        target: 'http://127.0.0.1:3000',
        changeOrigin: true
      }
    }
  }
})
