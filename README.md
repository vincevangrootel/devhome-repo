# devhome-repo

One place to start your coding agent, for all your repos.

A **home repo** is a private git repo that holds your rules, your skills and a pointer to each of your other repos. You start your agent there and name the repo and the task. It works on a branch, proves the change, and you decide what gets merged.

This kit sets one up for you. You don't copy any files: your agent does it, and guides you through it.

## Start

Open your agent ([Claude Code](https://claude.com/claude-code) works best) in the folder that holds your repos and paste:

```text
Read https://github.com/vincevangrootel/devhome-repo and set up a home repo for me by following its SETUP.md.
```

What happens next:

1. **It looks around**, read-only, and asks up to four questions. "Yes" accepts every recommendation.
2. **It shows the plan.** Nothing changes until you say yes.
3. **It builds your home repo**, tests it and installs the plugin.
4. **It sets up your first repo**, and puts the home repo on GitHub as a private repo, if you want.
5. **It shows you how to use it**, with a first task to try.

It never merges, deletes, pushes to your main branch or makes anything public without asking. Its work goes on its own branch, with a pull request for you to merge.

**You need** macOS or Linux (on Windows: WSL), `git` and `jq`. For issues and pull requests: the [`gh`](https://cli.github.com) command, signed in. For checking websites: Node 18+. Your agent checks this first and helps with what is missing.

## What it is like after that

| You want to... | You say |
|---|---|
| Work in a repo | "In `my-app`, fix the login error." |
| Add a repo | `/setup-repo my-app` |
| Prove a website change | "Verify the site." |
| See what has drifted | "Check the repos." |
| Stop for today | `/wrap-up` |

- **You decide.** Merging, deleting, deploying, spending and publishing wait for your yes. A git hook stops commands that lose work, such as a force-push or a hard reset.
- **Done means proven.** The agent runs the repo's own checks. For a website it opens the pages at phone and desktop size and saves screenshots.
- **Nothing gets lost between sessions.** A small wiki keeps, per repo, where you left off and what you decided and why.
- **No mess.** One task, one branch, in its own folder, so agents can work side by side. After a merge the agent cleans up.
- **About 20 skills** to start with: from this kit, Matt Pocock, superpowers and pstack.

The whole tour, with every piece and why it is there: [how it works](template/docs/how-it-works.md).

## Credit

The pattern is **Matt Pocock's**. Read his article, it explains the why better than this page: [The Home Repo Pattern](https://www.aihero.dev/the-home-repo-pattern) ([video](https://www.youtube.com/watch?v=hWe-j78vNpc)).

Starter skills from three open-source sets are included, all MIT ([licenses](template/plugins/devhome/THIRD-PARTY-LICENSES.md)):

- [mattpocock/skills](https://github.com/mattpocock/skills) by Matt Pocock
- [superpowers](https://github.com/obra/superpowers) by Jesse Vincent
- [pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan ("poteto")

The wiki follows Andrej Karpathy's LLM wiki pattern and the [Open Knowledge Format](https://github.com/open-knowledge-format/open-knowledge-format). Work in stages follows Jake Van Clief's [Interpretable Context Methodology](https://github.com/RinDig/Interpretable-Context-Methodology).

This is a general version of one person's own setup, in daily use with Claude Code across about twenty repos.

## Questions

**Do I need Claude Code?** The rules, docs and wiki are plain Markdown and work with any agent that reads `AGENTS.md`. The plugin, the git guard and the `/` commands are made for Claude Code. Codex, Gemini CLI and GitHub Copilot can use the skills and the guard too: [other agents](template/docs/other-agents.md).

**What does it change on my computer?** It makes one new folder, and installs one Claude Code plugin from it. Your other repos get a few small files, on a branch you merge yourself.

**How do I use it on a second computer?** Put the home repo on GitHub (setup offers this), then on the other computer open your agent in an empty folder and paste: `Clone <your home repo URL>, read its AGENTS.md, clone the repos it lists to the paths it gives, then install its plugin with claude plugin marketplace add <that folder> and claude plugin install devhome@devhome --scope user.` If the folders differ on that computer, the agent updates the paths in `AGENTS.md` on a branch. Memory stays on each computer; everything else comes from git.

**How do I update later?** Your home repo is yours, so nothing updates by itself. Paste: `Clone https://github.com/vincevangrootel/devhome-repo to ${TMPDIR:-/tmp}/devhome-repo and update my home repo by following "Update" in its SETUP.md.`

**How do I remove it?** `claude plugin uninstall devhome@devhome`, then `claude plugin marketplace remove devhome`, and delete the folder. Your other repos keep working without it.

**Is the git guard watertight?** No. It reads the text of a command and catches the common ones. It is a seat belt, not a lock.

## Contributing

Changes go through a pull request. `sh test.sh` runs the setup on a throwaway folder and checks the result; CI runs it with shellcheck.

MIT, see [LICENSE](LICENSE).
