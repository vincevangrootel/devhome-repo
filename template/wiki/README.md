# Wiki

{{OWNER}}'s working knowledge about their repos: what each one is, where we left off, and the decisions behind it. It follows Andrej Karpathy's LLM wiki pattern (agents write and keep the pages, the human supplies sources and decisions and reviews), and its files follow the Open Knowledge Format (OKF) v0.3: https://github.com/open-knowledge-format/open-knowledge-format/blob/main/SPEC.md. Work that runs in stages follows the Interpretable Context Methodology (ICM), see "Staged work" below. This README has no OKF header, so it is not a page.

## The idea: one folder per repo

Every repo under `## Other repos` in `AGENTS.md` has a folder here, `wiki/<repo>/`, with the same pages:

- `index.md`, **start here**: what the repo is, its status, where we left off, what is open, and links to the files that hold its setup.
- `decisions.md`, **why it is this way**: {{OWNER}}'s decisions, with the reason and what was rejected. A repo of plain notes (kind `notes` in its `docs/agents/repo.md`) may skip this page.

A person opens `index.md` to pick a repo up again. An agent working in the repo is sent to `decisions.md` by one line in that repo's `AGENTS.md` (written by `/setup-repo`), and reads it before changing behaviour.

Why it is built this way:

- **Link, don't copy.** How a repo is set up (deploy, staging, secrets, checks) is already in the repo: `AGENTS.md` and `docs/agents/repo.md`, kept current by `repo-check`. The wiki links to those files. A copy goes stale, and repeated context makes agents worse: an ETH Zurich study (ICLR 2026, arxiv 2602.11988) found that padded context files lower agent success and raise cost by over 20%.
- **Keep the why out of the repo.** The reasons are {{OWNER}}'s, some private, and the wiki works the same for public repos.
- **Record what was rejected.** A "decided, don't reopen" list stops agents proposing again what {{OWNER}} already said no to.

## What else goes here

- `{{HOME_NAME}}/` holds the home repo's own pages, like any repo, plus lessons about working in it.
- Other topic pages only when a subject spans repos and is not already in a repo, in the agent's memory or in the home repo's docs. One fact lives in one place: a page that only repeats a memory note or a doc does not belong here.

Stays out:

- A repo's setup and code-level docs: they live in that repo.
- Secrets of any kind (see `GUARDRAILS.md`). People's email addresses and the like stay in the system that holds them, not here.

## Staged work: ICM

Some work runs as a fixed series of steps with a person checking in between: research, then a draft, then a review; or discover, assess, change, verify. For that, use the Interpretable Context Methodology (ICM) by Jake Van Clief: the folder layout itself is the workflow, so one agent can run it without any orchestration code. Paper: https://arxiv.org/abs/2603.16021 (Van Clief and McDermott, 2026). Reference repo, MIT: https://github.com/RinDig/Interpretable-Context-Methodology.

In short:

- **Numbered stage folders.** `01-research/`, `02-draft/`, `03-review/`: the number is the order, and each folder does one job.
- **A contract per stage.** Each stage folder has a short `CONTEXT.md`: what it reads, what it does, what it writes. One file at the top routes the agent to the right stage.
- **Outputs a person can edit.** Each stage writes plain files to its `output/` folder. The next stage reads them as they are, so whatever {{OWNER}} changed there in between is what the agent works from.
- **Load only the current stage.** The agent reads the top file, the routing file and the one stage contract, then only the references and inputs that contract names. Not the whole workspace.
- **Set up once, run many times.** Stable rules (voice, style, conventions) sit in reference folders configured once; each run only adds new inputs and outputs.

Where it lives: a staged workflow is part of the repo that does the work (or a repo of its own), not of this wiki. The repo's wiki folder records why it is staged this way, in `decisions.md`, and links to the stage folders from `index.md`, as for any other setup ("link, don't copy").

## Layout

```
wiki/
├── README.md       these rules (not a page)
├── index.md        bundle header (okf_version "0.3"), then one line per repo and page
├── log.md          history of the wiki itself, newest date first
├── references/     raw sources as they came in; never edited
└── <repo>/
    ├── index.md     start here
    ├── decisions.md decision log
    └── <page>.md    only when a repo needs more, listed in its index.md
```

## `index.md` of a repo

```markdown
---
type: Repo
title: <repo>
description: "One sentence; it also goes into the root index.md."
tags: [<repo>]
status: draft
generated: { by: claude-code/<model>, at: "YYYY-MM-DDTHH:MM:SSZ" }
---

# <repo>

Two or three sentences: what it is, who it is for, where it runs.

## Status

Live | building | parked | archived, as of YYYY-MM-DD.

## Where we left off

Three to five lines, dated: the last thing done, the next step.

## Open

- Items waiting on {{OWNER}} or on someone else. Never that a branch or pull request waits for a review or a merge: that is out of date the moment it happens.

## Working in it

- Clone: "{{REPOS}}/<repo>"
- Rules and setup: the repo's `AGENTS.md` and `docs/agents/repo.md` (deploy, staging, checks).
- Handover or brief, if the repo has one.
- [Decisions](/<repo>/decisions.md)
```

