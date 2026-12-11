import type { Register } from 'claude-code'
import { closing, line, lines, type Call, type Line } from './steps.ts'

// Lostty's turn view. Between your request and the answer, each step of
// Claude's shows as one plain line: its own description, the file it changed,
// and a word only when something needs an eye. Commands, diffs and output
// stay behind ctrl+o. The turn ends with what changed and what failed.
// It only draws rows: it never touches the reply as it streams, the tools or
// what Claude remembers, so a fault here costs a plain row and nothing else.
// Design: docs/superpowers/specs/2026-12-11-lostty-turn-view-design.md

// The engine's own drawing says more, or asks you something.
const UNTOUCHED = new Set(['AskUserQuestion', 'ExitPlanMode', 'TodoWrite'])

// How Claude is asked to describe its steps: the line shows its words, so
// they say why as well as what. A session that leaves one description out
// leaves them all out, so it says "from the first".
const DESCRIBE = `The user follows your work in Lostty, which shows each of your tool calls as one line: the call's \`description\`. Give every Bash call a description, from the first one on: the step, a comma, then the reason in a few words. At most 70 characters, plain words, no paths or flags. For example: "Run the login tests, to see if the fix holds".`

// Off until a session starts in a Lostty pane with the view on.
let isOn = false
// Turns so far, and each call with the turn it came in: rows are drawn again
// on a resize or a resume, and an old one must not join this turn.
let turns = 0
const calls = new Map<string, Call & { turn: number }>()
// Each turn's closing line, kept as it was first drawn.
const closings = new Map<string, string>()
// The messages seen, yours and Claude's, and those of Claude's a step
// followed: notes on the way, not the answer.
const texts = new Set<string>()
const notes = new Set<string>()
let latest: string | undefined
// The first step right under your request has a blank line above it.
let isFresh = false
const openers = new Set<string>()

async function look($: any) {
  const [pane, home, info] = await Promise.all([$.env.get('LOSTTY_SURFACE'), $.env.get('HOME'), $.session.info()])
  isOn = Boolean(pane && home) && !info?.isScreenReader
    && !(await $.fs.exists(`${home}/Library/Application Support/Lostty/turn-view/off`))
}
const draws = (e: any) => isOn && e.surface === 'terminal' && !e.props.isExpanded

// A step came: the text before it was a note.
function stepped($: any, all: Call[]) {
  const isNew = all.some(c => !calls.has(c.id))
  for (const call of all) calls.set(call.id, { ...call, turn: calls.get(call.id)?.turn ?? turns })
  if (!isNew) return
  if (isFresh) openers.add(all[0]!.id)
  isFresh = false
  if (latest === undefined) return
  notes.add(latest)
  latest = undefined
  $.ui.invalidate('ui.render')
}

function draw($: any, e: any, all: Line[], isOpener: boolean) {
  const { Box, Text } = $.ui.resolve(e)
  const rows = all.map(l => {
    const bad = l.state === 'failed'
    const tail = [l.facts, l.heed, l.state].filter(Boolean)
    return Box({
      flexDirection: 'column',
      children: [
        Box({
          flexDirection: 'row',
          children: [
            Box({ width: 4, flexShrink: 0, children: Text({ color: 'warning', children: l.heed ? '  ▎' : ' ' }) }),
            Box({ flexShrink: 1, children: Text({ color: 'inactive', wrap: l.isRaw ? 'truncate-end' : 'wrap', children: l.isRaw ? `$ ${l.label}` : l.label }) }),
            ...(tail.length ? [Box({
              flexShrink: 0, marginLeft: 2,
              children: Text({ children: [
                l.facts ? Text({ color: 'inactive', children: l.facts }) : '',
                l.facts && (l.heed || l.state) ? '  ' : '',
                l.heed ? Text({ color: 'warning', children: l.heed }) : '',
                l.heed && l.state ? '  ' : '',
                l.state ? Text({ color: bad ? 'error' : 'inactive', bold: bad, children: l.state }) : '',
              ].filter(Boolean) }),
            })] : []),
          ],
        }),
        ...(bad && l.why ? [Box({ marginLeft: 6, children: Text({ color: 'error', maxLines: 2, children: l.why }) })] : []),
      ],
    })
  })
  return Box({ flexDirection: 'column', marginTop: isOpener ? 1 : 0, children: rows })
}

