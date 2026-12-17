import { defineConfig, configDefaults } from 'vitest/config'
import react from '@vitejs/plugin-react'
import { resolve } from 'path'

export default defineConfig({
  plugins: [react()],
  test: {
    globals: true,
    setupFiles: ['./src/test/setup.ts'],
    // Playwright E2E specs live in tests/ and must not be run by Vitest.
    // Also skip git worktree copies under .claude/worktrees/ so Vitest never
    // scans a duplicate checkout of the repo (which includes Playwright specs).
    exclude: [...configDefaults.exclude, 'tests/**', '**/worktrees/**'],
    // Der simulierte Browser (jsdom) kostet je Testdatei rund eine halbe
    // Sekunde Start; das summiert sich bei vielen Testdateien. Reine
    // Logik- und Routentests (`*.test.ts`) laufen deshalb ohne ihn, Komponenten
    // (`*.test.tsx`) mit. Eine `.ts`-Datei, die doch `window` oder `document`
    // braucht, trägt oben `// @vitest-environment jsdom`.
    projects: [
      { extends: true, test: { name: 'node', environment: 'node', include: ['src/**/*.test.ts', 'scripts/**/*.test.ts'] } },
      { extends: true, test: { name: 'dom', environment: 'jsdom', include: ['src/**/*.test.tsx'] } },
    ],
  },
  resolve: {
    alias: {
      '@': resolve(__dirname, './src'),
    },
  },
})
