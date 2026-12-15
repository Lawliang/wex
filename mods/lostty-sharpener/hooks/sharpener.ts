import type { Register } from 'claude-code'

// Wex's prompt sharpener. In a Wex pane with its switch on, each prompt you type is
// checked by a quick model; a messy one is tidied before Claude reads it:
// reordered and reworded, never shortened past its tics. It may add an ask
// that makes the work checkable (proof, "don't change any code yet"), named
// beside the prompt so you see what it added. Every prompt is logged through `wex +sharpen-log`,
// which also tells the pane: that a prompt is being read, then what became of
// it, so it can show yours next to the rewrite. Any failure sends the prompt
// as typed.
// Design: docs/superpowers/specs/2026-11-13-lostty-prompt-sharpener-design.md

const CHECK_MODEL = 'haiku'
const REWRITE_MODEL = 'sonnet'
// The ids Wex's usage tab weighs these by.
const MODEL_IDS: Record<string, string> = { haiku: 'claude-haiku-5-5', sonnet: 'claude-sonnet-5-5' }
const CHECK_MS = 4000
const REWRITE_MS = 10000
// A long prompt gets room to come back whole: more tokens and more time.
const REWRITE_MS_PER_CHAR = 6
const REWRITE_MS_MAX = 35000
const REWRITE_TOKENS = 600
const REWRITE_CHARS_PER_TOKEN = 3
// A tidy keeps at least this share of the prompt's words, its tics left out.
const KEEP_SHARE = 0.75
const LABEL_CHARS = 28
// Spoken padding that a tidy may drop, so it doesn't count against KEEP_SHARE.
const TICS = /\b(um+|uh+|uhm|erm|hmm|like|basically|essentially|actually|okay|ok|yeah|so|you know|kind of|sort of|i mean|go ahead and|blah)\b/gi
const SHORT_WORDS = 4
const LONG_CHARS = 4000
const PASTE_LINES = 4
const CONTEXT_TURNS = 4
const CONTEXT_CHARS = 800

const TELLS = ['goal buried', 'filler', 'tangled asks', 'garbled']

const CHECK_SYSTEM = `You judge one prompt a developer typed or dictated to a coding agent. Would tidying its wording and order help the agent understand it?

It needs tidying when one of these would make the agent misread it:
- goal buried: the main ask comes late, after a lot of backstory ("so I've been noticing... anyway what I want is...")
- filler: spoken padding that blurs the ask ("um", "go ahead and", "you know", "like", "so basically"), false starts, the same point said twice
- tangled asks: several asks run together with "and also"
- garbled: run-on sentences, typos or speech-to-text slips that hide the meaning

Not messy: a clear question ("why did BranchesModelTests fail on the last run?"), a clear short instruction ("merge main into this branch and rerun the build"), a follow-up that leans on the conversation, anything already easy to read. When unsure, it is not messy.

Answer with JSON only, no prose: {"slop": true or false, "tells": [the tells you found, by name]}`