Keep it short: it is a map, not a copy. "Where we left off" goes stale first; update it whenever a piece of work in the repo ends (`/wrap-up` does this).

## `decisions.md` of a repo

```markdown
---
type: Decision
title: <repo>, decisions
description: "What {{OWNER}} decided for <repo> and why."
tags: [<repo>, decision]
status: draft
generated: { by: claude-code/<model>, at: "YYYY-MM-DDTHH:MM:SSZ" }
---

# <repo>, decisions

## Decided, don't reopen

- One line per settled choice an agent might otherwise propose again (date).

## Log

<!-- New entries go directly below this line, above the older ones. -->

### YYYY-MM-DD: <the decision in a few words>

- **Decision:** what was chosen.
- **Why:** the reason {{OWNER}} gave, or that the source states.
- **Rejected:** the alternatives, if any.
- **Source:** pull request, commit, doc, or "chat with {{OWNER}}".
```

- Newest entry first: a new one goes directly under the `New entries` line. One entry per decision; a later decision that reverses one adds a new entry and marks the old one "Superseded by YYYY-MM-DD".
- Only real decisions: something {{OWNER}} chose, or a choice a merged pull request or doc states. Never invent a reason; write "not recorded" instead.
- When a log passes about 30 entries, move older entries to `decisions-archive.md` rather than splitting into one file per decision.

## Who writes what, and when

- {{OWNER}} supplies sources and decisions. Agents write and maintain the pages.
- **When {{OWNER}} decides something about a repo**, the agent doing that work adds the entry to `decisions.md` in the same piece of work. When a piece of work ends, it updates "Where we left off".
- **A new repo** gets its folder from `/setup-repo`, and the pointer line in its `AGENTS.md`.
- {{OWNER}} reviews. A page counts as reviewed only when its `verified` holds a `human:<name>` entry dated after its `generated.at`. An agent that rewrites a reviewed page sets a new `generated.at`, so the page needs review again. Adding a log entry or updating "Where we left off" is routine upkeep and does not need a new review.

## Page header

Every page starts with a YAML header:

```yaml
---
type: Repo                  # required; Repo, Decision, How-to, Setup, Lesson, Reference
title: my-app
description: "One sentence; it also goes into index.md."   # always quoted: a colon in it breaks the header
tags: [my-app]
status: draft               # draft | stable | deprecated
generated: { by: claude-code/<model>, at: "YYYY-MM-DDTHH:MM:SSZ" }
verified: { by: "human:<name>", at: "YYYY-MM-DDTHH:MM:SSZ" }
stale_after: "YYYY-MM-DD"   # only when a real review date is known
sources:
  - id: kickoff-notes
    resource: references/YYYY-MM-DD-kickoff-notes.md
    title: Kickoff notes
---
```

- Actors: `human:<name>` for people, `<agent>/<version>` for agents (for example `claude-code/<model>`), `process:<name>` for automated jobs.
- `generated.at` changes only for a real content change, not for formatting or link fixes.
- Attribute a single claim with a footnote whose label is a `sources` id: `...true.[^kickoff-notes]`.
- Links: normal Markdown links only, relative or starting with `/` (the wiki root). `[[wikilinks]]` do not count; in Obsidian, set links to Markdown.
- Retire a page by keeping it with `status: deprecated`; when it moved, add `superseded_by: /new-path.md`.

## Ingest

1. Save the source in `references/` as it came, named `YYYY-MM-DD-<short-name>.<ext>`, unless it already lives in git (a pull request, a commit, a repo doc): then cite that.
2. Update every page the source touches.
3. Keep `index.md` in step: one line per repo folder and per topic page, with its `description`.
4. Add an entry in `log.md` directly under its `New entries` line, under today's date.

## Query

Answer from the wiki first, citing pages. If the answer is worth keeping, save it in the right repo folder and log it.

## Lint

Monthly, or when {{OWNER}} asks, report:

- repos in `AGENTS.md` without a wiki folder (`scripts/repo-check.sh` reports these as NO-WIKI);
- "Where we left off" older than the repo's last merge;
- pages in `draft` or with no current human review;
- facts that repeat a repo file, a memory note or a home repo doc;
- pages that no `index.md` links to, broken links, and pages that contradict each other.

Report first; change pages only after {{OWNER}} agrees.
