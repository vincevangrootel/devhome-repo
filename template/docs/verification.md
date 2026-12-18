# Verification: how a change is proven

Nothing counts as done until it is proven where it runs. Four layers work together; each has one home.

| Layer | What it does | Where it lives |
|---|---|---|
| The rule | "Done means verified": fresh proof in the same session, behaviour not internals, red first, whole suite green, UI on the real surface. | `CODING-STANDARDS.md` |
| The habit | Evidence before any claim of "done", "fixed" or "passing": run the check, read the output, then say it. | `verification-before-completion` skill (superpowers) |
| Per repo | The exact commands CI runs, and for a website how to start it and which pages to drive. | `docs/agents/verify.md` in each repo, written by `/setup-repo` |
| Websites | Launches the site, drives its pages in WebKit at two phone sizes and desktop, checks overflow, JS errors and failed requests, blocks every outside host, saves screenshots, reports PROVED or FAILED. Also drives the deployed site with `--url`. | `verify-site` skill |

Test-first work uses `tdd` (Matt Pocock) and `principle-test-behavior-not-implementation` (pstack).

## The loop for any change

1. Read the repo's `docs/agents/verify.md`.
2. Fixing a bug: write or run the check first and watch it FAIL for the right reason. A check you have never seen fail proves nothing.
3. Make the change. Run every command under `## Checks` and read each exit code.
4. A website: `/verify-site` (`launch`, `drive`, `cleanup`), then open the screenshots and look at them.
5. Report with the commands, their results, and anything not verified, named as such. Never "should work".
6. After a deploy: confirm it with a read-only check where it runs (`drive --url` for a site, or the check in `docs/agents/repo.md`), and report the result.

## `docs/agents/verify.md`

~~~markdown
# Verify

## Checks

```sh
npm run lint
npm run typecheck
npm test
```

## Site

Read by the `verify-site` skill.

```json
{ "start": "npx vite --port {port} --strictPort", "port": 5173, "ready": "/", "allowHosts": [],
  "pages": [ { "name": "home", "path": "/", "steps": [] } ] }
```
~~~

Whoever changes a page updates its entry in the same branch. The full step format is in the `verify-site` skill.

## Requirements

`verify-site` needs Node 18 or later. Playwright and WebKit install once per machine in `~/.cache/verify-site/` on first use (a pinned version, with install scripts off), never inside a repo. Evidence goes to `/tmp/verify-site/evidence/`, never into git.
