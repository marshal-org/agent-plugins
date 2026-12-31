import type { EngineInterface } from 'claude-code'

import type { AutopilotAsk } from '../types'
import type { ReadRequest } from './autopilot-investigate'
import { dataDir, readText, writePrivate } from './autopilot-files'
import type { JournalEntry } from './autopilot-journal'

// Where Autopilot is with each open question, for the question's own card:
// in line, being checked (and what it reads now), waiting on a condition, or
// not handled and why.

// The guard's reason when the person's own merge bar does not hold. It names
// no condition, so the status adds the decision's reasoning, which does.
export const MERGE_BAR_UNMET = 'your merge bar is not met yet'

export function askKey(server: string, askId: string): string {
  return `${server} ${askId}`
}

const NAME = /^[A-Za-z0-9_.-]+\/([A-Za-z0-9_.-]+)$/
const PATH = /^[A-Za-z0-9_./-]{1,300}$/

// What a read is, in words. The arguments come from the model, so only ones
// of the expected form are shown.
export function readWords(req: ReadRequest): string {
  const a = (req.args && typeof req.args === 'object' ? req.args : {}) as Record<string, unknown>
  const repo = typeof a.repo === 'string' ? (NAME.exec(a.repo)?.[1] ?? '') : ''
  const n = Number(a.number)
  const ref = repo && Number.isInteger(n) && n > 0 ? ` ${repo}#${n}` : ''
  switch (req.tool) {
    case 'issue':
      return `reading issue${ref}`
    case 'pr':
      return `reading pull request${ref}`
    case 'pr_diff':
      return `reading the diff of pull request${ref}`
    case 'pr_checks':
      return `reading the checks of pull request${ref}`
    case 'file':
      return `reading ${typeof a.path === 'string' && PATH.test(a.path) ? a.path.split('/').pop() || 'a file' : 'a file'}`
    case 'run':
      return 'reading the run'
    case 'run_logs':
      return "reading the run's output"
    case 'message_run':
      return 'messaging the run'
  }
  return 'deciding'
}

// The status a journaled decision leaves on its question. The times apply to
// a waiting one: when it is checked again, and when it goes to the person.
export function settled(j: JournalEntry, times: { nextAt: number; yoursAt: number }): AutopilotAsk {
  switch (j.outcome) {
    case 'waiting':
      return { phase: 'waiting', text: j.reason === MERGE_BAR_UNMET && j.reasoning ? `${j.reason}: ${j.reasoning}` : j.reason, ...times }
    case 'answered':
      return { phase: 'answered', text: j.answer }
    case 'answered_elsewhere':
      return { phase: 'closed', text: j.reason }
    case 'would_answer':
      return { phase: 'would_answer', text: j.answer }
    default:
      return { phase: 'yours', text: j.reason || 'no rule covers it' }
  }
}

// The session that leads writes the statuses to a file, so the panes of the
// sessions that stand by show them too. Written only when they change.
type Shared = { id: string; asks: Record<string, AutopilotAsk> }

async function sharedPath($: EngineInterface): Promise<string> {
  return `${await dataDir($)}/asks.json`
}

export async function share($: EngineInterface, id: string, asks: Record<string, AutopilotAsk>): Promise<void> {
  try {
    await writePrivate($, await sharedPath($), JSON.stringify({ id, asks } satisfies Shared))
  } catch {
    // Best effort: the other panes then say which session runs Autopilot.
  }
}

// The statuses the leading session wrote; undefined when the file is another
// session's (or the leader's plugin is too old to write it).
export async function readShared($: EngineInterface, leaderId: string): Promise<Record<string, AutopilotAsk> | undefined> {
  try {
    const v = JSON.parse((await readText($, await sharedPath($))) ?? '') as Partial<Shared>
    return leaderId && v.id === leaderId && v.asks && typeof v.asks === 'object' ? v.asks : undefined
  } catch {
    return undefined
  }
}
