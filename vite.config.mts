import { defineConfig } from 'vite'
import RubyPlugin from 'vite-plugin-ruby'

export default defineConfig({
  plugins: [
    RubyPlugin(),
  ],
  server: {
    // 'vite' is the docker-compose service name the dev-server proxy uses
    allowedHosts: ['vite'],
  },
})
