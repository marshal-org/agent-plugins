---
name: decision-brief
description: Turn a set of decisions or open questions into one interactive page - numbered questions, lettered options, your recommendation already selected on each, and a short answer line the person copies back. Use whenever you need more than a couple of answers from a person (design forks, architecture calls, scope, priorities, "which of these do you want"), or when an option needs a paragraph of context, instead of asking in prose. Works in any project, on a laptop or inside a Marshal space.
---

# Decision brief: how to ask a person for several answers

Questions written in prose inside a long reply get one answer out of six. A brief gets all of
them, because an answer costs a click and not a paragraph.

**The core move: never ask an open question when you can ask a closed one with your
recommendation already selected.** The person then reviews your judgement and does not have to
supply the analysis. That is a much smaller ask, and the answers are better, because it is
easier to disagree with a pick than to write one.

The page carries Marshal's look: the Marshal mark and wordmark at the top, gold on navy in
dark, gold on slate in light, following the reader's system theme. Keep the brand bar and the
footer line as they are. The project's own name goes in the line above the headline.

## When to use this

| Situation | Use |
|---|---|
| One quick either/or that needs no context | A sentence in chat |
| 2 to 4 choices whose options explain themselves in a few words | Your client's question tool, if it has one |
| **5 or more questions, or any question whose options need a paragraph of context** | **This skill** |
| Open questions you cannot answer yourself | **This skill** (see below) |

**Open questions belong here too.** A question you cannot decide (who is the first customer,
what is the budget, which partner) still gets options and a lean. If you have no basis to
recommend, say so on that one question. "I have no opinion" should be rare, and never the
posture of a whole brief.

Do **not** use it to reopen something already decided, or to stretch a short list into a
ceremony. Three real questions whose options need context make a fine brief. Eleven invented
ones are worse than prose.

## Rules that make it work

1. **Every question is pre-set to a recommendation.** The person opens the page at a
   defensible answer and touches only what they would change. A brief with nothing selected is
   a form.
2. **Letter the options** (A/B/C) and **number the questions** (Q1...). That makes a short
   reply possible: `Q3:D Q6:B` and nothing else.
3. **Each question has a "Changes" line**: what a different answer reorders later. Without it
   the person chooses between adjectives.
4. **Group by urgency, not by topic.** Blocking (nothing later can be planned until it is
   settled), then confirm-or-override (you have a recommendation; they skip it if they agree),
   then scope and shape. The blocking group goes first and stays short.
5. **Say which call is closest.** If one recommendation is weakly held, say which and why, in
   the paragraph under the headline. It points the person at the question where their judgement
   is worth most.
6. **Options must be real.** Every option is one you would accept, with its true cost named. A
   straw option shows the question was decoration.
