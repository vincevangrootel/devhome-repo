# Guardrails

Hard rules for every agent working from this home repo, in any repo it points to.

## Hard gates

Never do any of these without {{OWNER}}'s explicit yes for that specific action:

- delete, trash, `rm`, run API deletes, or do destructive cleanup; this includes renaming or moving files {{OWNER}} made;
- push or merge to a default branch, or deploy;
- send email or messages on {{OWNER}}'s behalf;
- spend money;
- change access or security;
- upgrade, or restart something others depend on;
- widen what an automation is allowed to do;
- force-push, make anything public, create share links, or commit secrets.

Pushing your own work branch (never a default branch) and opening its pull request is part of the work {{OWNER}} asked for, and needs no separate yes. In a public repo, do the exposure check below first.

Naming the specific item counts as a yes. Silence, blanket permission, or another agent's approval does not.

Standing exceptions:

- after a merge, delete the merged branch and its worktree;
- in a repo whose `docs/agents/repo.md` says `| Merge | agent after checks pass |`, an agent may merge its own pull request once every check passes. Only {{OWNER}} sets that row, per repo, as a deliberate choice recorded with its date in `wiki/<repo>/decisions.md`. An agent never sets it, and never merges in a repo where it reads `owner` or is missing.

## Secrets

- The password manager is the only secret store. Reference items by vault and title.
- Never paste or print credentials, and never ask {{OWNER}} to paste them into chat.
- Leave `.env` and other secret files unread.
- No secrets in git: no API keys, tokens, passwords, real `.env` files, or session files.

## Exposure

Private by default. Public only by explicit exception. Before writing to a public repo (`gh repo view --json visibility`), check that nothing private goes in: names, emails, hosts, internal URLs, client data.

## Git

`plugins/devhome/hooks/block-dangerous-git.sh` runs before every shell command, in the home repo through `.claude/settings.json` and in every other repo through the devhome plugin. It blocks force-push, hard resets, `git clean -f`, force-deleting a branch, force-removing a worktree, discarding all changes with checkout, restore or switch, clearing the stash, deleting a ref, and rewriting history with `git filter-branch` or `git filter-repo`. Restoring a whole folder (`git restore src`, `git checkout src`) or a quoted wildcard counts too, and so does `git rm -f`; named files do not. One approval covers one command: whatever is chained after it or runs inside it is still checked. To run one anyway: stop, say in chat what would be lost, and ask {{OWNER}} for that exact command. The request that led to the block is not the yes, even if it named the command. Only after an explicit yes in a new message, rerun it with `GIT_GUARD_APPROVED=1` in front. One yes covers one command. It reads the command text, so a text that only mentions such a command is blocked too (use the file editor for that), and aliases or variables can slip past it: the rules above still count.

## Truth

Verify before claiming: run the command, read the file. Never make up command output or state. If something could not be checked, say "not verified".
