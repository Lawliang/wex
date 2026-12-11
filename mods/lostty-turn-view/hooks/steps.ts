// What one tool call says on its line: the step in plain words, and a word
// when something needs an eye.

import { masked } from './mask.ts'
import { parts, runKind, verdict, type Verdict } from './verdict.ts'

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
  // What reaches past the code: "deletes src/old", "your phone".
  heed?: string
  // "pushes my-branch": said quietly.
  aside?: string
  // "running", "started", "failed", "refused", "stopped", "exit 1".
  state?: string
  // It failed twice in a row, or on something that left the Mac. Most first
  // failures pass on the next try, so they stay quiet, and the closing line
  // names one that was never run again.
  isLoud?: boolean
  // The line that says what went wrong, when it is loud.
  why?: string
}

const name = (path: unknown) => String(path ?? '').replace(/\/+$/, '').split('/').pop() || ''
const oneLine = (text: unknown) => String(text ?? '').replace(/\s+/g, ' ').trim()
const host = (url: unknown) => String(url ?? '').replace(/^\w+:\/\//, '').split(/[/:?#]/)[0] ?? ''

/// What a command or tool does that the owner would want to notice. Read
/// from the command alone, so the list is partial: a delete inside a script
/// it runs isn't seen.
export function heed(tool: string, input: any): string | undefined {
  if (tool.startsWith('mcp__') || tool === 'Artifact') {
    if (/stripe/i.test(tool) && !/list|get|search|fetch|retrieve|read/i.test(tool)) return 'spends money'
    if (/delete|remove/i.test(tool)) return 'deletes'
    if (/(?:slack|gmail|mail).*(?:send|post|reply)/i.test(tool)) return 'sends a message'
    if (/publish|deploy|^Artifact$/i.test(tool)) return 'publishes'
    return undefined
  }
  if (tool === 'Read') return SECRETS.test(String(input?.file_path)) ? 'reads a key' : undefined
  if (tool !== 'Bash') return undefined
  const command = String(input?.command ?? ''), found = new Set<string>()
  const isHelp = (rest: string) => / (?:--help|-h|--dry-run)\b/.test(rest)
  for (const { word, rest, folder } of runs(command)) {
    if (isHelp(rest)) continue
    const git = word === 'git' ? rest.replace(/^git (?:-[Cc] \S+ )*/, '') : ''
    const gone = /^(?:rm|trash|unlink)$/.test(word) ? removed(rest, folder) : []
    if (gone.length) found.add(`deletes ${home(gone[0]!)}${gone.length > 1 ? ` and ${gone.length - 1} more` : ''}`)
    const isOwn = isScratch(folder) || /^(?:rm|trash|unlink)$/.test(word)
    if (/^push .*--delete/.test(git) || (word === 'curl' && /-X ?DELETE\b/.test(rest))) found.add('deletes')
    if (!isOwn && (/^(?:reset .*--hard|clean -\w*f|branch (?:-\w+ )*-D|worktree remove|stash (?:drop|clear)|checkout (?:-f|.*-- )|restore (?!--staged))/.test(git)
      || (word === 'mv' && /\/\.Trash\b/.test(rest)) || (word === 'find' && / -delete\b/.test(rest) && !isScratch(rest))
      || (word === 'xargs' && /^xargs (?:-\S+ )*(?:rm|trash)\b/.test(rest)))) found.add(word === 'git' ? `deletes: git ${git.split(/\s+/).slice(0, 3).join(' ')}` : 'deletes')
    if (/^(?:xcrun )?simctl (?:delete|erase)\b/.test(rest)) found.add('deletes')
    if (/^push\b/.test(git) && / (?:--force|-f\b)/.test(git)) found.add('force-pushes')
    else if (/^push\b/.test(git) && !/--delete/.test(git) && !branch(git)) found.add('pushes')
    const stopped = rest.match(/^(?:pkill|killall) (?:-\S+ )*["']?([\w. -]+)/)?.[1] ?? rest.match(/(?:application|app) \\?["']([^"'\\]+)\\?["'] to quit/)?.[1]
    if (stopped) found.add(`stops ${stopped.trim()}`)
    if (/^tmux (?!.*-L (?!lostty\b)).*\bkill-(?:server|session|pane|window)\b/.test(rest)) found.add('stops a terminal')
    if (word === 'ssh') found.add('another computer')
    if (/^(?:psql|sqlite3|supabase|wrangler)$/.test(word) && /\b(?:DROP TABLE|TRUNCATE|DELETE FROM)\b/i.test(rest)) found.add('deletes')
    if (/devicectl device (?:(?:un)?install|process launch|copy to)/.test(rest) || /^(?:ios-deploy|ship-(?:ios|phone)\.sh)$/.test(word)) found.add('your phone')
    if (word === 'install.sh' || /^(?:brew (?:un)?install|brew upgrade|(?:npm|pnpm) (?:i|install|add) (?:-g|--global)|pipx? install)\b/.test(rest)) found.add('installs')
    if (/^(?:fly|flyctl|vercel|wrangler|netlify|supabase)\b.*\b(?:deploy|--prod|db push|secrets set|publish)\b|^(?:npm|pnpm) (?:publish|run deploy)|^gh (?:release|repo|pr|issue) (?:create|edit|merge|delete)/.test(rest)) found.add('publishes')
    if ((word === 'open' && !/ -\w*g\b|--background/.test(rest)) || (word === 'osascript' && /activate|keystroke|key code|click/.test(rest)) || (word === 'lostty' && /\+(?:visual|open)/.test(rest))) found.add('opens a window')
    if (/^security (?:find-\w+-password|dump-keychain|export|add-|delete-)|^op (?:read|item)|^(?:gh|fly|vercel|stripe|npm|gcloud|supabase) (?:auth )?login\b/.test(rest) || (/^(?:cat|head|tail|sed|less|source|grep|awk|\.)$/.test(word) && SECRETS.test(rest))) found.add('reads a key')
    if (/^stripe (?:\w+ (?:create|update|delete|cancel|refund|capture|confirm|pay)|post|delete)\b/.test(rest)) found.add('spends money')
  }
  return found.size ? [...found].join(', ') : undefined
}

/// "pushes my-branch": worth a word, but not an alarm, as Claude does it a
/// dozen times a day. A bare push may be main's, so that one is `heed`.
function pushed(call: Call): string | undefined {
  if (call.tool !== 'Bash') return undefined
  for (const { word, rest } of runs(String(call.input?.command ?? ''))) {
    const git = word === 'git' ? rest.replace(/^git (?:-[Cc] \S+ )*/, '') : ''
    if (/^push\b/.test(git) && !/ (?:--force|-f\b|--delete)/.test(git) && branch(git)) return `pushes ${branch(git)}`
  }
}
// The branch "git push origin my-branch" names, unless it's the main one.
function branch(git: string): string | undefined {
  const [, ref] = git.split(/\s+/).slice(1).filter(w => !/^-|^\d?>/.test(w))
  const to = ref?.replace(/^.*:/, '').replace(/^refs\/heads\//, '')
  return to && !/^(?:main|master|HEAD)$/.test(to) ? to : undefined
}

type Run = { word: string; rest: string; folder: string }
// Each program a command runs, looking through what only wraps one (a build
// slot, `zsh x.sh`, `sh -c '…'`), with variables filled in and the folder it
// runs in, as far as the command says.
function runs(command: string, inFolder = '', depth = 0): Run[] {
  const vars = new Map<string, string>()
  for (const [, key, value] of command.matchAll(/(?:^|[\s;&(])(\w+)=("[^"\n]*"|'[^'\n]*'|[^\s;&|()`]+)/g)) if (!vars.has(key!) && !/\$\(|\$$/.test(value!)) vars.set(key!, value!.replace(/^["']|["']$/g, ''))
  const fill = (t: string, n = 0): string => n > 4 ? t : t.replace(/\$\{?(\w+)\}?/g, (whole, key) => vars.has(key) ? fill(vars.get(key)!, n + 1) : whole)
  const out: Run[] = []
  let folder = inFolder
  for (const [, raw] of parts(command, true)) {
    let rest = fill(raw).replace(/^\S*-slot .*? -- /, '')
    const script = rest.match(/^\S*\b(?:ba|z)?sh (?:-\w+ )*-\w*c (["'])([\s\S]*)\1/)
    if (script && depth < 3) {
      out.push(...runs(script[2]!, folder, depth + 1))
      continue
    }
    rest = rest.replace(/^(?:ba|z)?sh (?:-\w+ )*(?=\S*\.sh\b)/, '')
    const word = name(rest.split(/\s+/)[0])
    if (word === 'cd') {
      const to = split(rest)[1] ?? ''
      folder = /^[/~$]/.test(to) ? to : `${folder}/${to}`
    } else if (word) out.push({ word, rest, folder })
  }
  return out
}
// A command's words, whole inside quotes or after a backslash.
const split = (command: string) => (command.match(/(?:"[^"]*"|'[^']*'|\\.|[^\s"'\\])+/g) ?? []).map(w => w.replace(/["']|\\(?=.)/g, ''))

const SECRETS = /(?:^|[\s/])\.env(?!\.example)(?:\.\w+)?\b|\.p8\b|\bid_(?:rsa|ed25519)\b|credentials\.json/
// A delete in these clears Claude's own trial files: not worth a mark.
const SCRATCH = /\/tmp\/|scratchpad|DerivedData|\.zig-cache|node_modules|\/var\/folders|\.build\b|__pycache__|\/Library\/Caches\/|\$\{?(?:TMP|TMPDIR|SCRATCH)\b/
const isScratch = (path: string) => SCRATCH.test(`${path}/`) && !/\.\.(?:\/|$)/.test(path)
function removed(command: string, folder: string): string[] {
  return split(command).slice(1).filter(w => w && !/^-|^\d?>|^\/dev\/null$/.test(w)
    && !isScratch(/^[/~$]/.test(w) ? w : `${folder}/${w}`)
    // A variable the command doesn't set is nearly always Claude's own.
    && !/^\$(?!\{?(?:HOME|PWD)\b)/.test(w))
}
const home = (path: string) => path.replace(/^(?:\$\{?HOME\}?|\/Users\/[^/]+)(?=\/)/, '~')

/// A command with no description, without the folder and the variables it
/// opens with, and long paths by their last part: what it does fits the row.
function tidy(command: string): string {
  let rest = oneLine(command), last
  do {
    last = rest
    rest = rest.replace(/^(?:cd (?:"[^"]*"|'[^']*'|\S+)(?: 2>\S+)?|(?:export )?\w+=(?:"[^"]*"|'[^']*'|\$\([^)]*\)|[^\s;&]*)) ?(?:&&|;) ?/, '')
  } while (rest !== last && rest)
  return masked((rest || oneLine(command)).replace(/(?:~|\/(?:Users|private|opt|tmp))\/[^\s'";|]*\/([^\s/'";|]+)/g, '…/$1')).slice(0, 120)
}

function words(call: Call): { label: string; isRaw?: boolean } {
  const i = call.input ?? {}
  const is = (label: string) => ({ label })
  switch (call.tool) {
    case 'Bash': {
      const said = oneLine(i.description)
      return said ? is(short(said)) : { label: tidy(String(i.command ?? '')), isRaw: true }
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
    case 'Artifact': return is(`Publish a page: ${oneLine(i.title) || oneLine(i.label) || name(i.file_path) || 'untitled'}`)
    case 'ScheduleWakeup': return is(`Wait, then check again${i.reason ? `: ${oneLine(i.reason)}` : ''}`)
  }
  const said = oneLine(i.description)
  if (said) return is(said)
  if (/chrome|browser|computer/i.test(call.tool)) return is(`Use the browser${i.action ? `: ${oneLine(i.action).replace(/_/g, ' ')}` : ''}`)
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

// Steps that leave the Mac or change the owner's things: an error line from
// any tool counts there, whatever Claude Code or a pipe made of it.
const OUTWARD = /pushes|publishes|installs|your phone/
const reaches = (call: Call) => `${heed(call.tool, call.input) ?? ''} ${pushed(call) ?? ''}`

export function judged(call: Call): Verdict {
  if (call.isRunning) return { state: 'running' }
  const fields = call.output && typeof call.output === 'object' ? (call.output as any) : {}
  const v = verdict({ tool: call.tool, command: String(call.input?.command ?? ''), output: text(call.output), isError: call.isErrored, isInterrupted: call.isInterrupted, fields })
  if (v.state !== 'fine' || !OUTWARD.test(reaches(call))) return v
  const error = text(call.output).split('\n').find(l => /^\s*(?:\S+: )?(?:error|fatal)\b:? /i.test(l))
  return error ? { state: 'failed', why: error.trim().slice(0, 120) } : v
}

// A crash's last line says why, not its first; a compiler's file needs no
// folders before it.
function reason(call: Call, why: string | undefined): string {
  const crash = /^Traceback/.test(why ?? '') ? text(call.output).split('\n').findLast(l => /^[\w.]*(?:Error|Exception|Exit|Interrupt)\b/.test(l)) : undefined
  return masked(oneLine(crash ?? why).replace(/(?:\/[^\s/:]+)+\/(?=[^\s/:]+:\d+)/, ''))
}

/// What a call is a run of, so the next one can be told a second try.
const kindOf = (call: Call) =>
  (call.tool === 'Bash' ? runKind(String(call.input?.command ?? '')) : undefined) ?? `${call.tool} ${words(call).label}`

/// `before`: the turn's calls so far, oldest first.
export function line(call: Call, before: Call[] = []): Line {
  const v = judged(call)
  const base: Line = { ...words(call), heed: heed(call.tool, call.input), aside: pushed(call) }
  const isAgent = call.tool === 'Agent' || call.tool === 'Task'
  switch (v.state) {
    case 'running': return { ...base, state: call.isRunning ? 'running' : 'started' }
    case 'failed': {
      const kind = kindOf(call), last = before.findLast(c => kindOf(c) === kind)
      const isLoud = OUTWARD.test(reaches(call)) || (last !== undefined && judged(last).state === 'failed')
      return { ...base, state: 'failed', ...(isLoud ? { isLoud, why: reason(call, v.why) } : {}) }
    }
    case 'refused': return { ...base, state: 'refused' }
    case 'stopped': return { ...base, state: 'stopped' }
    case 'cant-tell': return { ...base, state: text(call.output).match(/^(?:Error: )?Exit code (\d+)/)?.[1]?.replace(/^/, 'exit ') }
  }
  // An agent in the background reports later, in a message of its own.
  return isAgent && (call.output as any)?.status === 'async_launched' ? { ...base, state: 'started' } : base
}

const READS = 4
/// A run of calls as lines: plain reads one after another share one.
export function lines(calls: Call[], before: Call[] = []): Line[] {
  const out: (Line & { reads?: string[] })[] = []
  for (const [i, call] of calls.entries()) {
    const l = line(call, [...before, ...calls.slice(0, i)])
    const last = out[out.length - 1]
    const isRead = call.tool === 'Read' && !l.state && !l.heed
    if (isRead && last?.reads) {
      const file = name(call.input?.file_path)
      if (!last.reads.includes(file)) last.reads.push(file)
      const more = last.reads.length - READS
      last.label = `Read ${last.reads.slice(0, READS).join(', ')}${more > 0 ? ` and ${more} more` : ''}`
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

/// The turn's closing line. Your eye should land on the answer's last line,
/// so it says only how long and when, and a build, test or push that failed
/// and was never run again. It can't change once it scrolls off, so it never
/// says the work is done.
export function closing(ms: number, at: string, calls: Call[]): string {
  const open = new Map<string, string>()
  for (const call of calls) {
    const kind = kindOf(call)
    if (!/^(?:test$|build$|git )/.test(kind) && !OUTWARD.test(reaches(call))) continue
    const l = line(call)
    if (l.state === 'failed') open.set(kind, l.label)
    else if (!l.state) {
      open.delete(kind)
      // A commit, or going on, settles a merge or a rebase.
      if (/^git commit|--continue/.test(kind)) for (const k of open.keys()) if (k.startsWith('git ')) open.delete(k)
    }
  }
  const left = [...open.values()].pop()
  return `${duration(ms)}, replied ${at}${left ? ` · failed and not run again: ${left}` : ''}`
}

/// "Build the app, to try it on a copy" → "Build the app". The reason is what
/// the live line in the pin shows while the step runs; kept in the terminal it
/// wraps the row and goes stale.
export const short = (label: string) => label.replace(/, (?:to|so|and see|before|because)\b.*$/, '')
