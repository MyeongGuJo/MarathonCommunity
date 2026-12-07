import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig(({ command }) => ({
  plugins: [vue()],

  // 개발 환경은 루트(/), 배포 환경은 /vue-app/
  base: command === 'serve' ? '/' : '/vue-app/',

  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      },
    },
  },

  build: {
    outDir: '../src/main/resources/static/vue-app',
    emptyOutDir: true,
  },
}))