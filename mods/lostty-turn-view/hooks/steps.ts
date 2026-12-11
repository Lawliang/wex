// What one tool call says on its line: the step in plain words, the facts
// (the file and its changed lines), and a word when something needs an eye.

import { parts, verdict, type Verdict } from './verdict.ts'

export type Call = {
  id: string
  tool: string
  input: any
  output?: unknown
  isRunning: boolean
  isErrored: boolean
  isInterrupted: boolean
}

export type Line = {
  // The step, in Claude's words or the file's name.
  label: string
  // Claude gave no words for a command, so `label` is the command itself.
  isRaw?: boolean
  // "OrcaBar.swift +4 −2"
  facts?: string
  // What reaches past the code: "deletes", "pushes", "your phone".
  heed?: string
  // "running", "started", "failed", "refused", "stopped", "exit 1".
  state?: string
  // The line that says what went wrong.
  why?: string
}

const name = (path: unknown) => String(path ?? '').replace(/\/+$/, '').split('/').pop() || ''
const oneLine = (text: unknown) => String(text ?? '').replace(/\s+/g, ' ').trim()
const host = (url: unknown) => String(url ?? '').replace(/^\w+:\/\//, '').split(/[/:?#]/)[0] ?? ''

/// What a command or tool does that the owner would want to notice: nothing
/// here is ever folded away. Read from the command, so a delete inside a
/// script it runs isn't seen.
export function heed(tool: string, input: any): string | undefined {
  if (tool === 'SendMessage') return `messages ${oneLine(input?.to) || 'another agent'}`
  if (tool.startsWith('mcp__')) {
    if (/stripe/i.test(tool) && !/list|get|search|fetch|retrieve|read/i.test(tool)) return 'spends money'
    if (/delete|remove/i.test(tool)) return 'deletes'
    if (/(?:slack|gmail|mail).*(?:send|post|reply)/i.test(tool)) return 'sends a message'
    if (/publish|deploy/i.test(tool)) return 'publishes'
    return undefined
  }
  if (tool === 'Read') return SECRETS.test(String(input?.file_path)) ? 'reads a key' : undefined
  if (tool !== 'Bash') return undefined
  const found = new Set<string>()
  for (const [word, rest] of parts(String(input?.command ?? ''), true)) {
    const git = word === 'git' ? rest.replace(/^git (?:-[Cc] \S+ )*/, '') : ''
    if (/^(?:reset .*--hard|clean -\w*f|branch (?:-\w+ )*-D|worktree remove|stash (?:drop|clear)|push .*--delete)/.test(git)) found.add('deletes')
    else if (/^push\b/.test(git)) found.add(/ (?:--force|-f\b)/.test(git) ? 'force-pushes' : 'pushes')
    if (/^(?:rm|trash|unlink)$/.test(word) && rest.split(/\s+/).slice(1).some(p => !/^-|^\d?>|^\/dev\/null$/.test(p) && !SCRATCH.test(p))) found.add('deletes')
    if (word === 'find' && / -delete\b/.test(rest)) found.add('deletes')
    if (/^(?:psql|sqlite3|supabase|wrangler)$/.test(word) && /\b(?:DROP TABLE|TRUNCATE|DELETE FROM)\b/i.test(rest)) found.add('deletes')
    if (/devicectl device (?:un)?install/.test(rest) || /^(?:ios-deploy|ship-(?:ios|phone)\.sh)$/.test(word)) found.add('your phone')
    if (word === 'install.sh' || /^(?:brew (?:un)?install|brew upgrade|(?:npm|pnpm) (?:i|install|add) (?:-g|--global)|pipx? install)\b/.test(rest)) found.add('installs')
    if (/^(?:fly|flyctl|vercel|wrangler|netlify|supabase)\b.*\b(?:deploy|--prod|db push|secrets set|publish)\b|^(?:npm|pnpm) (?:publish|run deploy)|^gh (?:release|repo|pr|issue) (?:create|edit|merge|delete)/.test(rest)) found.add('publishes')
    if ((word === 'open' && !/ -\w*g\b|--background/.test(rest)) || (word === 'osascript' && /activate|keystroke|key code|click/.test(rest)) || (word === 'lostty' && /\+(?:visual|open)/.test(rest))) found.add('opens a window')
    if (/^security (?:find-\w+-password|dump-keychain|export|add-|delete-)|^op (?:read|item)|^(?:gh|fly|vercel|stripe|npm|gcloud|supabase) (?:auth )?login\b/.test(rest) || (/^(?:cat|head|tail|sed|less|source|grep|awk|\.)$/.test(word) && SECRETS.test(rest))) found.add('reads a key')
    if (/^stripe (?:\w+ (?:create|update|delete|cancel|refund|capture|confirm|pay)|post|delete)\b/.test(rest)) found.add('spends money')
  }
  return found.size ? [...found].join(', ') : undefined
}
const SECRETS = /(?:^|[\s/])\.env(?!\.example)(?:\.\w+)?\b|\.p8\b|\bid_(?:rsa|ed25519)\b|credentials\.json/
// A delete in these clears Claude's own trial files.
const SCRATCH = /\/tmp\/|scratchpad|DerivedData|\.zig-cache|node_modules|\/var\/folders|\.build\b|__pycache__|\$\{?(?:TMP|TMPDIR|SCRATCH)\b/

/// The files a call changed, with their added and removed lines.
export type Change = { path: string; added?: number; removed?: number }
export function changes(call: Call): Change[] {
  const out = call.output as any
  if (call.isRunning || call.isErrored || !out || typeof out !== 'object') return []
  if (call.tool === 'Bash') {
    const diff = out.bashEditDiff
    if (!diff || diff.unavailable || diff.skipped || diff.shared) return []
    if (Array.isArray(diff.changedFiles)) return diff.changedFiles.map((path: string, i: number) => ({ path, ...(diff.changedLines?.[i] ?? {}) }))
    return (diff.files ?? []).map((f: any) => ({ path: f.filePath, ...counts(f.hunks) }))
  }
  if (!/^(?:Edit|MultiEdit|Write|NotebookEdit)$/.test(call.tool)) return []
  const path = out.filePath ?? call.input?.file_path ?? call.input?.notebook_path
  if (!path) return []
  if (out.type === 'create') return [{ path, added: String(out.content ?? '').replace(/\n$/, '').split('\n').length, removed: 0 }]
  return [{ path, ...counts(out.structuredPatch) }]
}
function counts(hunks: any): { added?: number; removed?: number } {
  if (!Array.isArray(hunks)) return {}
  let added = 0, removed = 0
  for (const h of hunks) for (const l of h.lines ?? []) l[0] === '+' ? added++ : l[0] === '-' ? removed++ : 0
  return { added, removed }
}
function changed(files: Change[], label: string): string | undefined {
  if (!files.length) return undefined
  const sum = (k: 'added' | 'removed') => files.reduce((n, f) => n + (f[k] ?? 0), 0)
  const size = files.every(f => f.added !== undefined) ? `+${sum('added')} −${sum('removed')}` : ''
  const what = files.length > 1 ? `${files.length} files` : label.includes(name(files[0]!.path)) ? '' : name(files[0]!.path)
  return [what, size].filter(Boolean).join(' ') || undefined
}

function words(call: Call): { label: string; isRaw?: boolean } {
  const i = call.input ?? {}
  const is = (label: string) => ({ label })
  switch (call.tool) {
    case 'Bash': {
      const said = oneLine(i.description)
      return said ? is(said) : { label: oneLine(i.command).slice(0, 120), isRaw: true }
    }
    case 'Read': return is(`Read ${name(i.file_path)}`)
    case 'Edit': case 'MultiEdit': return is(`Edit ${name(i.file_path)}`)
    case 'Write': return is(`Write ${name(i.file_path)}`)
    case 'NotebookEdit': return is(`Edit ${name(i.notebook_path)}`)
    case 'Grep': return is(`Search for “${oneLine(i.pattern)}”${i.path ? ` in ${name(i.path)}` : ''}`)
    case 'Glob': return is(`Find files named ${oneLine(i.pattern)}`)
    case 'WebSearch': return is(`Search the web for “${oneLine(i.query)}”`)
    case 'WebFetch': return is(`Read ${host(i.url)}`)
    case 'Task': case 'Agent': return is(`Agent: ${oneLine(i.description)}`)
    case 'Skill': return is(`Use the ${oneLine(i.skill)} skill`)
    case 'SendMessage': return is(oneLine(i.summary) || 'Send a message')
    case 'ToolSearch': return is('Look up a tool')
  }
  const said = oneLine(i.description)
  if (said) return is(said)
  // "mcp__server__list_files" → "List files"
  const plain = call.tool.replace(/^mcp__.*__/, '').replace(/([a-z])([A-Z])/g, '$1 $2').replace(/[_-]+/g, ' ').toLowerCase().trim()
  return is(plain.charAt(0).toUpperCase() + plain.slice(1))
}

const text = (output: unknown): string => {
  if (typeof output === 'string') return output
  const o = output as any
  if (!o || typeof o !== 'object') return ''
  return [o.stdout, o.stderr].filter(t => typeof t === 'string' && t).join('\n')
}

export function judged(call: Call): Verdict {
  if (call.isRunning) return { state: 'running' }
  const fields = call.output && typeof call.output === 'object' ? (call.output as any) : {}
  return verdict({ tool: call.tool, command: String(call.input?.command ?? ''), output: text(call.output), isError: call.isErrored, isInterrupted: call.isInterrupted, fields })
}

export function line(call: Call): Line {
  const said = words(call)
  const v = judged(call)
  const base: Line = { ...said, facts: changed(changes(call), said.label), heed: heed(call.tool, call.input) }
  const isAgent = call.tool === 'Agent' || call.tool === 'Task'
  switch (v.state) {
    case 'running': return { ...base, state: call.isRunning ? 'running' : 'started' }
    case 'failed': return { ...base, state: 'failed', why: oneLine(v.why) }
    case 'refused': return { ...base, state: 'refused' }
    case 'stopped': return { ...base, state: 'stopped' }
    case 'cant-tell': return { ...base, state: text(call.output).match(/^(?:Error: )?Exit code (\d+)/)?.[1]?.replace(/^/, 'exit ') }
  }
  // An agent in the background reports later, in a message of its own.
  return isAgent && (call.output as any)?.status === 'async_launched' ? { ...base, state: 'started' } : base
}

/// A run of calls as lines: plain reads one after another share one.
export function lines(calls: Call[]): Line[] {
  const out: (Line & { reads?: string[] })[] = []
  for (const call of calls) {
    const l = line(call)
    const last = out[out.length - 1]
    const isRead = call.tool === 'Read' && !l.state && !l.heed
    if (isRead && last?.reads) {
      const file = name(call.input?.file_path)
      if (!last.reads.includes(file)) last.reads.push(file)
      last.label = `Read ${last.reads.join(', ')}`
    } else out.push(isRead ? { ...l, reads: [name(call.input?.file_path)] } : l)
  }
  return out
}

/// "4m 32s", "48s", "1h 05m".
export function duration(ms: number): string {
  const s = Math.max(1, Math.round(ms / 1000))
  if (s < 60) return `${s}s`
  const m = Math.floor(s / 60)
  return m < 60 ? `${m}m ${String(s % 60).padStart(2, '0')}s` : `${Math.floor(m / 60)}h ${String(m % 60).padStart(2, '0')}m`
}

/// The turn's closing line: how long and when, which files changed, what failed on the
/// way. It can't change once it scrolls off, so it never says what still runs.
export function closing(ms: number, at: string, calls: Call[]): string {
  const files = new Set<string>(), failed: string[] = []
  for (const call of calls) {
    for (const c of changes(call)) if (!SCRATCH.test(c.path)) files.add(name(c.path))
    const l = line(call)
    if (l.state === 'failed') failed.push(l.label)
  }
  const list = [...files]
  const which = list.length === 0 ? '' : list.length <= 2 ? `${list.join(' and ')} changed` : `${list[0]} and ${list.length - 1} more files changed`
  const bad = failed.length === 0 ? '' : failed.length === 1 ? `failed once: ${failed[0]}` : `${failed.length} steps failed, last: ${failed[failed.length - 1]}`
  return [`${duration(ms)}, done ${at}`, which, bad].filter(Boolean).join(' · ')
}
