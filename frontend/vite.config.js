
import { fileURLToPath } from 'node:url'
import { defineConfig, normalizePath, searchForWorkspaceRoot } from 'vite'
import vue from '@vitejs/plugin-vue'

const projectPath = (path) => fileURLToPath(new URL(path, import.meta.url))

export default defineConfig({
  plugins: [
    vue(),
    {
      name: 'refresh-gemini-files-on-demand',
      enforce: 'post',
      configureServer(server) {
        server.watcher.add(projectPath('../course-data/incoming'))
      },
      hotUpdate({ file, modules }) {
        const directory = normalizePath(projectPath('../course-data/incoming/gemini/'))
        const filename = normalizePath(file)
        if (!filename.startsWith(directory) || !filename.endsWith('.geojson')) return

        // Keep responses fresh for manual reloads without interrupting a review.
        for (const module of modules) this.environment.moduleGraph.invalidateModule(module)
        return []
      },
    },
  ],
  base: '/',
  server: {
    port: 5173,
    fs: {
      allow: [searchForWorkspaceRoot(projectPath('.')), projectPath('../course-data')],
    },
    proxy: {
      '/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      },
      '/ai': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      },
    },
  },
  build: {
    outDir: '../src/main/resources/static',
    emptyOutDir: false,
    rollupOptions: {
      input: {
        main: projectPath('index.html'),
        courseReview: projectPath('course-review.html'),
      },
    },
  },
})
