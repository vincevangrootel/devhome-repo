# Memory

Claude Code can remember things about you between sessions. That memory lives on one machine, outside git: another machine, another agent or a teammate never sees it. So it only holds what is personal to how you work, and everything else goes somewhere shared.

## What goes where

| It is... | It goes in |
|---|---|
| A decision about a repo, or one the whole team should follow | That repo's `wiki/<repo>/decisions.md` (in git, shared) |
| A rule every agent must follow | `AGENTS.md`, `GUARDRAILS.md` or `CODING-STANDARDS.md` |
| A personal working preference, a correction, a lesson ("open with a TL;DR", "don't propose merging") | Memory |
| Already in the repo, its docs or its git history | Nowhere: it is already recorded |

## How to write a memory

- **One fact per note.** Small notes are easy to find, update and delete.
- **Say why, and how to apply it.** "Open reports with a TL;DR. Why: {{OWNER}} reads on a phone between meetings. How: one or two lines before any detail." A rule without its reason gets applied in the wrong places.
- **Absolute dates.** Write "2026-12-18", never "yesterday" or "next week": the note is read long after.
- **Update, don't duplicate.** Look for a note on the same subject first, change it, and delete notes that turned out wrong.

## Before acting on a memory

A memory says what was true when it was written. Before you rely on one that names a file, a command, a branch or a setting, check it still exists and still holds. When it no longer matches what you find, believe what you find, and fix or delete the note.

`/wrap-up` (`/devhome:wrap-up` outside the home repo) proposes the memory notes a session produced (group E), using these rules.