const REWRITE_SYSTEM = `You tidy a developer's prompt to a coding agent, often dictated, so the agent understands it better. You are an editor, not a summarizer: the agent must get everything the developer said.

You may:
- drop spoken tics and false starts ("um", "uh", "you know", "like", "so basically", "go ahead and", a sentence they restart) and a point said twice in a row
- put the main ask first, then the context and reasons
- split asks that run together into separate sentences; when there are three or more asks, number them, one per line
- fix typos, grammar, speech-to-text slips and run-on sentences

You must keep, with the same meaning:
- every ask, question, point, reason, example and detail
- what they tested, saw, liked or disliked
- words that set scope or order: "for now", "just", "only", "first", "also", "maybe"
- their guesses, still as guesses ("I think it's the gesture code")
- their words for things, and anything they say a word means
- every path, file name, link, @mention, backticked text and number, exactly as typed
- choices that are theirs, still open
A part they take back ("never mind", "actually no") can go; keep what they settled on.

Never add a fact, file, number or detail they did not say.
You may add, at the end, short asks that make the work checkable, when they fit what they asked:
- proof when work is asked: "show me a recording", "show me before and after", "show me a screenshot", "show me the passing run"
- one done check that can fail, when they asked for work with no way to tell it's done
- limits as plain phrases: "repro first", "don't change any code yet", "let me review before you build"
Never summarize. Apart from the tics, repeats and take-backs, everything they said is in the result.
Keep their voice: first person, a normal chat message, no headings or labels. If you cannot tell what they mean, return their prompt unchanged.

Examples:
typed: the scroll thing is broken again can you look, i think its the gesture code
sent: The scroll thing is broken again. Can you look? I think it's the gesture code. Repro first, then fix it and show me a recording of it working.

typed: ok so basically i want you to go through all the tests and like make sure they're good and fix whatever's broken and also maybe clean up the old ones we don't need anymore
sent: Go through all the tests and:
1. make sure they're good
2. fix whatever's broken
3. maybe clean up the old ones we don't need anymore
Show me the passing run and list what you removed.

typed: I'm testing, seeing if this works. Okay, I think it works pretty well now. Okay, excellent. So what we should do is we should check if this is going to continue to work. Looks like it is. That's good. Um, okay, I think we should also add a scrap feature where, like, if I want to scrap this message, how do I currently do that? What do you suggest?
sent: I'm testing whether this works, and I think it works pretty well now. We should check that it keeps working; it looks like it does. I think we should also add a scrap feature, for when I want to scrap a message. How do I do that currently? What do you suggest? Don't change any code yet; let me review before you build.

Then say what you did, for the developer to see beside their prompt:
- "cut": the tics, repeats and take-backs you left out, each copied exactly from their prompt, at most 6. A phrase you reworded is not cut.
- "added": each ask or limit your prompt makes that theirs didn't, at most 4. "text" is copied exactly from your prompt, and "label" names it in 1-3 plain words: "a screenshot", "review first", "before and after", "no code yet". Something they asked for in other words is not added.

Answer with JSON only, no prose: {"prompt": "the tidied prompt", "cut": ["so basically"], "added": [{"text": "show me a recording of it working", "label": "a recording"}]}`

// An ask the rewrite makes that the prompt didn't: its words in the rewrite,
// and a short name for it.
type Added = { text: string; label: string }

type Entry = {
  // 'checking' is only told to the pane, never logged.
  verdict: 'checking' | 'skipped' | 'clean' | 'rewritten' | 'failed'
  original: string
  sent: string
  rule?: string
  tells?: string[]
  cut?: string[]
  added?: Added[]
  error?: string
  checkMs?: number
  rewriteMs?: number
}

function skipRule(text: string, origin: string, isCommand: boolean, isMeta: boolean): { rule: string; send: string } | undefined {
  if (isCommand) return { rule: 'slash', send: text }
  if (isMeta) return { rule: 'meta', send: text }
  if (origin !== 'composer' && origin !== 'bridge') return { rule: 'origin', send: text }
  const trimmed = text.trim()
  if (/^raw:/i.test(trimmed)) return { rule: 'raw', send: trimmed.replace(/^raw:\s*/i, '') }
  if (trimmed.startsWith('<task-notification>')) return { rule: 'notice', send: text }
  if (trimmed.length > LONG_CHARS) return { rule: 'long', send: text }
  if (trimmed.includes('```') || trimmed.split('\n').length >= PASTE_LINES) return { rule: 'paste', send: text }
  if (trimmed.split(/\s+/).filter(Boolean).length <= SHORT_WORDS) return { rule: 'short', send: text }
  return undefined
}

// Claude Code takes long dictation as a paste and wraps it in
// <pasted_content> tags. A block that is exactly what Wex's voice typed last
// into this pane is the owner's words, and reads as typed; a real paste stays
// wrapped, so the paste rule still skips it.
export function spoken(text: string, dictated: string | undefined): string {
  const said = dictated?.trim()
  if (!said) return text
  const unwrapped = text.replace(/<pasted_content id="([^"]*)">\n?([\s\S]*?)\n?<\/pasted_content(?: id="\1")?>/g,
    (block, _id, body: string) => (body.trim() === said ? body.trim() : block))
  return unwrapped === text ? text : unwrapped.trim()
}

