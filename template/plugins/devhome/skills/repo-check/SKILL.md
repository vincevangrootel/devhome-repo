---
name: repo-check
description: Read-only drift check across every repo the home repo points to, and the devhome plugin itself. Reports repos missing their docs/agents config, pointer, wiki folder, merge choice, triage labels or .worktrees exclude, skill copies that duplicate the plugin, code without CI, production without staging, unlinked skills and a stale plugin install. Use for "repo check", "check the repos", "what drifted", or before a cleanup.
---

# Repo check

Run the script in the home repo, from anywhere:

```sh
sh "{{HOME}}/scripts/repo-check.sh"
```

It changes nothing. Each line is one finding, `CODE where: detail`, and the last line counts them. Exit 1 means there are findings.

Report the findings grouped by repo, in plain words, with the fix for each: most are fixed by `/setup-repo <name>` from the home repo; `DUPLICATE` needs {{OWNER}}'s yes to delete the copy; `VERSION` and `OLD-INSTALL` mean bump or update the devhome plugin (`docs/skills.md`). Fix nothing without {{OWNER}}'s yes.

The label check asks GitHub through `gh`; offline, or without `gh`, it is skipped quietly.
