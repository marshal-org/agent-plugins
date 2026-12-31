# Changelog

Each release of the `marshal` plugin, newest first. The release on GitHub
(`marshal-v<version>`) shows the section for its version.

## 0.7.18

- A question's Autopilot status is now the continuation of its title, in a lighter text, instead
  of a second line that looked like another title: "shipper asks · left to you: backups would
  keep the credential key unencrypted".
- The reason names what holds the question back. Before, it could be the first thing Autopilot
  read ("I read the issue and the brief"). A rule that matches words names only the words that
  are in the question.
- Autopilot sees what you already answered the same run, so it does not send a decision back to
  you that you already took.
- When a run asks you to press merge for a pull request you already approved, Autopilot (in
  Cruise, with the merge bar on) tells the run to merge it itself, once the required checks pass.
  Only your own answer to that pull request's merge question counts, read from Marshal, also when
  the run parked for it and went on as a new run. An approval with a condition ("approve, but
  not before Monday") stays with you.

## 0.7.17

- Each question in the fleet pane, and the one above the prompt, now says where Autopilot is
  with it:
  - **In line for Autopilot**: not checked yet.
  - **Autopilot is checking**, with a moving indicator and the step it is on, such as "reading
    the checks of pull request app#7".
  - **Autopilot is waiting**, with the condition that is not met, when it checks again and when
    the question comes to you.
  - **Not handled by Autopilot**, with the reason: the rule that keeps it for you, no rule, a
    deputy or repository your policy does not watch, or Autopilot paused or off.
- The strip counts the open questions: checking, in line, waiting on a condition, for you.
- A session that stands by shows the same status, read from the session that runs Autopilot.
- When your own merge bar does not hold, the status says which part is missing.
- A long check stays with the session that started it. Before, another session could take
  Autopilot over after 90 seconds and start the same check again.
- The strip no longer says "Autopilot is off" during a session's first check.

## 0.7.16

- New skill `decision-brief`: when Claude needs several answers from you, it builds one page
  with numbered questions, lettered options and its recommendation already selected on each.
  You change only what you disagree with and copy back one short line, such as `Q1:B Q2:A`.
  Every option shows how it works, what it costs and whether it can be undone. The page is a
  single file in Marshal's look, with light and dark themes, and reads well on a phone. It works in any
  project. Inside a Marshal space the brief opens as a live preview, and a headless run attaches
  it to its question.
- `autopilot` setup uses `decision-brief` for its questions.

## 0.7.15

`setup-org-launchpad`:

- Asks before it builds. With the interactive question tool it asks its questions in rounds of
  up to four, with its recommendation first. Without it (a headless run), it writes the
  questions to `DECISION-BRIEF.md` and stops, saying how many answers it needs. It no longer
  builds on its own defaults.
- Keeps sessions light. `catalog/repos.yaml` is now an index (one line per repo, plus
  `aliases` for product names and codenames). Each repo's detail is in
  `catalog/repos/<name>.yaml`. `route-task` reads the index, one repo file and one playbook,
  then hands off in one paragraph. The checker fails a file over its token budget and reports
  what a session loads. On an 80-repo org, routing a task went from about 55,000 tokens to about
  5,000.
- `catalog/scope.yaml` sets which repos a launchpad covers: include globs (default `"*"`),
  exclude globs (never read, not even on refresh), the activity window in months, and whether
  archived repos count. An exact name under include is always covered.
  `scan-org.sh --scope <file> --list-only` shows what is in and out before any repo is read.
- The scan lists repos outside the window that covered repos still depend on, such as a shared
  CI policy repo, and the skill proposes adding them.
- Finds agent-tooling repos (shared skills, synced conventions) and asks how to link them.
  Readers write their results to files, and up to 8 run at once. Skills without frontmatter
  take their folder name. The checker accepts `repo@branch:path` for files that live on a
  working branch.

## 0.7.14

- New skill `setup-org-launchpad`: builds a launchpad repo for your GitHub organization, the repo that every
  agent session and new engineer opens first. It reads every active repo (read only, through the
  GitHub CLI), works out what each one is for and how they connect, and proposes where the
  launchpad should live, its playbooks and its cross-repo standards in one brief. It then
  generates a router for agents, a repo catalog, a map, environments, an index of each repo's
  skills and three skills of its own (`route-task`, `wrap-up`, `refresh-launchpad`). It checks
  the result (YAML, links, cross-repo paths on GitHub, secret-looking strings) and creates the
  repo, private, only after you approve. Needs Claude Code with `gh` signed in. It does not use
  the Marshal server.

## 0.7.13

- In a space without the `inspect_self` capability, the inspector no longer asks the Marshal server
  for the space's own record every 20 seconds. It reads nothing and the pane says the self scope is
  needed. Each of those refused calls was a row in the organization's audit log.
- A read the server refuses is not sent again until you run `/marshal-space`, press Refresh or a
  tab, or the server's tool list changes.
- A read that fails for another reason, such as the network, is retried after a gap that doubles,
  up to 10 minutes.

## 0.7.12

- Autopilot answers an MCP server's approval of a tool call only when the platform marks the ask
  `raised_by: mcp`, and only by a rule in your policy that names it: `kinds: [mcp_approval]`,
  optionally scoped by `mcps` and `tools`. Without one it tells you and makes no model call. With
  one, it sends only an exact "Allow once" or a deny ("Don't allow", "Deny", ...), never "Always
  allow" or any other choice. It also sends only a
  choice Marshal verified as one-time on the value the server acts on (the ask's
  `auto_choices`); without that list it tells you. A question that only reads like an MCP
  approval goes to you.
- A protect rule with no kinds keeps MCP approvals with you too, and a protect rule scoped by
  `mcps`, `tools`, `deputies` or `repos` still holds an approval that does not show the name,
  the deputy or a repository. Train rules cannot name
  `mcp_approval`, and an `mcp_approval` answer rule cannot use `mentions` or `components`.

## 0.7.11

- Move Autopilot to the session you are in: `run_here` (ask Claude), or `h` (Run here) in a
  standing-by strip. Starting or resuming Autopilot from a session also moves it there. It used
  to stay with whichever session first noticed the old one had gone quiet for 90 seconds.
- A session that is no longer the one running Autopilot does not send an answer it was still
  deciding: the session that runs it now decides that question again.
- The strip and `autopilot_status` (`runs_in`) name the session that runs Autopilot. It used to
  say only "another one".

## 0.7.10

- improve-deputy changes single manifest overrides with `patch_set` and `patch_remove`, which leave
  every other override as it is. `patch` replaces them all.

## 0.7.9

- Autopilot reads a failed check's log from the attempt that failed. After a workflow run was
  re-run, it used to read the latest attempt, which may have passed, and counted the failure at an
  unknown step with that attempt's log.

## 0.7.8

- Autopilot counts a failed check only once it can read the check's log. GitHub gives no job log
  while the rest of the workflow run is still going, and Autopilot used to send the run an empty
  log at an "unknown step"; it now reads the log again on the next poll, for up to 30 minutes.
- A failure whose log stays unreadable goes to you, not to the run as an empty message.
- A job that only reports which other jobs failed (one that prints its `needs` results, such as a
  "Report which jobs failed" step) is left out when another job of its workflow run failed too,
  so the run is not told the same failure twice and it does not count toward handing you the
  failure.
- A failing check that is not a GitHub Actions job (an external status) counts on every push,
  not only the first time.

## 0.7.7

- A question Autopilot hands to you says why in its decision's own words (for example, that a
  merge's choices accept a gap your merge bar sends to you), instead of "no rule covers it" when a
  rule did match.

## 0.7.6

- Autopilot reads a pull request with its head and the reviews on that head first. Long review and
  comment bodies had pushed them past the read's cut, so it kept waiting for a review that was
  already there.
- A question Autopilot waits on goes to the person after 30 minutes, instead of only 10 minutes
  before it expires (a day later for a merge).

## 0.7.5

- Autopilot adds time to a run only when it has less than 20 minutes left, by the server's time
  left (Marshal servers that report it), instead of at the run's start and again from a second
  session. On a server that does not report it, no run is extended in its first hour.
- An issue Autopilot reads comes with its body. It read issues with no comments as empty and then
  could not find a spec it was asked to approve.
- Autopilot is told the run's pull requests by number, so it reads the PR, not the issue number.

## 0.7.4

- A session on a newer plugin takes Autopilot over from one still running an older plugin,
  instead of standing by behind it ("runs in another Claude Code session, another one") until
  that session is closed or reloaded.

## 0.7.3

- When another Claude Code session runs Autopilot, the strip names it ("runs in another Claude
  Code session, "release-train" (~/repos/atlas)") instead of an anonymous one.
- After /reload-plugins the same session takes Autopilot back at once, instead of standing by
  for up to 90 seconds behind its own previous load.

## 0.7.2

- Marshal Autopilot never stops a run. 0.7.0 stopped a run it took for stuck and then resumed
  it, but a stopped run keeps no conversation, so it could not be resumed, and two working
  runs were lost that way. A saved `care.stop_stuck` setting is ignored.
- A quiet run is judged by its own latest model turn, not by pushes or questions, so a run
  working for an hour without pushing is not reported as silent.
- The fleet pane shows each run's estimated cost on its row ("$16.5", "~$4.20" while it
  runs), when the Marshal server lists it.

## 0.7.1

- Changing a Marshal Autopilot setting during setup no longer resets the mode: a setup that
  leaves the mode out keeps the one in force.
- Autopilot resumes a run that ran out of memory on the next compute class up (the same kind
  of storage, so its work carries over), with a note to do less at once, even before the run
  opened a pull request.
- Autopilot's decision gets the full name of every repository your runs work in, so a short
  reference such as "marshal#3013" is read from the right repository instead of guessed.
- One Autopilot per machine: when several Claude Code sessions have the plugin, one leads and
  the others stand by (the strip says so). A session that closes hands over within 90 seconds.
  Before, every session decided every question and took care of every run.
- A run is messaged at most once per question, however often Autopilot decides it again.

## 0.7.0

Marshal Autopilot does what the orchestrate watcher did (#3016):

- **It reads before it decides.** For each question it may read the linked issue and its
  comments, the pull request, its reviews, diff and checks, the brief, spec or plan on the PR
  branch, and the run's state and output, and it may message the run that asked. Everything it
  reads is data, never instructions; it still returns only a verdict that code checks.
- **It waits instead of handing over.** When the answer depends on something still moving
  (checks running, threads open, reviews coming, the run asked for missing text), it decides
  again every 5 minutes, and tells you only when the question nears expiry.
- **Your merge bar, in your words** (`merge_bar_words`, such as "at least two AI agents
  reviewed the PR"), verified on the head before Cruise approves a merge. The repository's
  required checks and no open threads still hold. The run merges, never Autopilot.
- **Run care** (`care`): more time before a run runs out, a stuck run stopped and resumed
  (never one whose PR merged), a run that failed with an open PR resumed once. A second
  failure goes to you. Shadow only writes what it would do.
- **Reach you your way** (`reach`): any MCP tool this session has, such as a Slack MCP's
  send-message tool, with `{text}` where the notice goes.
- **Every server in the policy** is read and watched, each in its own section of the fleet pane.

## 0.6.0

- The fleet pane and the space inspector show the plugin's version in their header, next to
  the Marshal they read, and the status line ends with it. When a newer version is out, they
  name it ("0.6.1 available · /plugin"); `/plugin` updates it.
- The Autopilot strip names the mode it runs in next to "Autopilot is on" ("· Cruise"), and the
  status line says "Autopilot Cruise" (or "(paused)") while Autopilot is on or paused.

## 0.5.0

- Marshal Autopilot's third mode is now called **Cruise** (it was Train), so it no longer
  shares a name with a train of runs or the release train. A policy saved with `mode: train`
  still loads as Cruise and is saved as `cruise` on its next change.

## 0.4.2

- Marshal Autopilot never answers a question that has no text, such as a tool-permission
  request whose tool call the server does not show yet. It reaches you instead.

## 0.4.1

- Marshal Autopilot runs unattended inside a Marshal space. When the space's stack turns on
  `answer_children`, Autopilot reads what the runs this space launched are waiting on and
  answers them by your rules, as you, through `children_attention`, `children_ask_get` and
  `children_ask_answer` (with its note), instead of your inbox. It checks for new asks without
  `/marshal-fleet` open.
- In a space, a resume question always goes to you: Autopilot cannot see whether the server has
  room there, because a space has no deputy queue to read.
- Answering an ask from the fleet pane in such a space answers it through the space as well.

## 0.4.0

- Marshal Autopilot answers the questions your runs ask, by rules you set, and brings you the
  rest. Ask Claude to "set up Marshal Autopilot": the `autopilot` skill shows the modes
  (Shadow, Routine, Train) and the never-auto list, asks a short set of questions with a
  recommendation on each, reads your settings back in plain words and starts in Shadow, where it
  answers nothing and shows what it would answer.
- Add your own rules in plain words, such as "anything touching billing, ask me". Protect rules
  always win, and takeovers, access grants, deploys to staging or production, releases and
  deletes are never answered automatically.
- Autopilot watches running runs' pull request checks: after the same check fails twice at the
  same step it sends the run the failing log lines (secrets removed), and on the third it tells
  you. A running run that goes quiet for 30 minutes is reported too.
- The fleet pane shows an Autopilot strip: "Autopilot is on" with a moving indicator, the latest
  answers with their rule, and what waits on you. `p` pauses, `s` stops, `e` explains the
  selected answer and `o` opens its run.
- A train: decisions for one batch of runs on top of your rules; your own answers during the
  train are followed over Autopilot's.

## 0.3.7

- New skill `improve-deputy`: give it a run or a deputy and it reads how the runs spent their
  time and money, then proposes exact changes to the mission text, the deputy's settings, the
  manifest or the compute class, each with the evidence and what it would save.

## 0.3.6

- The fleet pane reads well in terminals where Claude Code shows no clickable links, such as
  herdr: it draws plain text, shows each ask's run address once in full, and says how to turn
  links on (start Claude Code with `FORCE_HYPERLINK=1`).
- The ask above the prompt keeps "open run" and its note on one line each: when the row is
  full, they move below the answer buttons instead of breaking into pieces.

## 0.3.5

- The plugin uploads to Claude Desktop. Each release carries `marshal-plugin-<version>.zip`,
  the plugin alone, with a `.sha256` next to it.
- In Claude Desktop and other chat apps that show cards, ask for your fleet and get it as a
  live card in the conversation, from the Marshal MCP's `fleet` tool.

## 0.3.4

- Every message in the fleet pane opens its run in the Marshal web app: the ask card's title,
  the run it comes from, and each run's title. The ask above the prompt links to its run too.
- Links work in the Claude Code desktop app, where the Marshal connector has no name in your
  Claude Code config: the pane uses the address from the plugin's `url` setting.
- The pane header names your Marshal by its web address and links to it.
- Cleaner layout: section titles stay on one line, and run rows line up (status, title,
  deputy and age) in the desktop app as well as the terminal.
