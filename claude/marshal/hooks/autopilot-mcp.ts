import type { Component } from './autopilot-policy'
import type { Rule } from './autopilot-presets'

// MCP approvals: a remote MCP server asking, through mcpd, whether one tool
// call may go ahead (docs/specs/mcp-integration.md D16). The person granted
// that MCP's data access to no one else, so Autopilot answers one only by a
// rule that names mcp_approval, and only with an exact one-time allow or an
// exact deny. Code enforces it, before and after the model. Pure functions;
// no engine calls.

// The signal is the ask's raised_by marker, "mcp": the platform writes it on
// what mcpd raises and drops any a run puts in its own ask
// (apps/api/internal/engagements/ask_handler.go). inbox_get and
// children_ask_get show it as request.raised_by / raised_by.
//
// mcpd's fixed question (apps/mcps/internal/elicit/asker.go askPayload) is
// only a stricter signal: an ask that reads like an MCP approval without the
// marker may be a run imitating one, and goes to the person.
export const MCP_APPROVAL_QUESTION = 'An MCP server asks for your approval'

// An MCP or tool name Autopilot accepts; anything else matches no rule.
export const MCP_NAME = /^[A-Za-z0-9_.:-]{1,120}$/

// mcp: the MCP name; tool: the tool name, '' when the ask does not show it
// (children_ask_get has no body). valid: false when a name is there but is
// not one Autopilot accepts, or the MCP name is missing.
export type McpApproval = { mcp: string; tool: string; valid: boolean }

type AskLike = { question: string; context: string; raisedBy?: string }

export function looksLikeMcpApproval(ask: AskLike): boolean {
  return (ask.question ?? '').toLowerCase().includes(MCP_APPROVAL_QUESTION.toLowerCase())
}

