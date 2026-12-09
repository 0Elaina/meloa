import { defineConfig } from 'vite';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  base: './',
  plugins: [tailwindcss()],
  build: {
    outDir: '../assets/editor',
    emptyOutDir: true,
    assetsDir: '',
  },
});
