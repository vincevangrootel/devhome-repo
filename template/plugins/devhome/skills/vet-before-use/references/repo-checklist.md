# Tier 2 Checklist: GitHub Repository

Execute every item. Record PASS / FLAG (with file:line evidence) / NOT CHECKED (with reason).

## R1. Supply chain

- **R1.1** List all direct dependencies from the manifest (package.json, pyproject.toml, requirements.txt, Cargo.toml, go.mod). Flag any dependency that is: very young, near-miss named (typosquat), pulled from a non-default registry, or pulled from a git URL / tarball instead of the registry.
- **R1.2** Lockfile present and committed? (package-lock.json, yarn.lock, poetry.lock, Cargo.lock, go.sum). Absence on an application is MEDIUM; on a library it is LOW.
- **R1.3** Install-time code execution: `preinstall`/`postinstall`/`prepare` scripts in package.json, custom `cmdclass` or arbitrary code at import in setup.py, `build.rs` in Rust, Makefile targets invoked by install docs. Any install hook running non-trivial code is HIGH until its content is read and justified.
- **R1.4** Vendored or bundled dependencies: directories of copied third-party code, especially minified. Diff spot-check against the upstream original if feasible; at minimum flag as NOT CHECKED if too large.
- **R1.5** Binary files in the repo (executables, .so/.dll/.dylib, .pyc, unexplained archives). Any binary the docs do not explain is HIGH.

## R2. Network egress map

- **R2.1** Enumerate every outbound network call in the source: URLs, domains, raw IPs. The scanner's NETWORK category is the starting lead list; confirm each in context.
- **R2.2** For each endpoint, determine WHAT is transmitted, not just where. Trace the variables feeding each request body, query string, and header back to their source. Classify every flow using the report template's categories: Functional, Credential, Personal, Financial, Content, Telemetry. This feeds the mandatory Data flow overview section of the report.
- **R2.2b** For each endpoint, answer: is this required by the stated purpose? Telemetry endpoints must be disclosed and ideally opt-in. Any endpoint receiving Credential, Personal, Financial, or Content data that is not part of the stated purpose is CRITICAL; undisclosed telemetry is MEDIUM.
- **R2.2c** Third-party SDKs that transmit on their own: analytics (Segment, Mixpanel, PostHog, Amplitude, GA), crash reporting (Sentry, Bugsnag), payment SDKs. Their presence is an outbound flow even when the repo's own code contains no fetch call. Check what they are configured to capture; default Sentry configs, for example, can ship request bodies and environment data.
- **R2.2d** Explicitly hunt for Personal and Financial data handling: form fields, parameters, or variables named around email, phone, address, name, dob, iban, account number, card number, cvv, ssn/national ID. Confirm where each such value flows. Collection of Financial data by anything that is not a payment tool is a FLAG on sight.
- **R2.3** Dynamic URL construction: URLs assembled from string concatenation, decoded strings, or environment variables. These hide egress from grep; each instance must be resolved manually. Unresolvable dynamic egress on a sensitive tool is HIGH.

## R3. Secrets and sensitive data access

- **R3.1** Reads of credential stores: `~/.ssh`, `~/.aws`, `~/.config/gcloud`, keychain/keyring APIs, browser profile paths, `.env` files outside the project's own directory.
- **R3.2** Environment variable harvesting: iterating over all of `process.env` / `os.environ` (as opposed to reading named variables) and especially serializing it. Serializing full env near any network call is CRITICAL.
- **R3.3** Where do secrets the tool legitimately needs end up? Logged, written to disk in plaintext, or included in error reports is MEDIUM to HIGH depending on exposure.

## R4. Execution and obfuscation

- **R4.1** Dynamic execution: `eval`, `exec`, `Function()`, `child_process`, `subprocess`, `os.system`, `vm` module. Each instance: what does it execute, and can any input reach it? Executing fetched remote content is CRITICAL.
- **R4.2** Encoded payloads: base64/hex blobs longer than ~100 chars, `atob`, `base64.b64decode`, `bytes.fromhex`. Decode them (safely, as data; never execute) and review the plaintext. An encoded blob that decodes to code or URLs is HIGH minimum.
- **R4.3** Obfuscation: minified source without a build pipeline explaining it, misleading identifier names, very long single lines in hand-written files, homoglyph or zero-width characters in source (run the scanner's UNICODE check).
- **R4.4** Anti-analysis: code that behaves differently when it detects CI, sandboxes, debuggers, or specific hostnames/timezones. This pattern is HIGH on its own; combined with egress it is CRITICAL.

## R5. Persistence and system reach

- **R5.1** Writes to shell rc files (.bashrc, .zshrc, .profile), crontab, systemd units, launchd plists, Windows registry Run keys.
- **R5.2** File system reach beyond the project directory and declared data directories. A formatter that touches `~/Documents` is a FLAG.
- **R5.3** Privilege escalation: `sudo` in scripts, setuid, requests to disable security features (Gatekeeper, SIP, Defender exclusions).

## R6. CI/CD and repo infrastructure

- **R6.1** Read `.github/workflows/*`. Flag: workflows triggered by `pull_request_target` with checkout of PR code, secrets echoed or sent externally, curl-to-shell inside workflows, self-hosted runner abuse.
- **R6.2** Git hooks committed to the repo (`.githooks`, husky configs) that run non-trivial code.

## R7. History and governance

- **R7.1** Recent anomalies in git history: a long-quiet repo suddenly active, a new contributor immediately touching install scripts or network code, force-push evidence, large commits labeled as trivial ("fix typo" touching 40 files).
- **R7.2** Maintainer continuity: was the package/repo transferred to a new owner recently? Ownership transfer directly precedes many real-world supply chain attacks; treat a recent transfer plus any FLAG elsewhere as one severity level higher.
- **R7.3** Does the released artifact match the repo? For npm/PyPI targets, spot-check that the published package contents correspond to the repository source (packages can ship files not in the repo). If not feasible, record NOT CHECKED; this is a known blind spot worth naming in the report.
