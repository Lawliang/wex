import { expect, test } from 'claude-code/testing'
import { closing, heed, line, lines, type Call } from './steps.ts'
import { verdict } from './verdict.ts'

const call = (tool: string, input: unknown, more: Partial<Call> = {}): Call =>
  ({ id: Math.random().toString(), tool, input, output: '', isRunning: false, isErrored: false, isInterrupted: false, ...more })
const bash = (command: string, stdout = '', description?: string, more: Partial<Call> = {}) =>
  call('Bash', { command, description }, { output: { stdout, stderr: '' }, ...more })

test('a step shows its description, and nothing when it went fine', () => {
  expect(line(bash('ls -la', 'a\nb', 'List the files'))).toEqual({ label: 'List the files', facts: undefined, heed: undefined })
})

test('a command with no description shows itself', () => {
  expect(line(bash('git status --short'))).toMatchObject({ label: 'git status --short', isRaw: true })
})

test('a failed build behind a pipe is failed, with the line that says why', () => {
  const out = 'CompileSwift A.swift\n/r/Bar.swift:5:1: error: cannot find \'edge\' in scope\n** BUILD FAILED **'
  expect(line(bash('xcodebuild build 2>&1 | tail -20', out, 'Build the app'))).toMatchObject({ state: 'failed', why: "/r/Bar.swift:5:1: error: cannot find 'edge' in scope" })
})

test('a search that finds nothing, and a log that mentions failures, stay quiet', () => {
  expect(line(bash('grep -rn nothere .', '', 'Look for it', { isErrored: true, output: 'Error: Exit code 1' })).state).toBe(undefined)
  expect(line(bash('cat build.log', '** BUILD FAILED **', 'Read the log')).state).toBe(undefined)
})

test('a run that failed and then passed is fine; another runner does not clear it', () => {
  expect(verdict({ tool: 'Bash', command: 'swift test; swift test', output: 'Test run with 3 tests failed after 1s\nTest run with 3 tests passed after 1s' }).state).toBe('fine')
  expect(verdict({ tool: 'Bash', command: 'python3 -m unittest', output: 'FAILED (failures=1)\nOKAY then' }).state).toBe('failed')
})

test('a refusal, a stop and a file Claude reads again are not failures', () => {
  const no = "The user doesn't want to proceed with this tool use. The tool use was rejected"
  expect(line(bash('rm a', '', 'Remove it', { isErrored: true, output: no })).state).toBe('refused')
  expect(line(bash('sleep 9', '', 'Wait', { isInterrupted: true })).state).toBe('stopped')
  expect(line(call('Edit', { file_path: '/r/a.ts' }, { isErrored: true, output: '<tool_use_error>String to replace not found in file.</tool_use_error>' })).state).toBe(undefined)
})

test('a step sent to the background says started, as its row cannot change later', () => {
  expect(line(bash('make', '', 'Build', { output: { stdout: '', stderr: '', backgroundTaskId: 'b1' } })).state).toBe('started')
  expect(line(call('Agent', { description: 'Read the docs' }, { output: { status: 'async_launched' } }))).toMatchObject({ label: 'Agent: Read the docs', state: 'started' })
})

test('what reaches past the code is named, wherever it sits in the command', () => {
  const of = (command: string) => heed('Bash', { command })
  expect(of('git commit -m "hi" && rm -rf src/important')).toBe('deletes')
  expect(of('rm foo.swift')).toBe('deletes')
  expect(of('git push')).toBe('pushes')
  expect(of('git push --force origin main')).toBe('force-pushes')
  expect(of('git push origin --delete old')).toBe('deletes')
  expect(of('grep KEY .env')).toBe('reads a key')
  expect(of('xcrun devicectl device install app --device X a.ipa')).toBe('your phone')
  expect(of('open -n /tmp/A.app')).toBe('opens a window')
  expect(of('brew install jq')).toBe('installs')
  expect(heed('SendMessage', { to: 'wt-3' })).toBe('messages wt-3')
  expect(heed('Read', { file_path: '/r/.env' })).toBe('reads a key')
})

test('talking about a delete, or clearing a trial folder, is not one', () => {
  const of = (command: string) => heed('Bash', { command })
  expect(of('echo "rm -rf /"')).toBe(undefined)
  expect(of("cat <<'EOF'\nrm -rf src\nEOF")).toBe(undefined)
  expect(of('rm -rf /tmp/x/build 2>/dev/null')).toBe(undefined)
  expect(of('open -g a.html')).toBe(undefined)
  expect(of('cat .env.example')).toBe(undefined)
})

test('a change names its file and lines, once', () => {
  const diff = { changedFiles: ['/r/Bar.swift'], changedLines: [{ added: 4, removed: 2 }], files: [], moreFiles: 0 }
  expect(line(bash('sed -i s/a/b/ Bar.swift', '', 'Move the edge', { output: { stdout: '', stderr: '', bashEditDiff: diff } })).facts).toBe('Bar.swift +4 −2')
  const edit = call('Edit', { file_path: '/r/Bar.swift' }, { output: { filePath: '/r/Bar.swift', structuredPatch: [{ lines: ['+a', '-b', ' c'] }] } })
  expect(line(edit)).toMatchObject({ label: 'Edit Bar.swift', facts: '+1 −1' })
})

test('plain reads in a row share a line', () => {
  const read = (f: string) => call('Read', { file_path: `/r/${f}` })
  expect(lines([read('a.ts'), read('b.ts'), bash('ls', '', 'List'), read('c.ts')]).map(l => l.label)).toEqual(['Read a.ts, b.ts', 'List', 'Read c.ts'])
})

test('the closing line names what changed and what failed', () => {
  const edit = call('Edit', { file_path: '/r/Bar.swift' }, { output: { filePath: '/r/Bar.swift', structuredPatch: [] } })
  const bad = bash('zig build', 'error: nope', 'Build it')
  expect(closing(272000, '2:41 PM', [edit, bad])).toBe('4m 32s, done 2:41 PM · Bar.swift changed · failed once: Build it')
  expect(closing(900, '2:41 PM', [])).toBe('1s, done 2:41 PM')
})
