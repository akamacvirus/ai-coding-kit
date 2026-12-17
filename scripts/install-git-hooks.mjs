/**
 * `npm run hooks:install` — kopiert scripts/git-hooks/* nach .git/hooks.
 * Läuft über `prepare` bei jedem `npm install`. Ohne .git (Vercel, CI-Tarball)
 * oder bei einem Fehler endet das Skript still mit 0: Es darf nie einen Build
 * oder eine Installation aufhalten.
 */
import { execFileSync } from 'node:child_process'
import { chmodSync, copyFileSync, existsSync, mkdirSync, readFileSync, readdirSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

try {
  const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
  const quelle = join(root, 'scripts/git-hooks')
  // --git-common-dir: auch in einem Worktree landet der Hook im gemeinsamen .git
  const gitDir = resolve(root, execFileSync('git', ['rev-parse', '--git-common-dir'], { cwd: root, stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim())
  const ziel = join(gitDir, 'hooks')
  mkdirSync(ziel, { recursive: true })
  for (const name of readdirSync(quelle)) {
    const nach = join(ziel, name)
    if (existsSync(nach) && !readFileSync(nach, 'utf8').includes('scripts/check-grosse-dateien.sh')) {
      console.log(`Git-Hook ${name} gibt es schon und stammt nicht von hier, nicht überschrieben: ${nach}`)
      continue
    }
    copyFileSync(join(quelle, name), nach)
    chmodSync(nach, 0o755)
    console.log(`Git-Hook eingerichtet: ${name}`)
  }
} catch {
  // kein Git-Repo oder kein git: nichts zu tun
}
