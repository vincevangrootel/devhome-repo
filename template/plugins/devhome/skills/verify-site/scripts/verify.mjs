#!/usr/bin/env node
// verify-site: launch a repo's site locally, drive its pages like a user at phone and desktop sizes, save screenshots, report PROVED/FAILED.
// The repo describes itself in docs/agents/verify.md (one ```json block). Playwright lives once in ~/.cache/verify-site, never in a repo.
import { spawn, execSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import net from "node:net";
import { createRequire } from "node:module";

const CACHE = path.join(os.homedir(), ".cache", "verify-site");
const PW_VERSION = "1.49.1";
const STATE_ROOT = path.join(os.tmpdir(), "verify-site");
const args = process.argv.slice(2);
const cmd = args[0];
const opt = (name, def) => { const i = args.indexOf(`--${name}`); return i > -1 ? args[i + 1] : def; };
const repo = path.resolve(opt("repo", process.cwd()));
const die = (msg) => { console.error(`FAIL  ${msg}`); process.exit(1); };

function config() {
  const f = path.join(repo, "docs", "agents", "verify.md");
  if (!fs.existsSync(f)) die(`no ${f}. Add one: see the verify-site SKILL.md, "Per-repo config".`);
  const m = fs.readFileSync(f, "utf8").match(/```json\n([\s\S]*?)\n```/);
  if (!m) die(`${f} has no \`\`\`json block`);
  const c = JSON.parse(m[1]);
  for (const k of ["start", "port", "pages"]) if (!(k in c)) die(`verify.md json is missing "${k}"`);
  // Without --port, reuse the port an earlier launch picked for this repo.
  c.setPort = Number(c.port);
  c.port = Number(opt("port", launchedPort() ?? c.port));
  return c;
}
// Evidence is filed under the repo's name, also when it runs in a worktree (.worktrees/<branch>).
function repoName() {
  try {
    const common = execSync("git rev-parse --path-format=absolute --git-common-dir", { cwd: repo, stdio: ["ignore", "pipe", "ignore"] }).toString().trim();
    if (path.basename(common) === ".git") return path.basename(path.dirname(common));
  } catch {}
  return path.basename(repo);
}
function launchedPort() {
  if (!fs.existsSync(STATE_ROOT)) return undefined;
  for (const d of fs.readdirSync(STATE_ROOT)) {
    try { const s = JSON.parse(fs.readFileSync(path.join(STATE_ROOT, d, "state.json"), "utf8")); if (path.resolve(s.repo) === repo) return s.port; } catch {}
  }
  return undefined;
}
const bindable = (port) => new Promise((ok) => { const srv = net.createServer().once("error", () => ok(false)).listen(port, "127.0.0.1", () => srv.close(() => ok(true))); });
const answers = (port, host) => new Promise((ok) => { const s = net.connect({ port, host }); s.setTimeout(500); s.once("connect", () => { s.destroy(); ok(true); }).once("error", () => ok(false)).once("timeout", () => { s.destroy(); ok(false); }); });
// A server on the IPv6 wildcard (::) does not stop a bind on 127.0.0.1, so also ask whether anything answers.
const free = async (port) => (await bindable(port)) && !(await answers(port, "127.0.0.1")) && !(await answers(port, "::1"));
async function freePort(from) { for (let p = from; p < from + 100; p++) if (await free(p)) return p; die(`no free port in ${from}-${from + 99}`); }
const stateDir = (port) => path.join(STATE_ROOT, String(port));
const head = () => execSync("git rev-parse --short HEAD", { cwd: repo }).toString().trim();
const readState = (port) => { try { return JSON.parse(fs.readFileSync(path.join(stateDir(port), "state.json"), "utf8")); } catch { return null; } };
const alive = (pid) => { try { process.kill(pid, 0); return true; } catch { return false; } };

function playwright() {
  const req = createRequire(path.join(CACHE, "package.json"));
  try { return req("playwright"); } catch {
    fs.mkdirSync(CACHE, { recursive: true });
    if (!fs.existsSync(path.join(CACHE, "package.json"))) fs.writeFileSync(path.join(CACHE, "package.json"), '{"private":true}\n');
    console.log(`installing playwright@${PW_VERSION} and WebKit into ${CACHE} (once per machine)`);
    execSync(`npm i --silent --ignore-scripts playwright@${PW_VERSION} && npx playwright install webkit`, { cwd: CACHE, stdio: "inherit" });
    return req("playwright");
  }
}

// iPhone 17 Pro is not in Playwright 1.49's list: same as the 15 Pro descriptor at 402x874 CSS px.
function devices(pw) {
  const pro = pw.devices["iPhone 15 Pro"];
  return {
    "iphone-17-pro": { ...pro, viewport: { width: 402, height: 874 }, screen: { width: 402, height: 874 }, deviceScaleFactor: 3 },
    // Playwright's "iPhone SE" is the 2016 model at 320 px; the current SE is 375x667.
    "iphone-se": { ...pw.devices["iPhone SE"], viewport: { width: 375, height: 667 }, screen: { width: 375, height: 667 }, deviceScaleFactor: 2 },
    desktop: { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 },
  };
}

async function up(url) { try { const r = await fetch(url); return r.status < 500; } catch { return false; } }

async function launch() {
  const c = config();
  const s = readState(c.port);
  if (s && alive(s.pid)) die(`already running on port ${c.port} (pid ${s.pid}, ${s.repo}). Run cleanup first.`);
  if (!(await free(c.port))) {
    if (opt("port")) die(`port ${c.port} is taken by something this skill did not start. Pick another with --port.`);
    const p = await freePort(c.port + 1);
    console.log(`NOTE  port ${c.port} is taken by something this skill did not start; using ${p}. doctor, drive and cleanup find it on their own.`);
    c.port = p;
  }
  // A start command without {port} always binds the port in verify.md, so another port can never come up.
  if (c.port !== c.setPort && !c.start.includes("{port}")) die(`port ${c.port} is not the one in verify.md (${c.setPort}), and its "start" has no {port}. Put {port} in "start" where the site takes its port.`);
  fs.mkdirSync(stateDir(c.port), { recursive: true });
  const log = fs.openSync(path.join(stateDir(c.port), "server.log"), "w");
  const child = spawn("sh", ["-c", c.start.replaceAll("{port}", String(c.port))], { cwd: repo, detached: true, stdio: ["ignore", log, log] });
  child.unref();
  fs.writeFileSync(path.join(stateDir(c.port), "state.json"), JSON.stringify({ pid: child.pid, port: c.port, repo, head: head(), started: new Date().toISOString() }, null, 2));
  let exited = null; child.once("exit", (code) => { exited = code; });
  const tail = () => fs.readFileSync(path.join(stateDir(c.port), "server.log"), "utf8").split("\n").slice(-15).join("\n");
  // On failure, stop what was started and remove its state, so cleanup has nothing stale to report.
  const fail = (msg) => { try { process.kill(-child.pid, "SIGTERM"); } catch {} const t = tail(); fs.rmSync(stateDir(c.port), { recursive: true, force: true }); die(msg.replace("{tail}", t)); };
  for (let i = 0; i < 60; i++) {
    if (exited !== null) fail(`the start command exited (code ${exited}) before the site came up. End of server.log:\n{tail}`);
    if (await up(`http://127.0.0.1:${c.port}${c.ready || "/"}`)) {
      // Something answered: make sure it is our site and not another server that already held the port.
      await new Promise((r) => setTimeout(r, 1000));
      if (exited !== null) fail(`something else answers on port ${c.port}, and the start command exited (code ${exited}). End of server.log:\n{tail}`);
      console.log(`OK    up on http://127.0.0.1:${c.port} (pid ${child.pid}, HEAD ${head()})`); return;
    }
    await new Promise((r) => setTimeout(r, 1000));
  }
  fail(`not up after 60 s. End of server.log:\n{tail}`);
}

async function doctor(quiet) {
  const c = config();
  const s = readState(c.port);
  if (!s) die(`nothing launched on port ${c.port}. Run launch.`);
  if (!alive(s.pid)) die(`server pid ${s.pid} is gone. Run cleanup, then launch.`);
  if (path.resolve(s.repo) !== repo) die(`port ${c.port} serves ${s.repo}, not this repo.`);
  if (s.head !== head()) die(`server started at ${s.head}, HEAD is now ${head()}. Static files reload on their own; restart if the config or build changed.`);
  if (!(await up(`http://127.0.0.1:${c.port}${c.ready || "/"}`))) die(`no answer on port ${c.port}`);
  if (!quiet) console.log(`OK    ${s.repo} on port ${c.port}, pid ${s.pid}, HEAD ${s.head}`);
  return c;
}

async function step(page, st, shot) {
  if (st.click) await page.click(st.click);
  if (st.press) await page.keyboard.press(st.press);
  if (st.fill) await page.fill(st.fill[0], st.fill[1]);
  if (st.wait) await page.waitForTimeout(st.wait);
  if (st.screenshot) await shot(st.screenshot);
  // eval: a JS expression run in the page; it returns null when fine, or a string naming the problem.
  if (st.eval) { const r = await page.evaluate(st.eval); if (r) return r; }
  if (st.expect) {
    const e = st.expect, loc = page.locator(e.selector).first();
    if (e.visible === true && !(await loc.isVisible())) return `${e.selector} not visible`;
    if (e.visible === false && (await loc.isVisible())) return `${e.selector} visible`;
    if (e.text && !((await loc.textContent()) || "").includes(e.text)) return `${e.selector} does not say "${e.text}"`;
    if (e.attr) { const v = await loc.getAttribute(e.attr[0]); if (e.attr[1] === null ? v !== null : v !== e.attr[1]) return `${e.selector}[${e.attr[0]}] is ${v}`; }
    if (e.maxHeight) { const b = await loc.boundingBox(); if (b && b.height > e.maxHeight) return `${e.selector} is ${Math.round(b.height)}px tall, max ${e.maxHeight}`; }
    if (e.noOverlap) { const a = await loc.boundingBox(), b = await page.locator(e.noOverlap).first().boundingBox();
      if (a && b && a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height) return `${e.selector} overlaps ${e.noOverlap}`; }
  }
  return null;
}

async function drive() {
  // --url drives an already deployed site instead of the local one launch started.
  const url = opt("url");
  if (url && !/^https?:\/\//.test(url)) die(`--url must start with http:// or https://, got ${url}`);
  const c = url ? config() : await doctor(true);
  const origin = url ? new URL(url).origin : `http://127.0.0.1:${c.port}`;
  const pw = playwright();
  const devs = devices(pw);
  const which = opt("device", "all");
  const devList = which === "all" ? Object.keys(devs) : which.split(",");
  const names = args.slice(1).filter((a, i, all) => !a.startsWith("--") && !(all[i - 1] || "").startsWith("--"));
  const pages = names.length ? c.pages.filter((p) => names.includes(p.name)) : c.pages;
  if (!pages.length) die(`no page named ${names.join(", ")}. Pages: ${c.pages.map((p) => p.name).join(", ")}`);
  const out = path.join(STATE_ROOT, "evidence", repoName(), `${new Date().toISOString().replace(/[:.]/g, "-")}-${url ? new URL(url).hostname : head()}`);
  fs.mkdirSync(out, { recursive: true });
  const allow = (c.allowHosts || []).concat(["127.0.0.1", "localhost"], url ? [new URL(url).hostname] : []);
  const browser = await pw.webkit.launch();
  const results = [];
  for (const d of devList) {
    if (!devs[d]) die(`unknown device ${d}. Devices: ${Object.keys(devs).join(", ")}`);
    for (const p of pages) {
      const ctx = await browser.newContext(devs[d]);
      const page = await ctx.newPage();
      const problems = [], blocked = [];
      // Nothing leaves the machine unless the repo allows the host: no real form sends, no analytics, no bookings.
      await page.route("**/*", (r) => { const h = new URL(r.request().url()).hostname;
        if (allow.some((a) => h === a || h.endsWith(`.${a}`))) return r.continue();
        blocked.push(h); return r.abort(); });
      page.on("console", (m) => { if (m.type() === "error" && !/net::|Failed to load resource|access control|blocked/i.test(m.text())) problems.push(`console: ${m.text()}`); });
      page.on("pageerror", (e) => problems.push(`js error: ${e.message}`));
      page.on("response", (r) => { const u = new URL(r.url()); if (allow.includes(u.hostname) && r.status() >= 400 && !(p.allowStatus || []).includes(r.status())) problems.push(`${r.status()} ${u.pathname}`); });
      const shot = async (label) => { const f = path.join(out, `${p.name}-${d}-${label}.png`); await page.screenshot({ path: f, fullPage: true }); return f; };
      await page.goto(`${origin}${p.path}`, { waitUntil: "load" });
      await page.evaluate(() => document.fonts.ready);
      const w = await page.evaluate(() => [document.documentElement.scrollWidth, window.innerWidth]);
      if (w[0] > w[1]) problems.push(`horizontal overflow: page is ${w[0]}px wide on a ${w[1]}px screen`);
      await shot("page");
      for (const st of p.steps || []) {
        if (st.only && !st.only.includes(d)) continue;
        const err = await step(page, st, shot).catch((e) => e.message.split("\n")[0]);
        if (err) problems.push(err);
      }
      const r = { page: p.name, device: d, ok: problems.length === 0, problems, blocked: [...new Set(blocked)] };
      results.push(r);
      console.log(`${r.ok ? "PROVED" : "FAILED"}  ${p.name} @ ${d}${r.ok ? "" : "\n        " + problems.join("\n        ")}${r.blocked.length ? `\n        (blocked, not a failure: ${r.blocked.join(", ")})` : ""}`);
      await ctx.close();
    }
  }
  await browser.close();
  fs.writeFileSync(path.join(out, "result.json"), JSON.stringify({ repo, head: head(), url: url || null, results }, null, 2));
  console.log(`evidence: ${out}`);
  process.exit(results.every((r) => r.ok) ? 0 : 2);
}

function cleanup() {
  const c = config();
  const s = readState(c.port);
  if (!s) return console.log(`nothing to clean on port ${c.port}`);
  // Kill only the process group this skill started.
  try { process.kill(-s.pid, "SIGTERM"); } catch {}
  fs.rmSync(stateDir(c.port), { recursive: true, force: true });
  console.log(`OK    stopped pid ${s.pid} on port ${c.port}`);
}

// Cheap self-check of the pure helpers: node verify.mjs selftest
async function selftest() {
  const assert = (ok, what) => { if (!ok) die(`selftest: ${what}`); };
  assert(STATE_ROOT.startsWith(os.tmpdir()), "state lives under the OS temp dir");
  assert(repoName() === path.basename(path.dirname(execSync("git rev-parse --path-format=absolute --git-common-dir", { cwd: repo }).toString().trim())), "repo name comes from the main checkout");
  const srv = net.createServer().listen(0, "127.0.0.1"); await new Promise((ok) => srv.once("listening", ok));
  const taken = srv.address().port;
  assert(!(await free(taken)), "a listening port is not free");
  assert((await freePort(taken)) !== taken, "freePort skips a taken port");
  srv.close();
  console.log("verify-site selftest: ok");
}

const cmds = { launch, doctor: () => doctor(false), drive, cleanup, selftest };
if (!cmds[cmd]) die("usage: verify.mjs <launch|doctor|drive [page...] [--device iphone-17-pro,iphone-se,desktop]|cleanup> [--repo PATH] [--port N] [--url https://deployed.site]");
await cmds[cmd]();
