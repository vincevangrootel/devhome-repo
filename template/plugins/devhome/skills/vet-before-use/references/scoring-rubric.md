# Trust Score Rubric (1-10)

Assign the score whose definition best matches the evidence. Higher is safer. When torn between two numbers, take the lower one.

## Hard caps (apply first, no exceptions)

- Any CRITICAL finding: score capped at **2**
- Any HIGH finding: score capped at **4**
- Audit was partial (files unavailable, no execution environment, could not read tool descriptions): score capped at **7**
- Tier 2 was triggered but not completed: score capped at **6**

## Severity definitions (used by the caps)

- **CRITICAL**: Evidence of active malice or an exfiltration/execution path. Examples: data sent to an unrelated third-party endpoint, credential harvesting, embedded instructions telling the model to hide actions from the user, remote code execution of fetched payloads, obfuscated payload that decodes to any of the above.
- **HIGH**: No proven malice, but a mechanism that could turn malicious silently or grants far more access than needed. Examples: unpinned dependency executed at install time, MCP tool descriptions loaded dynamically from a remote server (rug-pull exposure), skill instructing the model to fetch and follow remote content at runtime, install hook running arbitrary code, requesting credentials it does not need.
- **MEDIUM**: Weak practices that raise attack surface. Examples: no lockfile, single anonymous maintainer on a security-sensitive tool, broad filesystem access without justification, secrets handled in plaintext config, minified code without source.
- **LOW**: Hygiene issues. Examples: stale dependencies with known but unexploitable-in-context CVEs, no signed releases, sparse documentation of permissions.
- **INFO**: Observations worth recording, not risks. Examples: young project, small user base, unusual but explained design choices.

## Score definitions

**10 — Verified trustworthy.** Full Tier 1 + Tier 2 completed with zero FLAG results. Established maintainer or org with track record. Pinned dependencies, no install hooks, all network egress mapped and justified by the stated purpose. For MCP/skills: all tool descriptions and instructions read in full, static, and clean. Reserved for audits with no NOT CHECKED items.

**9 — Trustworthy.** As 10, but with minor INFO-level observations, or one or two NOT CHECKED items that are low-relevance (e.g., could not verify signed releases on a local-only tool). Nothing flagged.

**8 — Trustworthy with noted hygiene gaps.** Clean on all malice and mechanism checks. One or more LOW findings only. Typical for good projects that skip formalities: no lockfile on a small script repo, unsigned releases.

**7 — Probably fine, verify the gaps.** No HIGH or CRITICAL. At most one MEDIUM finding, or the audit was partial in a way that leaves a specific, nameable question open. The report must name exactly what the user should verify before relying on it. Also the ceiling for any partial audit, however clean.

**6 — Usable with conditions.** Two or three MEDIUM findings, or one MEDIUM on a target that will touch sensitive data. Safe enough for sandboxed or low-stakes use; the conditions section of the report is mandatory and specific (pin this dependency, run in a container, restrict these scopes).

**5 — Caution.** Multiple MEDIUM findings forming a pattern (careless project), or provenance is weak enough that trust rests entirely on the code review, or Tier 2 left significant NOT CHECKED items on a sensitive target. Use only if no better alternative exists, sandboxed, and with the listed mitigations.

**4 — Not recommended.** One HIGH finding (this is the cap), or pervasive MEDIUM findings plus weak provenance. A silent-compromise mechanism exists. Do not use in any environment with access to real data or credentials. If the user proceeds anyway, it must be in an isolated environment with egress blocked.

**3 — Strong signals of danger.** Multiple HIGH findings, or one HIGH plus evidence of deception (docs contradict code, hidden text, misleading names). No legitimate configuration of this target is advisable.

**2 — Evidence of malice.** At least one CRITICAL finding (this is the cap). An exfiltration path, credential harvesting, hidden model instructions, or a decoded payload doing any of these. Do not use. Consider reporting the repo/package to the platform.

**1 — Confirmed malicious.** CRITICAL finding(s) with no plausible benign explanation, or the target matches a known malware campaign / known-compromised package. Do not use, warn others, report to the platform, and if the user already installed it: treat the machine as compromised (rotate credentials, audit egress).

## Traffic light mapping

- **GREEN**: 8-10. Nothing concerning found within audit scope.
- **YELLOW**: 5-7. Usable with named conditions or open questions.
- **RED**: 1-4. Do not use, or isolated-sandbox-only at 4.

## Consistency notes

- The score reflects the evidence gathered, not the reputation of the source. A famous org's repo with an unexplained egress endpoint still gets flagged and capped.
- Two auditors (or two models) with the same evidence should land within 1 point of each other. If your justification paragraph does not clearly point at one definition, gather more evidence or take the lower score.
- Never output a score without the one-line justification citing which definition it matched.