const callOf = (p: any): Call => ({
  id: String(p.tool_use_id ?? ''), tool: p.tool, input: p.input, output: p.output,
  isRunning: p.isRunning, isErrored: p.isErrored, isInterrupted: p.isInterrupted,
})

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await look($).catch(() => undefined)
    return next(e)
  })
  on('turn.start', async ($, e, next) => {
    if (!(e as any).agentId) {
      turns += 1
      latest = undefined
      await look($).catch(() => undefined)
    }
    return next(e)
  })
  on('prompt.compose', async ($, e, next) => {
    const result = await next(e)
    if (!isOn) return result
    return { sections: [...result.sections, { id: 'lostty-turn-view:describe', text: DESCRIBE, scope: 'session' as const }] }
  })

  on('ui.render', { component: 'UserMessage' }, ($, e, next) => {
    if (!texts.has(e.requestId)) {
      texts.add(e.requestId)
      isFresh = true
      latest = undefined
    }
    return next(e)
  })
  on('ui.render', { component: 'ToolUse' }, ($, e, next) => {
    if (!draws(e) || UNTOUCHED.has(e.props.tool)) return next(e)
    const call = callOf(e.props)
    stepped($, [call])
    return draw($, e, [line(call)], openers.has(call.id))
  })
  on('ui.render', { component: 'ToolGroup' }, ($, e, next) => {
    if (!draws(e)) return next(e)
    const { calls, isCallsOnly } = e.props
    // Only thinking: "Thought for 2s" says nothing you need.
    if (!calls.length) return $.ui.resolve(e).Box({})
    const own = calls.map(callOf)
    if (isCallsOnly === false && !own.some(c => c.isErrored || c.isInterrupted)) return next(e)
    stepped($, own)
    return draw($, e, lines(own), openers.has(own[0]!.id))
  })
  on('ui.render', { component: 'ToolResult' }, ($, e, next) => {
    if (!draws(e) || UNTOUCHED.has(e.props.tool)) return next(e)
    return $.ui.resolve(e).Box({})
  })
  on('ui.render', { component: 'ToolProgress' }, ($, e, next) => (isOn ? $.ui.resolve(e).Box({}) : next(e)))

  on('ui.render', { component: 'AssistantMessage' }, async ($, e, next) => {
    if (!isOn || e.surface !== 'terminal') return next(e)
    if (!notes.has(e.requestId)) {
      if (!texts.has(e.requestId)) latest = e.requestId
      texts.add(e.requestId)
      isFresh = false
      return next(e)
    }
    const { Box, Markdown, Text } = $.ui.resolve(e) as any
    // The mark Claude Code puts on its own shortened notes stays.
    return Box({ flexDirection: 'column', marginTop: 1, marginLeft: 2, children: [
      Markdown({ text: e.props.text.trim() }), ...(e.props.isSummary ? [Text({ color: 'inactive', children: '· shortened by Claude Code' })] : []),
    ] })
  })

  on('ui.render', { component: 'TurnDuration' }, async ($, e, next) => {
    // Waiting on its agents: Claude Code says for how many.
    if (!draws(e) || e.props.waitingFor) return next(e)
    if (!closings.has(e.requestId)) {
      const own = [...calls.values()].filter(c => c.turn === turns)
      // No steps, or a conversation opened again: Claude Code's own line.
      if (!turns || !own.length) return next(e)
      const at = new Date(await $.clock.now()).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' })
      closings.set(e.requestId, closing(e.props.durationMs, at, own))
    }
    const { Box, Text } = $.ui.resolve(e)
    return Box({ marginTop: 1, marginLeft: 2, children: Text({ color: 'inactive', children: closings.get(e.requestId)! }) })
  })
}
