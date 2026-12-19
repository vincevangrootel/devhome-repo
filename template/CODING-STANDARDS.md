# Coding standards

These apply to every repo {{OWNER}} owns. A repo can deviate only in its own `AGENTS.md`, with the reason written there. Where a repo's rule and this file disagree, the repo wins. Secrets and git rules are in `GUARDRAILS.md`.

A starting set. Change it to fit how you work; it is yours now.

## Simplicity

- Make the smallest change that fully solves the task. No features, options or abstractions nobody asked for.
- Use what is already there, in this order: code in the repo, the standard library or platform, a dependency the repo already has. Only then write new code.
- A comment explains why, in one line. It never repeats what the code says.
- A known shortcut gets a comment: `shortcut: <the limit>, <when to upgrade>`.

## Principles

Before writing or changing code, read the ones that fit the task. Find each by its skill name: it is a starter skill in the `devhome` plugin or, once the full pstack plugin is installed, a skill of that plugin (`pstack:<name>`). Agents without Claude Code plugins read the skill file wherever that skill is installed. They come from pstack (Lauren Tan, MIT).

- `principle-boundary-discipline`: validation, error handling, adapters.
- `principle-make-operations-idempotent`: anything that writes, retries or resumes.
- `principle-test-behavior-not-implementation`: writing or changing a test.
- `typescript-best-practices` (with `principle-type-system-discipline`): any `.ts` or `.tsx` file.

## Languages and tools

Pick one per language and keep it everywhere. A suggestion:

| Language | Format and lint | Types and tests |
|---|---|---|
| TypeScript | Biome | `tsc --strict`, Vitest, Playwright for UI |
| Python | ruff | uv, pytest |
| Shell | shellcheck | POSIX `sh` unless the script needs bash |

Adopting a formatter in an existing repo is its own pull request that only changes formatting.

## Errors and logs

- Never hide an error. Handle it or let it fail loudly. An empty `catch`, or a `try/except` that does nothing, is not allowed.
- Validate data where it enters the system (user input, files, APIs); trust it inside.
- Anything that writes, retries or resumes must be safe to run twice.
- Logs never contain secrets, tokens or personal data.

## Dependencies

- A language feature or a package the repo already has comes first.
- Before adding a package, check who maintains it, how widely it is used, and what it runs on install. Pin the exact version and give a one-line reason in the pull request.
- Turn on Dependabot (or similar) for security updates in every repo.

## CI

- Every repo with code runs CI on every pull request and on every push to the default branch.
- A repo that does without says why, on a line in its `AGENTS.md` starting `CI exception:`.
- Check that CI is green before asking to merge.
- Every workflow sets a timeout and cancels older runs of the same branch.

## Production and staging

- **Production** is anything open to the public, or anything someone depends on to do their job.
- Each production repo has a staging copy or preview with its own address and test data only.
- A change is checked on staging before it reaches the default branch.
- `docs/agents/repo.md` has a `| Production |` row and a `| Staging |` row. Where a staging copy costs more than it protects, the Staging row reads `not needed: <how changes are tested>`.

## Done means verified

Based on superpowers (`verification-before-completion`), pstack (`principle-test-behavior-not-implementation`) and Matt Pocock's `tdd`, all three in the `devhome` plugin. How the layers fit together, and the `verify-site` skill for websites: `docs/verification.md`.

1. **Fresh proof.** Run the check in the same session as the claim and show its output and exit code. An earlier run, "should pass", or another agent saying it worked does not count. Read the diff yourself.
2. **Behaviour, not internals.** Tests check what a user or caller can see. Expected values come from the requirement, never from the code. Mock only what is outside the repo: external APIs, time, randomness.
3. **Red first.** A bug fix starts with a test that fails for the right reason, then passes with the fix.
4. **Small steps.** One change, run the check, move on only when it is green.
5. **UI on the real surface.** Drive the real page or app and take a screenshot. If you could not, say "not verified".
6. **Whole suite green.** Full tests, typecheck and lint, not just the new test. Report any failure by name, even ones you did not cause.
