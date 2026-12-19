# Report Template

Use this exact structure and order. Sections may be short; never omitted or reordered.

---

# Vetting Report: [target name]

**Target:** [URL] · **Type:** [Repo / Skill / MCP server] · **Audited:** [date] · **Depth:** [Tier 1 only / Tier 1 + Tier 2] · **Method:** [Full clone + scan / Partial (files fetched via web)]

## Management summary

[Max 5 sentences, no jargon. What this is, what the verdict is, the single most important reason for the verdict, and what the reader should do. Written so a non-technical decision maker can act on it without reading further.]

## Verdict

| | |
|---|---|
| **Traffic light** | 🟢 GREEN / 🟡 YELLOW / 🔴 RED |
| **Trust score** | X / 10 |
| **Score justification** | [One line citing which rubric definition the evidence matched, e.g. "Matches definition 6: two MEDIUM findings on a target that touches email."] |
| **Score context** | [Mandatory when the rubric score differs from the holistic impression of the codebase; otherwise write "Score and overall impression align." One or two sentences naming the gap and its single cause, e.g. "The code quality reads like an 8; the rubric caps it at 6 because of one missing lockfile on a credential-holding app. Fix that and this is GREEN." This line exists so the reader gets the honest picture, not just the number.]
| **Recommendation** | USE / USE WITH CONDITIONS / DO NOT USE |

**Conditions (if any):**
- [Specific, actionable, verifiable. "Pin to commit abc123." "Run in a container with egress blocked." "Grant read-only scope only."]

**Decision-complete rule:** the management summary, verdict table, and conditions together must contain everything needed to decide: what it is, the verdict, why, the instinct-vs-rubric gap if any, and what to do. Everything below this point is evidence and detail for readers who want to verify, never new information required for the decision. If a finding would change the reader's decision, its essence belongs above this line.

## Data flow overview

Mandatory section, never omitted. If the target sends NO data anywhere, state exactly: "No outbound data transmission found within audit scope." Otherwise list every outbound flow found, one row per endpoint, including fully benign and fully disclosed ones. The reader must be able to see at a glance what leaves their machine.

| Endpoint / destination | Data sent | Category | Disclosed in docs? | Required for stated purpose? |
|---|---|---|---|---|
| api.service.com | query text, API key | Functional + Credential | Yes | Yes |
| telemetry.vendor.io | OS, version, usage events | Telemetry | No | No |

Data categories (use these labels): **Functional** (needed for the feature), **Credential** (keys, tokens, passwords), **Personal** (name, email, phone, address, location, identifiers), **Financial** (banking details, card data, payment info), **Content** (user documents, conversation text, file contents), **Telemetry** (usage, device, environment info).

Any Credential, Personal, Financial, or Content flow to a destination not required by the stated purpose is CRITICAL and must also appear as a finding. Undisclosed Telemetry is MEDIUM minimum. If flows exist but the data content could not be determined (dynamic construction, encrypted payloads), list the endpoint with data sent marked "UNRESOLVED" and record a finding at HIGH.

## Findings

List by severity, highest first. Every finding needs all four fields. If a severity level has no findings, omit the level. If there are no findings at all, state: "No findings. All executed checks passed."

### [SEVERITY] — [Short title]
- **Evidence:** `path/file:line` — [snippet under 15 words or precise observation]
- **Why it matters:** [One or two sentences: the concrete risk scenario]
- **Checklist item:** [e.g., R2.2, M1.2, S1.1]

## Provenance summary

[3-6 bullets: author/org, age, contributors, activity, name-collision check result, anything from R7/M7.]

## Scope and limitations

- **Checked:** [Which tiers, which checklists, whether the scanner ran]
- **Not checked:** [Every NOT CHECKED item with its reason. If none: "All applicable checklist items were executed."]
- **Standing caveat:** This audit is a point-in-time static review. It cannot rule out malice hidden beyond its scope, and the target can change after this date. [For remote MCP servers add: the operator can change server behavior at any time; this verdict covers the reviewed version only.]

---

## Writing rules

- The reader must be able to make the use/don't-use decision after the management summary and verdict block alone. Sections below them are verification material, not continuation of the argument.
- When the rubric score is lower or higher than the codebase's overall impression, say so in the Score context row and name the single cause of the gap. A capped score with excellent code, or a decent score on a sloppy but harmless project, is context the reader deserves before the details.
- Snippets quoted from the target: under 15 words each, one per finding.
- Numbers over adjectives: "3 endpoints, 1 unexplained" beats "several suspicious endpoints".
- The management summary states the verdict in its first sentence.
- YELLOW verdicts must make the path to GREEN explicit: what exactly would need to be verified or fixed.
- RED verdicts name the single worst finding in the management summary.