7. **The page must work if they ignore it.** A reply in plain words ("do A, but skip the
   migration") is always valid. The page says so.
8. **Every question has an "Other" answer.** The template's script adds an "Other" radio and a
   text field to each question. Typing selects it, and the answer line carries the text:
   `Q6:Other "put it behind a flag"`. Do not write Other options by hand. An Other answer is new
   input, not a letter: read it in full, and if it raises new questions, ask them in a second
   brief.
9. **Give each question its context.** The `q-ctx` block under the question: Problem, Why now,
   Known (facts with evidence: a file reference, a link, a number), Affects. The person must be
   able to judge the question without going back to the conversation. Cut empty rows. Cut the
   block on a question that needs no context.
10. **Every option has a details panel with Reversible.** The `opt-more` panel after each
    option holds How, Gains, Costs, Effort and Reversible. Reversible is required: it tells the
    person which questions are cheap to get wrong, so they can skip those. On a simple question
    Reversible alone is enough.
11. **Record what is already settled.** A decision taken earlier that had a real alternative
    goes in the "Already settled" table (decision, follows from, considered) and is not asked
    again. Cut the table when it is empty.
12. **Link, don't restate.** If a full report exists, link it and keep the brief to the fork
    points. The brief is where the person answers, not where the analysis lives.

## Build it

1. Copy [`template.html`](template.html) from this skill's folder to a working file, for
   example `brief.html` in a scratch directory. Do not edit the template in place.
2. Replace every piece of placeholder text, and cut what does not apply:
   - the `<title>`, the project name above the headline, the headline and the paragraph under it;
   - the link to the full report (cut the sentence when there is no report);
   - the "Already settled" table (cut the heading, note and table when nothing is settled);
   - each block's heading and note, and every question, context row, option, details panel and
     "Changes" line;
   - the footer's first sentence, if it does not fit.

   Keep the structure, the brand bar, the `<style>` block and the `<script>` block as they are.
3. Check it, fix every error, and check again:

   ```bash
   node --jitless <this-skill>/lint.mjs brief.html
   ```

   `--jitless` keeps `node` inside a small memory limit; without it `node` can crash at start
   in a space. The check fails on: a question without exactly one `data-rec`, questions or
   letters out of order, an option without a details panel or without a Reversible row, a
   missing "Changes" line, a file loaded from another host, a removed brand bar, a link that
   goes nowhere (`href="#"`), or template placeholder text left in place. It reads text
   patterns only, so read the page once yourself too. No `node` on this machine: check the same
   list by reading the file.

Keep these when you edit the template:

- One file, nothing loaded from another host: no fonts, scripts, images or stylesheets by URL.
  Places that show the page block them, and the page then breaks without an error.
- Colors are defined at `:root` and only *redefined* in the two dark blocks. A color whose
  only definition is inside a theme block shows one theme's text on the other theme's ground.
  `--accent` is the gold fill, with navy text on it. `--accent-text` is gold for text and lines.
  Do not use the fill color for text: in light it is too pale to read on white.
- The fonts are named, not loaded: Inter and JetBrains Mono when the reader has them, the
  system fonts otherwise. Do not add a font file or a font link.
- Options stay `<button class="opt" role="radio" data-k="A">`, and the recommended one carries
  `data-rec="1"`. The script sets the selection, the keyboard order and the answer line from
  those.
- The details panel is a `<details class="opt-more">` right *after* its option button, never
  inside it. A button cannot hold interactive content.
- Do not write Other rows or comment boxes by hand. The script adds them to every question.

## Show it to the person

Use the first of these that this session has. Say in your reply which one you used.

1. **A tool that publishes an HTML page and returns a link** (for example an Artifact tool is
   listed). A document, wiki or file-storage tool does not count: it would not run the page.
   Publish `brief.html` with it and give the link. Publish the same brief to the same page when
   you change it, so the link stays good.
2. **Inside a Marshal space** (the `marshal-agent` command exists). Serve the brief from a new,
   empty folder, detached from your shell so it lives until the answers are in:

   ```bash
   PORT=8731; D=/tmp/decision-brief-$PORT   # port busy? take another
   [ -f "$D.pid" ] && kill "$(cat "$D.pid")" 2>/dev/null   # stop an earlier brief on this port
   rm -rf "$D" && mkdir -p "$D" && cp brief.html "$D/index.html"
   nohup python3 -m http.server "$PORT" --directory "$D" >"$D.log" 2>&1 &
   echo $! >"$D.pid"
   sleep 1; curl -s "http://127.0.0.1:$PORT/" | grep -o '<title>[^<]*'   # expect this brief's title
   ```

   Everything in that folder is served, so keep only the brief there. Shell variables do not
   last between your commands: in later commands write the port and the paths out in full. Then pick by how this
   session was started, not by who may be watching:

   - **A person started this session and types in it**: run
     `marshal-agent review-preview --port 8731 --no-wait`, give them the URL it prints, and
     take the answer line in the conversation. Close it with `marshal-agent review-close <rid>`
     when you have the answers.
   - **A run launched with a task** (a headless run, also when somebody watches it live): ask
     one question that carries the page, and take the answer line as its answer:

     ```bash
     marshal-agent ask "**Decision brief: <N> questions on <subject>**
     Need from you: open the preview and paste the answer line, or reply \"all as recommended\".
     Recommend: <your picks as an answer line, e.g. Q1:B Q2:A Q3:B>" \
       --preview-port 8731 --allow-free-text \
       --body "<one line per question: Q1 <question> (A <label>, B <label>, C <label>). Pick: B.>"
     ```

     The body names every option, so the person can choose from a phone without opening the
     page. It holds at most 3 KB: on a long brief, shorten the labels. `marshal-agent ask --help`
     has the full format. If `ask` exits 5, the question is still open: end your turn and you
     are resumed with the answer.
3. **A browser on this machine** (a laptop session with no publishing tool). Give the file's
   full path, or open it with `open brief.html` / `xdg-open brief.html`.
4. **Nothing above works.** Write the brief in the conversation as markdown: the same numbered
   questions, lettered options, a **Recommended** mark on one option per question, the
   "Changes" line, and the answer line filled with your picks for them to edit.

## After they answer

1. **Read the comment lines first.** A `Qn comment:` can mean the question itself is wrong, or
   put a condition on the pick. Then the pick on that question is not final. Settle the comment
   before you act on it: reply in the conversation, or in a headless run ask one short
   follow-up question with the choices that are left.
2. **Read the changes, not the list.** Answers that match your recommendation need no reply.
   Lead with what they changed and what follows from it.
3. **Say what each change costs**, plainly and once. They may have accepted the cost knowingly,
   or may not have seen it. Name it. Do not argue it again.
4. **Read an Other answer in full.** It is a new option. If it leaves something open, ask in a
   short follow-up, not a second full brief.
5. **Record the answers where they will last** if they matter after this session: the task's
   spec, an issue, a decision log in the repo. A decision that exists only in a conversation
   is argued again three weeks later.
6. **Stop the server** you started, if you started one: `kill "$(cat /tmp/decision-brief-8731.pid)"`,
   with the port you used.

The answer line looks like this. Lines after the first are comments:

```
Q1:B  Q2:A  Q3:Other "ship it behind a flag"
Q2 comment: "depends on the budget answer"
General: "fine to start before Q3 is settled"
```