// The MCP approval an ask is, by the platform's marker only, or undefined.
// The names are read only from mcpd's own fixed text: the question's end, and
// the body's opening sentence (the server's own text follows it).
export function mcpApprovalOf(ask: AskLike): McpApproval | undefined {
  if (ask.raisedBy !== 'mcp') return undefined
  // mcpd writes exactly "**An MCP server asks for your approval: <name>**"
  // (elicit.askPayload); a reader may have dropped the bold. The name is
  // captured whole, never trimmed: "gmail-" is not "gmail". No match: the name
  // is unknown, so no answer rule matches and a protect rule holds.
  const q = /^(\*\*)?An MCP server asks for your approval: ([A-Za-z0-9_.:-]{1,120})\1$/.exec((ask.question ?? '').trim())?.[2] ?? ''
  const body = /^The MCP server `([^`]*)`(?: \(`[^`]*`\))? asks before it carries out the tool `([^`]*)`\./.exec((ask.context ?? '').trim())
  const mcp = q
  const tool = body?.[2] ?? ''
  const valid = MCP_NAME.test(mcp) && (tool === '' || MCP_NAME.test(tool)) && (!body?.[1] || body[1] === mcp)
  return { mcp: valid ? mcp : '', tool: valid ? tool : '', valid }
}

// The only choices Autopilot may send, matched exactly (trimmed, ignoring
// case) on the label the ask shows. Anything else, such as "Always allow this
// tool" or "Allow and don't ask", is never sent; without an exact allow-once,
// Autopilot can only deny or notify. This is the second check: the label is
// all Autopilot sees, and mcpd maps it back to the enum value the server
// paired with it (elicit.ValueFor). So Autopilot also sends only a choice in
// the ask's auto_choices, which mcpd computes from the value AND the label
// (elicit.Challenge.AutoChoices: value words exactly allow once / deny / deny
// once / decline / reject, label saying the same). An ask without
// auto_choices is never answered.
const ALLOW_ONCE = ['allow once', 'allow_once']
const DENY = ["don't allow", 'do not allow', 'deny', 'deny_once', 'decline']

export type ChoiceClass = 'once' | 'deny' | 'other'

export function choiceClass(choice: string): ChoiceClass {
  const n = choice.trim().toLowerCase()
  if (ALLOW_ONCE.includes(n)) return 'once'
  if (DENY.includes(n)) return 'deny'
  return 'other'
}

export function safeChoice(choice: string): boolean {
  return choiceClass(choice) !== 'other'
}

// Exact for an answer rule, like deputies and repositories; a protect rule
// matches ignoring case (wider is safer).
function sameName(list: readonly string[], name: string, exact: boolean): boolean {
  return name !== '' && list.some(x => (exact ? x === name : x.toLowerCase() === name.toLowerCase()))
}

// A component path glob as a matcher: ** any depth, * and ? within one path
// segment; a plain path also matches everything under it.
export function globMatch(glob: string, path: string): boolean {
  const g = glob.replace(/^\.?\//, '')
  if (!/[*?]/.test(g)) return path === g.replace(/\/$/, '') || path.startsWith(g.endsWith('/') ? g : `${g}/`)
  let re = ''
  for (let i = 0; i < g.length; i++) {
    const ch = g[i]!
    if (ch === '*' && g[i + 1] === '*') {
      i++
      if (g[i + 1] === '/') {
        i++
        re += '(?:.*/)?'
      } else re += '.*'
    } else if (ch === '*') re += '[^/]*'
    else if (ch === '?') re += '[^/]'
    else re += ch.replace(/[.+^${}()|[\]\\]/g, '\\$&')
  }
  return new RegExp(`^${re}$`).test(path)
}

type Files = { repo: string; paths: string[] }[] | 'unreadable' | undefined

// Whether a protect rule's components cover the run's work, failing closed:
// files not read, or a component the policy does not have, count as covered.
function touches(names: readonly string[], components: readonly Component[], files: Files): boolean {
  if (!Array.isArray(files)) return true
  return names.some(n => {
    const c = components.find(x => x.name === n)
    if (!c) return true
    return files.some(f => (!c.repo || c.repo === f.repo) && f.paths.some(p => c.paths.some(g => globMatch(g, p))))
  })
}

// Whether a rule reaches this MCP approval by what code can check. An answer
// rule must name mcp_approval in its kinds; a protect rule also reaches it
// with no kinds (any question). Each scope set must hold: deputies,
// repositories, MCPs, tools; for a protect rule also the words it mentions
// and its components (matched on the run's PR files, failing closed).
export function mcpRuleCovers(
  r: Rule,
  m: McpApproval,
  ask: { deputy: string; repos: readonly string[]; question?: string; context?: string; runTitle?: string; choices?: readonly string[]; files?: Files },
  components: readonly Component[] = [],
): boolean {
  if (!m.valid) return false
  const named = !!r.kinds?.includes('mcp_approval')
  if (r.action === 'answer' ? !named : !(named || !r.kinds?.length)) return false
  // A protect rule fails closed: an unknown deputy, or a run with no known
  // repository yet (no pull request), may be the one it protects. An answer
  // rule needs a positive match.
  const protect = r.action === 'protect'
  if (r.deputies?.length && !r.deputies.includes(ask.deputy) && !(protect && !ask.deputy)) return false
  if (!protect && r.repos?.length && (ask.repos.length === 0 || !ask.repos.every(x => r.repos!.includes(x)))) return false
  if (protect && r.repos?.length && ask.repos.length > 0 && !ask.repos.some(x => r.repos!.includes(x))) return false
  // An answer rule needs the name shown and matching. A protect rule fails
  // closed: a name the ask does not show (a space's children_ask_get has no
  // body; "a tool call") may be the one it protects.
  const scoped = (list: readonly string[] | undefined, name: string) => !list?.length || (r.action === 'protect' && name === '') || sameName(list, name, r.action === 'answer')
  if (!scoped(r.mcps, m.mcp)) return false
  if (!scoped(r.tools, m.tool)) return false
  if (r.action === 'protect' && r.mentions?.length) {
    const text = [ask.runTitle ?? '', ask.question ?? '', ask.context ?? '', ...(ask.choices ?? [])].join('\n').toLowerCase()
    if (!r.mentions.some(w => text.includes(w.toLowerCase()))) return false
  }
  if (r.action === 'protect' && r.components?.length && !touches(r.components, components, ask.files)) return false
  return true
}

// The approval in words, with validated names only.
export function mcpWords(m: McpApproval): string {
  if (!m.valid) return 'an MCP server whose name Autopilot does not accept'
  return `MCP server ${m.mcp}${m.tool ? `, tool ${m.tool}` : ''}`
}
