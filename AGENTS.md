# devhome-repo

A public starter kit for Matt Pocock's home repo pattern. People point their agent at this repo and it follows `SETUP.md`.

- `SETUP.md` is the runbook an agent follows to create a user's home repo. `template/` is what gets copied. `README.md` is for people.
- If you were sent here to set up a home repo, follow `SETUP.md`, not this file.
- Changing the kit: keep `template/` generic (no names, hosts or private tools), keep the four setup placeholders (`{{OWNER}}`, `{{HOME}}`, `{{HOME_NAME}}`, `{{REPOS}}`) listed in `SETUP.md`, and run `sh test.sh` before a pull request. CI runs the same plus shellcheck.
- Credit Matt Pocock's, Jesse Vincent's and Lauren Tan's work where it is used. A starter set of their skills is bundled (listed in `template/plugins/devhome/skills.sources.json`) and refreshed only through `template/scripts/update-skills.sh` (review, then apply); never edit or rename a bundled skill by hand. To refresh the kit's copies, run the update inside `template/` and commit the result on a branch, through a pull request.
- Changes to the kit go through a pull request, not a direct push to `main`.

## Agent setup

Per-repo agent config for working on the kit itself lives in `docs/agents/`: issue tracker (`issue-tracker.md`), domain docs (`domain.md`), how to verify (`verify.md`), repo facts (`repo.md`). It is not part of `template/` and is not copied into a user's home repo.

## Decisions

The maintainer's decision log is kept outside this repo, in a private wiki (`wiki/devhome-repo/`). Agents with access read its `decisions.md` before changing how something works, and add an entry there when the maintainer decides something.
