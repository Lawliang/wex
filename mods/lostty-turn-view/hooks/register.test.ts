import { expect, test } from 'claude-code/testing'

// The engine beneath the mod: a Lostty pane, the view on unless `off` is there.
function pane(on: any, { off = false, surface = '1' } = {}) {
  on('env.get', (_: any, e: any) => ({ value: { LOSTTY_SURFACE: surface, HOME: '/h' }[e.name as string] }))
  on('fs.exists', () => ({ value: off }))
  on('session.info', () => ({ value: { isScreenReader: false } }))
}
const bash = (id: string, output: unknown, more = {}) => ({
  plugin: 'lostty-turn-view', surface: 'terminal' as const, component: 'ToolUse' as const, requestId: id,
  props: { tool_use_id: id, tool: 'Bash', input: { command: 'make', description: 'Build the app' }, output, isRunning: false, isErrored: false, isInterrupted: false, isExpanded: false, ...more },
})
async function words($: any, node: any): Promise<string> {
  const ui = await $.ui.mount(node)
  const found = await ui.find({ type: 'Text', text: /\S/ })
  await ui.unmount()
  return found?.text ?? ''
}

test('a step is its own words, and a failure says so', async ($: any, on: any) => {
  pane(on)
  expect(await words($, bash('a', { stdout: 'ok', stderr: '' }))).toContain('Build the app')
  const ui = await $.ui.mount(bash('b', 'Exit code 2\nmake: *** [all] Error 1', { isErrored: true }))
  expect((await ui.find({ type: 'Text', text: /failed/ }))?.text).toContain('failed')
  await ui.unmount()
})

test('outside Lostty, switched off, or opened with ctrl+o, Claude Code draws', async ($: any, on: any) => {
  pane(on, { off: true })
  on('ui.render', ($: any, e: any) => $.ui.resolve(e).Text({ children: 'engine' }))
  expect(await words($, bash('c', { stdout: 'ok', stderr: '' }))).toBe('engine')
  expect(await words($, bash('d', { stdout: 'ok', stderr: '' }, { isExpanded: true }))).toBe('engine')
})
