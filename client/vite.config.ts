import { svelte } from '@sveltejs/vite-plugin-svelte';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [svelte()],
  publicDir: '../assets',
  server: { proxy: { '/api': 'http://localhost:8090' } },
  build: { chunkSizeWarningLimit: 1200 },
});