// What a rewrite must keep exactly and may not invent: links, paths and
// file names, mentions, backticked code and numbers.
function anchors(text: string): Set<string> {
  const found = text.match(/https?:\/\/\S+|`[^`]+`|@[\w./-]+|[\w.-]*\/[\w./-]+|\b[\w-]+\.[A-Za-z]{1,5}\b|\b\d+(?:\.\d+)?\b/g) ?? []
  return new Set(found.map(t => t.replace(/[.,;:!?)]+$/, '')).filter(Boolean))
}

// The words that count toward KEEP_SHARE: the prompt's, less its tics.
function words(text: string): number {
  return text.replace(TICS, ' ').split(/\s+/).filter(w => /\w/.test(w)).length
}

/// Whether the tidy kept too little of the prompt: it summarized.
export function tooShort(original: string, tidied: string): boolean {
  return words(tidied) < KEEP_SHARE * words(original)
}

/// The first anchor the rewrite dropped or added, if any.
function changedAnchor(original: string, rewrite: string): string | undefined {
  const before = anchors(original)
  const after = anchors(rewrite)
  for (const a of before) if (!after.has(a)) return a
  for (const a of after) if (!before.has(a)) return a
  return undefined
}

function parseJson(text: string): Record<string, unknown> | undefined {
  const fenced = text.match(/```(?:json)?\s*([\s\S]*?)```/)
  const body = (fenced ? fenced[1] : text).trim()
  if (!body.startsWith('{')) return undefined
  try {
    const value = JSON.parse(body)
    return value && typeof value === 'object' && !Array.isArray(value) ? value : undefined
  } catch {
    return undefined
  }
}

function strings(value: unknown): string[] {
  return Array.isArray(value) ? value.filter((v): v is string => typeof v === 'string').slice(0, 6) : []
}

// Only phrases that are really there: the pane marks them in the text.
function found(value: unknown, text: string): string[] {
  return strings(value).map(v => v.trim()).filter(v => v && text.includes(v))
}

function addedAsks(value: unknown, sent: string, original: string): Added[] {
  if (!Array.isArray(value)) return []
  const asks: Added[] = []
  for (const item of value) {
    const text = typeof item?.text === 'string' ? item.text.trim() : ''
    const label = typeof item?.label === 'string' ? item.label.trim() : ''
    if (!text || !label || label.length > LABEL_CHARS || !sent.includes(text)) continue
    if (original.toLowerCase().includes(text.toLowerCase())) continue
    asks.push({ text, label })
  }
  return asks.slice(0, 4)
}

// One model call's tokens, as the usage tab counts them.
type Spent = { model: string; input: number; output: number; cacheRead: number; cacheWrite: number }

export function spent(model: string, usage: unknown): Spent {
  const u = (usage ?? {}) as Record<string, unknown>
  const n = (...keys: string[]) => {
    for (const key of keys) if (typeof u[key] === 'number') return u[key] as number
    return 0
  }
  return {
    model: MODEL_IDS[model] ?? model,
    input: n('inputTokens', 'input_tokens', 'input'),
    output: n('outputTokens', 'output_tokens', 'output'),
    cacheRead: n('cacheReadInputTokens', 'cache_read_input_tokens', 'cacheRead'),
    cacheWrite: n('cacheCreationInputTokens', 'cache_creation_input_tokens', 'cacheWrite'),
  }
}

export const register: Register = on => {
  on('prompt.submit', async ($, e, next) => {
    // Panes carry WEX_*, and ones from before the rename only LOSTTY_*.
    const pane = (await $.env.get('WEX_SURFACE')) || (await $.env.get('LOSTTY_SURFACE'))
    const bin = (await $.env.get('WEX_BIN')) || (await $.env.get('LOSTTY_BIN'))
    if (!pane || !bin) return next(e)

    const home = await $.env.get('HOME')
    const wex = `${home}/Library/Application Support/Wex`
    const support = (await $.fs.exists(wex)) ? wex : `${home}/Library/Application Support/Lostty`
    const dictatedFile = `${support}/sharpener/dictated/${pane}`
    const dictated = home && (await $.fs.exists(dictatedFile)) ? await $.fs.read(dictatedFile).catch(() => undefined) : undefined
    const original = spoken(e.text, typeof dictated === 'string' ? dictated : undefined)
    // What goes on to Claude when nothing is rewritten: the dictation unwrapped.
    const input = original === e.text ? e : { ...e, text: original }
    // What this prompt's model calls spent, logged with it for the usage tab.
    const usage: Spent[] = []
    const log = async (entry: Entry) => {
      const record = { ...entry, ...(usage.length ? { usage } : {}), pane, session: await $.session.id(), cwd: await $.session.cwd(), origin: e.origin.kind }
      await $.process.run([bin, '+sharpen-log'], { stdin: JSON.stringify(record), timeoutMs: 3000 }).catch(() => undefined)
    }

    // Each terminal has its own switch on Wex's bottom bar, off until
    // turned on: the app keeps a file per pane that has it on.
    const off = !(home && (await $.fs.exists(`${support}/sharpener/on/${pane}`)))
    const skip = off ? { rule: 'off', send: original } : skipRule(original, e.origin.kind, e.command !== undefined, e.isMeta === true)
    if (skip) {
      await log({ verdict: 'skipped', original, sent: skip.send, rule: skip.rule })
      return skip.send === original ? next(input) : next({ ...e, text: skip.send })
    }

    // Only the owner's own earlier prompts: Claude's replies can quote
    // pages or files, which must not steer what is sent in the owner's name.
    const recent = await $.session.messages({ last: CONTEXT_TURNS })
    const context = Array.isArray(recent)
      ? recent.filter(m => m.role === 'user' && m.text).map(m => m.text.slice(0, CONTEXT_CHARS)).join('\n\n')
      : ''
    const framed = `${context ? `Their earlier prompts, for reference only (do not rewrite them):\n${context}\n\n` : ''}The prompt:\n${original}`

    const fail = async (error: string, extra: Partial<Entry> = {}) => {
      await log({ verdict: 'failed', original, sent: original, error, ...extra })
      return next(input)
    }

    // Sent off at once, so the pane says so while the model reads.
    const told = log({ verdict: 'checking', original: '', sent: '' })
    const checkStart = await $.clock.now()
    const check = await $.model.complete({ model: CHECK_MODEL, system: CHECK_SYSTEM, prompt: framed, maxTokens: 200, effort: 'low', timeoutMs: CHECK_MS })
    const checkMs = (await $.clock.now()) - checkStart
    if (check.isAnswered) usage.push(spent(CHECK_MODEL, check.usage))
    // What became of it must reach the pane after that.
    await told
    if (!check.isAnswered) return fail(`check: ${check.reason}`, { checkMs })
    const verdict = parseJson(check.text)
    if (!verdict || typeof verdict.slop !== 'boolean') return fail('check: no JSON', { checkMs })
    const tells = strings(verdict.tells).filter(t => TELLS.includes(t))
    if (!verdict.slop) {
      await log({ verdict: 'clean', original, sent: original, tells, checkMs })
      return next(input)
    }

    const rewriteStart = await $.clock.now()
    const maxTokens = REWRITE_TOKENS + Math.ceil(original.length / REWRITE_CHARS_PER_TOKEN)
    const timeoutMs = Math.min(REWRITE_MS_MAX, REWRITE_MS + original.length * REWRITE_MS_PER_CHAR)
    const rewrite = await $.model.complete({ model: REWRITE_MODEL, system: REWRITE_SYSTEM, prompt: `${framed}\n\nIts tells: ${tells.join(', ') || 'unclear'}`, maxTokens, effort: 'low', timeoutMs })
    const rewriteMs = (await $.clock.now()) - rewriteStart
    if (rewrite.isAnswered) usage.push(spent(REWRITE_MODEL, rewrite.usage))
    if (!rewrite.isAnswered) return fail(`rewrite: ${rewrite.reason}`, { tells, checkMs, rewriteMs })
    const result = parseJson(rewrite.text)
    const sent = typeof result?.prompt === 'string' ? result.prompt.trim() : ''
    if (!sent) return fail('rewrite: no prompt', { tells, checkMs, rewriteMs })
    const changed = changedAnchor(original, sent)
    if (changed) return fail(`rewrite: changed ${changed}`, { tells, checkMs, rewriteMs })
    const added = addedAsks(result?.added, sent, original)
    // What it added doesn't count toward what it kept.
    const kept = added.reduce((text, ask) => text.replace(ask.text, ' '), sent)
    if (tooShort(original, kept)) return fail('rewrite: too short', { tells, checkMs, rewriteMs })
    if (sent === original.trim()) {
      await log({ verdict: 'clean', original, sent: original, tells, checkMs, rewriteMs })
      return next(input)
    }

    await log({ verdict: 'rewritten', original, sent, tells, cut: found(result?.cut, original), added, checkMs, rewriteMs })
    return next({ ...e, text: sent })
  })
}
