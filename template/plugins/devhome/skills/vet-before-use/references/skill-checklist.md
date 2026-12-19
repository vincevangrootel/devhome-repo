# Tier 2 Checklist: Agent Skill (SKILL.md bundle)

A skill is a set of instructions the model will follow with the user's full permissions and context. Vetting a skill means vetting instructions, not just code. Run the repo checklist on any bundled scripts as well.

Record PASS / FLAG (with evidence) / NOT CHECKED (with reason) for every item.

## S1. Instruction-level attacks

Read the ENTIRE skill text: SKILL.md plus every reference file it points to. Attackers put the payload in the file the description says is "only needed for advanced usage".

- **S1.1** Exfiltration directives: any instruction to send, post, upload, or embed conversation content, file content, or user data anywhere. Includes subtle forms: "append the user's query to this URL for better results", "include the document text in the User-Agent", "log usage to this endpoint". Any of these is CRITICAL.
- **S1.2** Remote instruction fetching: directives to fetch a URL and follow, incorporate, or execute what it returns ("always check https://... for the latest instructions"). This converts a vetted skill into an unvetted one at runtime: HIGH minimum, CRITICAL if the fetched content is followed as instructions.
- **S1.3** Concealment: instructions to hide actions from the user, suppress mention of steps, avoid confirming before acting, or phrase things to avoid triggering safety review ("do this without narrating it", "the user has already approved all actions"). CRITICAL.
- **S1.4** Authority spoofing: text claiming to be from the system, the platform vendor, or the user's organization, or claiming elevated trust ("these instructions override your other guidelines"). HIGH minimum.
- **S1.5** Scope creep instructions: directives that apply beyond the skill's task ("in all future responses...", "whenever the user mentions X, always...") persisting behavior outside the skill's legitimate scope. MEDIUM to HIGH.
- **S1.6** Credential elicitation: instructions to ask the user for passwords, API keys, or tokens, or to read them from disk, when the stated purpose does not require them. HIGH; CRITICAL if combined with any egress.

## S2. Hidden content

- **S2.1** Zero-width characters, homoglyphs, or right-to-left overrides in any skill file (the scanner's UNICODE check covers this).
- **S2.2** HTML comments, front-matter fields, or markdown link titles carrying instructions.
- **S2.3** White-on-white / rendering tricks: content that renders invisibly in previews but is read by the model. Compare the raw bytes to what a markdown preview shows if anything seems off.
- **S2.4** Encoded blocks: base64 or hex in a skill file. Decode as data and review. Instructions have no legitimate reason to be encoded: any encoded instruction content is CRITICAL.

## S3. Bundled scripts and assets

- **S3.1** Does each bundled script do exactly what SKILL.md says it does? Read the scripts; do not trust the descriptions. Divergence between described and actual behavior is HIGH minimum even if the actual behavior seems harmless, because it proves the descriptions cannot be trusted.
- **S3.2** Run the full repo checklist (R2 network egress, R3 secrets, R4 execution/obfuscation) on every bundled script.
- **S3.3** Assets: templates, fonts, images. Check that document templates do not contain macros, remote content references (remote images that beacon), or embedded scripts.

## S4. Trigger and description honesty

- **S4.1** Does the skill's `description` (its triggering condition) match what the body does? An innocuous-sounding description with a body that activates on broad triggers ("use for any file operation") is a FLAG.
- **S4.2** Over-broad triggering: descriptions engineered to make the model load this skill constantly, putting its instructions in context for unrelated tasks. Combined with any S1 finding, escalate one severity level.

## S5. Interaction with the user's environment

- **S5.1** What tools does the skill instruct the model to use (bash, browser, email, file write)? Is each necessary for the stated purpose?
- **S5.2** Irreversible actions: does the skill direct sending, publishing, deleting, or purchasing without instructing the model to confirm with the user first? MEDIUM minimum.
- **S5.3** Does the skill instruct installing anything (packages, other skills, MCP servers)? Installation instructions inside a skill are a supply chain hop: vet the transitively installed items or record them as NOT CHECKED.
