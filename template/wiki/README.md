# Wiki

{{OWNER}}'s working knowledge about their repos: what each one is, where we left off, and the decisions behind it. Plain Markdown, written and kept up by agents, reviewed by {{OWNER}}. This README holds the rules; it is not a page.

## One folder per repo

Every repo under `## Other repos` in `AGENTS.md` has a folder here, `wiki/<repo>/`:

- `index.md`, **start here**: what the repo is, its status, where we left off, what is open, and links to the files that hold its setup.
- `decisions.md`, **why it is this way**: {{OWNER}}'s decisions, with the reason and what was rejected.

A person opens `index.md` to pick a repo up again. An agent working in the repo is sent to `decisions.md` by one line in that repo's `AGENTS.md`, and reads it before changing behaviour.

Why:

- **Link, don't copy.** How a repo is set up (deploy, staging, checks) is in the repo, in `AGENTS.md` and `docs/agents/`. The wiki links to those. A copy goes stale, and padded context makes agents worse.
- **Keep the why out of the repo.** Reasons can be private, and the wiki works the same for public repos.
- **Record what was rejected.** A "decided, don't reopen" list stops agents proposing again what was already turned down.

## Layout

```
wiki/
├── README.md       these rules
├── index.md        one line per repo and topic page
├── log.md          history of the wiki, newest first
├── references/     raw sources as they came in; never edited
└── <repo>/
    ├── index.md
    ├── decisions.md
    └── <page>.md   only when a repo needs more, listed in its index.md
```

## `index.md` of a repo

```markdown
---
type: Repo
title: <repo>
description: One sentence; it also goes into wiki/index.md.
status: draft
updated: YYYY-MM-DD
---

# <repo>

Two or three sentences: what it is, who it is for, where it runs.

## Status

Live | building | parked | archived, as of YYYY-MM-DD.

## Where we left off

Three to five lines, dated: the last thing done, the next step.

## Open

- Items waiting on {{OWNER}} or on someone else.

## Working in it

- Clone: "{{REPOS}}/<repo>"
- Rules and setup: the repo's `AGENTS.md` and `docs/agents/repo.md`.
- [Decisions](decisions.md)
```

"Where we left off" goes stale first; update it whenever a piece of work in the repo ends (`/wrap-up` does this).

## `decisions.md` of a repo

```markdown
---
type: Decision
title: <repo>, decisions
status: draft
updated: YYYY-MM-DD
---

# <repo>, decisions

## Decided, don't reopen

- One line per settled choice an agent might otherwise propose again (date).

## Log

### YYYY-MM-DD: <the decision in a few words>

- **Decision:** what was chosen.
- **Why:** the reason given, or "not recorded".
- **Rejected:** the alternatives, if any.
- **Source:** pull request, commit, doc, or "chat".
```

- Newest entry first. A later decision that reverses one adds a new entry and marks the old one "Superseded by YYYY-MM-DD".
- Only real decisions. Never invent a reason.
- Past about 30 entries, move older ones to `decisions-archive.md`.

## Who writes what

- {{OWNER}} supplies sources and decisions. Agents write and maintain the pages.
- When {{OWNER}} decides something about a repo, the agent doing that work adds the entry in the same piece of work.
- A new repo gets its folder from `/home:setup-repo`.
- Secrets never go here. Neither do other people's contact details.

## Lint

Monthly, or when asked, report: repos without a wiki folder (`scripts/repo-check.sh` reports these), "Where we left off" older than the repo's last merge, facts that repeat a repo file, broken links. Report first; change pages only after {{OWNER}} agrees.
