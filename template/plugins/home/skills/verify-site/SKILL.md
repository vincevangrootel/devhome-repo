---
name: verify-site
description: Prove a change to a website works in the running site, not just in code. Launches the repo's site locally, drives its pages in Safari's engine (WebKit) at iPhone 17 Pro, iPhone SE and desktop sizes, runs the checks the repo lists, saves screenshots and reports PROVED or FAILED per page and device. Use to run, screenshot or verify a site, before asking {{OWNER}} to merge a UI change, or after a deploy. Works in any repo that has docs/agents/verify.md.
---

# Verify a site

One shared skill for every repo with a website. The skill never changes per repo. Each repo describes itself in `docs/agents/verify.md`: how to start the site, which pages to drive, which checks prove them. Same idea as Matt Pocock's per-repo `docs/agents/` files.

Playwright and WebKit are installed once per machine in `~/.cache/verify-site/` (pinned version in the script), never inside a repo. The script installs them on first use.

## Commands

Run from anywhere; pass the repo (or worktree) with `--repo`. `S` is this skill's folder.

```
node $S/scripts/verify.mjs launch  --repo <path>      # start the site with the repo's start command, in its own process group
node $S/scripts/verify.mjs doctor  --repo <path>      # is it ours, alive, on this HEAD, answering?
node $S/scripts/verify.mjs drive   --repo <path> [page ...] [--device iphone-17-pro,iphone-se,desktop]
node $S/scripts/verify.mjs cleanup --repo <path>      # stop only what launch started
```

All take `--port N` to override the repo's port when two worktrees run at once. Without `--port`, `launch` takes the next free port when the repo's port is busy and says which; `doctor`, `drive` and `cleanup` find it on their own. State lives in `<temp>/verify-site/<port>/` and evidence (full-page screenshots plus `result.json`) in `<temp>/verify-site/evidence/<repo>/<time>-<HEAD>/`, where `<temp>` is the OS temp folder and `<repo>` the repo's name, also from a worktree; never in the repo. `node $S/scripts/verify.mjs selftest` checks these helpers.

`drive` exits 0 when everything is PROVED, 2 when anything FAILED.

## Deployed site

`drive --url https://site.example` drives the deployed site instead of the local one: no `launch`, `doctor` or `cleanup`. The URL's host is added to `allowHosts`; the path in the URL is ignored, page paths come from `verify.md`. Evidence goes in `<time>-<host>/` and `result.json` records the URL. It proves the site as deployed, so first check the deploy carries the commit you mean (compare a page or asset with the repo).

## What every drive checks

For each page and device, on top of the repo's own steps:

- no horizontal overflow (page wider than the screen),
- no JavaScript errors, no 4xx/5xx from the site under test,
- nothing leaves the machine: every host not in `allowHosts` is blocked and listed (`blocked, not a failure`). Forms do not send, bookings do not book, analytics do not fire.

Devices: `iphone-17-pro` (402x874 at 3x, a current large phone), `iphone-se` (375x667 at 2x, the narrow check), `desktop` (1440x900). Playwright's own "iPhone SE" is the 2016 model at 320 px; the script overrides it.

## Per-repo config: `docs/agents/verify.md`

Prose on top for humans (what the checks mean, who keeps them true), then one ```json block:

```json
{
  "start": "npx -y wrangler@4 dev --port {port} --ip 127.0.0.1",
  "port": 8787,
  "ready": "/",
  "allowHosts": [],
  "pages": [
    { "name": "home", "path": "/", "steps": [
      { "only": ["iphone-17-pro", "iphone-se"], "expect": { "selector": "nav", "maxHeight": 100 } },
      { "click": ".menu-btn" },
      { "expect": { "selector": "#nav-links", "visible": true } },
      { "screenshot": "menu-open" },
      { "press": "Escape" },
      { "fill": ["#email", "x@example.invalid"] },
      { "wait": 1000 },
      { "expect": { "selector": "#status", "text": "did not go through" } },
      { "eval": "document.querySelector('h1') ? null : 'no h1'" }
    ]}
  ]
}
```

Step keys: `click`, `press`, `fill`, `wait` (ms), `screenshot` (label), `only` (device list), `eval` (a JS expression in the page that returns `null` when fine or a string naming the problem), `expect` with `selector` plus any of `visible` (true/false), `text` (contains), `attr` ([name, value], value `null` means absent), `maxHeight` (px), `noOverlap` (another selector).

No `docs/agents/verify.md` yet: write one before driving. Start with the pages a visitor lands on, one check per bug you are fixing, and run it once on the old code: a check you have never seen fail proves nothing.

## Rules

- Prove the check can fail: drive before the fix (FAILED), then after (PROVED).
- Open the screenshots and look. A PROVED drive with a wrong screenshot is a bad check: tighten it.
- Whoever changes a page updates its entry in `verify.md` in the same branch.
- Lighthouse is not part of this skill; run it next to it for scores and layout shift (CLS) when performance matters.
- Clean up only what `launch` started. Never kill by process name.
