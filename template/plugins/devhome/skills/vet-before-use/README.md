# vet-before-use

A consistent, tiered security vetting protocol for third-party code: GitHub repositories, agent skills (SKILL.md bundles), and MCP servers. Built to run with Claude Code or any LLM agent. Plain markdown plus one portable bash script, no client-specific dependencies.

## Why this exists

Installing a repo, skill, or MCP server hands it real access: your files, your credentials, and for skills and MCP servers, the model's own behavior. Ad-hoc reviews miss things and vary in depth from day to day. This skill fixes both problems with a fixed protocol: every audit covers the same ground, cites evidence for every finding, and produces the same report structure with a defined scoring rubric. Two runs on the same target should land within one point of each other, regardless of which model performs them.

Special attention goes to the most common real-world issue in public repos: quiet data transmission. Every report contains a mandatory Data flow overview listing everything that leaves the machine, what it contains (personal data, banking details, credentials, documents, telemetry), where it goes, and whether the docs disclose it.

## What it checks

| Area | Highlights |
|---|---|
| Provenance | Author identity, repo history, typosquatting, ownership transfers |
| Supply chain | Dependencies, lockfiles, install hooks, vendored code, binaries |
| Data flow | Every outbound endpoint, what data feeds it, classified into Functional / Credential / Personal / Financial / Content / Telemetry |
| Code red flags | Dynamic execution, encoded payloads, obfuscation, credential store access, persistence, anti-analysis behavior |
| MCP-specific | Tool description poisoning, rug-pull exposure, tool shadowing, permission scope, token handling |
| Skill-specific | Exfiltration directives, remote instruction fetching, concealment instructions, hidden unicode, script-vs-description divergence |

## How it works

**Tier 1 triage** always runs: provenance, install path, an automated pattern scan, and a type-specific quick pass. Takes minutes.

**Tier 2 deep audit** triggers on any red flag, weak provenance, or when the target is an MCP server or skill that will touch sensitive data. It works through the full numbered checklist for the target type, and every item is recorded as PASS, FLAG (with file:line evidence), or NOT CHECKED (with reason).

**Verdict**: a trust score from 1 to 10, each number individually defined in the rubric, mapped to a traffic light (8-10 GREEN, 5-7 YELLOW, 1-4 RED). Hard caps keep scoring consistent: any CRITICAL finding caps the score at 2, any HIGH at 4, any partial audit at 7. The report opens with a management summary a non-technical reader can act on.

## Usage

With an agent that supports skills, install the `.skill` file and ask naturally:

- "Vet this repo before I use it: https://github.com/..."
- "Is this MCP server safe to connect?"
- "Someone shared this skill, check it before I install it."

With any other LLM, paste or load `SKILL.md` as instructions and provide the reference files when the workflow asks for them.

If the agent has a shell, it clones the target and runs the scanner:

```bash
git clone --depth 50 <url> /tmp/vet-target
bash scripts/scan.sh /tmp/vet-target
```

Chat-only agents fall back to fetching key files and reviewing them against `references/scan-patterns.md`. Partial audits are labeled as such and score-capped at 7.

## Package contents

```
vet-before-use/
├── SKILL.md                        Workflow: triage, escalation, deep audit, scoring
├── README.md                       This file
├── scripts/
│   └── scan.sh                     Portable static scanner (bash, grep, find, awk)
└── references/
    ├── scoring-rubric.md           1-10 definitions, severity levels, hard caps
    ├── repo-checklist.md           Tier 2 items R1-R7
    ├── mcp-checklist.md            Tier 2 items M1-M7
    ├── skill-checklist.md          Tier 2 items S1-S5
    ├── report-template.md          Mandatory report structure incl. Data flow overview
    └── scan-patterns.md            Manual pattern review for chat-only environments
```

## Ground rules baked into the protocol

- Never execute the target's code or install its dependencies during vetting. Static analysis only.
- Scanner output is leads, not findings. Every match is read in context before it becomes a finding.
- Popularity and brand reputation are inputs, never substitutes for the checks.
- A green light means "nothing concerning found within the scope of this audit", never "guaranteed safe". The report always states what was and was not checked.
- Verdicts are point-in-time. Targets change; remote MCP servers can change behavior at any moment. Re-vet on version changes.

## Limitations

Static review cannot catch everything. Dynamically constructed URLs, server-side behavior of remote MCP servers, and payloads delivered only after install remain blind spots, and the protocol requires reports to name them rather than paper over them. For high-stakes targets, pair a GREEN verdict with sandboxing and egress monitoring on first use.
