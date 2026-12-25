import { atom, read, update } from 'claude-code'
import type { EngineInterface } from 'claude-code'

import type { InspectorTab } from '../types'
import { EMPTY_INSPECTOR } from './atoms'
import { ToolError } from './fleet-model'
import { callJson } from './fleet-poll'
import { format, pendingCount, tabSpec, type TabId } from './space-model'

const inspectorAtom = atom({ plugin: 'marshal', key: 'inspector' } as const, EMPTY_INSPECTOR, { shape: 'inspector-1' })
const tabAtom = atom({ plugin: 'marshal', key: 'tab' } as const, 'overview')

const NO_SELF_SCOPE = 'The space needs the marshal-orchestration package with the self scope.'
// The refusals of the server's self guards and tool gate. It audits them, so
// the same call is not sent again until the person asks. Any other error may
// pass (a failed space lookup is also worded "not found") and backs off.
const REFUSAL = /^(space|run) "[^"]*" not found|^refused \(|^refused: this run belongs|^spaces are not available|^this (space|session) has no run/i
const MAX_GAP_MS = 10 * 60_000

// Reads that failed, by tool: how many times in a row, whether the server
// refused, and when to send it again (never, for a refusal).
const held = new Map<string, { failures: number; isRefused: boolean; until: number }>()

// The person asked, or the server changed: every read may be sent again.
export function releaseHeld(): void {
  held.clear()
}

async function readTab($: EngineInterface, server: string, id: TabId, spaceReads: boolean, pollMs: number): Promise<InspectorTab> {
  const spec = tabSpec(id, spaceReads)
  const now = await $.clock.now()
  try {
    const lines = format(id, await callJson($, server, spec.tool, spec.args), now)
    held.delete(spec.tool)
    return { lines, error: '', readAt: now }
  } catch (err) {
    const error = err instanceof Error ? err.message : String(err)
    const failures = (held.get(spec.tool)?.failures ?? 0) + 1
    const isRefused = err instanceof ToolError && REFUSAL.test(error)
    // The gap doubles, in polls. Half a poll less, so a timer that fires a
    // moment early does not add a whole interval.
    const until = isRefused ? Infinity : now + Math.min(pollMs * 2 ** (failures - 1), MAX_GAP_MS) - pollMs / 2
    held.set(spec.tool, { failures, isRefused, until })
    return { lines: [], error, readAt: now }
  }
}

// inspect_self is off: there is nothing to read.
export async function showNoSelfScope($: EngineInterface): Promise<void> {
  await update($, inspectorAtom, prev => ({
    spaceId: prev.spaceId,
    problem: `This Marshal server does not serve this space's own data. ${NO_SELF_SCOPE}`,
    tabs: {},
  }))
  $.ui.status(undefined)
}

// Read the overview, the requests (the status line counts pending ones), and
// the open tab. Other tabs are read when opened.
export async function pollInspector($: EngineInterface, server: string, spaceReads: boolean, pollMs: number): Promise<void> {
  const open = tabSpec(await read($, tabAtom)).id
  const wanted = Array.from(new Set<TabId>(['overview', 'requests', open]))
  const now = await $.clock.now()
  const due = wanted.filter(id => (held.get(tabSpec(id, spaceReads).tool)?.until ?? 0) <= now)
  const fresh = await Promise.all(due.map(async id => [id, await readTab($, server, id, spaceReads, pollMs)] as const))
  await update($, inspectorAtom, prev => {
    const tabs = { ...prev.tabs }
    for (const [id, tab] of fresh) tabs[id] = tab
    // Every tab failing: the whole pane says why.
    let problem = ''
    if (wanted.every(id => tabs[id]?.error)) {
      const error = tabs[wanted[0]!]?.error
      problem = wanted.every(id => held.get(tabSpec(id, spaceReads).tool)?.isRefused)
        ? `This Marshal server does not serve this space's own data: ${error}. ${NO_SELF_SCOPE} Run /marshal-space to try again.`
        : `Cannot read this space from Marshal: ${error}. Retrying; /marshal-space tries now.`
    }
    return { spaceId: prev.spaceId, problem, tabs }
  })
  const state = await read($, inspectorAtom)
  if (state.problem) {
    $.ui.status(undefined)
    return
  }
  const pending = pendingCount(state.tabs.requests?.lines ?? [])
  const title = state.tabs.overview?.lines[0]?.text ?? 'space'
  $.ui.status(`${title}${pending > 0 ? ` · ◆ ${pending} request${pending > 1 ? 's' : ''} pending` : ''}`)
}
