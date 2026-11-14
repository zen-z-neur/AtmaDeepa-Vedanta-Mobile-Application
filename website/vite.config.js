const { defineConfig } = require('vite');
module.exports = defineConfig({
  server: { port: 5173, proxy: { '/api': 'http://localhost:3000' } },
  build: { chunkSizeWarningLimit: 750, rollupOptions: { output: { manualChunks(id) {
    if (id.includes('node_modules') && id.includes('firebase')) return 'firebase';
    if (id.includes('node_modules') && /react-dom|scheduler/.test(id)) return 'react';
  } } } }
});
