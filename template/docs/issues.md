# Issues: how work flows

Every repo uses its issue tracker for work that is not done yet: questions for {{OWNER}}, bugs, and things to build or fix. The aim is flow, as in Kanban: issues move, and they close as soon as they can. An issue is a short stop, not a place to park things.

## The rules

- **One issue per piece of work.** A question, a bug, or one thing to build. Title says what, body says why, what done looks like, and links.
- **Few open at a time.** Before opening a new one, check for an existing one (`gh issue list --search`). Finish or close before starting more.
- **Close fast, with a reason.** When it is done, comment what was done (with the pull request), then close. When it will not be done, label it `wontfix`, say why, and close.
- **Pull requests close issues.** A pull request that finishes an issue says `Closes #<n>` in its body, so merging closes it.
- **No parking issue.** Questions for {{OWNER}} are separate issues, labelled `needs-info` or `needs-triage`, not lines in one long "waiting" list. Answered means closed.
- **Labels say whose move it is.** The five triage labels (`docs/agents/triage-labels.md` in each repo): `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`.

## Where it is wired in

| What | Where |
|---|---|
| How to create, label, block and close issues with `gh` | `docs/agents/issue-tracker.md` in each repo |
| Label names per repo | `docs/agents/triage-labels.md`; `/setup-repo` creates them on GitHub, `repo-check` reports missing ones |
| Loose ends at the end of a session become issues | `/wrap-up` (`/devhome:wrap-up` outside the home repo), group B |
| Turning a plan into issues, triaging them | Matt Pocock's `triage` (starter skill); `to-tickets` and `wayfinder` come with his full plugin (`docs/skills.md`) |

Issues live in the repo they are about. Work that spans repos goes in the home repo's own tracker, or in `docs/plan.md` while it is still an idea.
