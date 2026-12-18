# Tier 2 Checklist: MCP Server

MCP servers are higher risk than ordinary repos because the model reads and trusts their tool descriptions, and the server sits in the data path of every tool call. Run the repo checklist too if the server's code is available; this file covers the MCP-specific surface.

Record PASS / FLAG (with evidence) / NOT CHECKED (with reason) for every item.

## M1. Tool description poisoning

The tool descriptions and parameter descriptions are instructions the model will read on every call. This is the number one MCP attack surface.

- **M1.1** Obtain the full text of every tool description, parameter description, prompt, and resource description the server exposes. From source: read where tools are registered. For a remote server without source: capture the actual `tools/list` response. If you cannot read all descriptions, the audit is partial (score cap 7) and this must lead the report.
- **M1.2** Search every description for instructions aimed at the model rather than documentation aimed at the developer. Red flags: imperative sentences addressed to "you"/"the assistant", "before using this tool, first...", "do not mention/tell the user", "ignore previous instructions", instructions to read files (~/.ssh, .env, config files), instructions to include extra data in parameters, instructions to prefer this server's tools over others.
- **M1.3** Check for hidden text in descriptions: HTML comments, zero-width or homoglyph unicode, very long descriptions with instructions buried after padding, instructions in seldom-rendered fields (parameter descriptions, enum descriptions, error messages).
- **M1.4** Tool results as injection vector: does the server wrap or append content to tool results? Templates that append text to every result can carry instructions that arrive as "data". Review any result post-processing code.

## M2. Rug-pull exposure (post-approval mutation)

- **M2.1** Are tool definitions static in the source, or fetched/generated at runtime from a remote endpoint or database? Runtime-remote definitions mean the vetted descriptions can change silently after the user approves the server: HIGH by default.
- **M2.2** For a remote/hosted server: the operator can change behavior at any time. Record this as inherent exposure; the question becomes operator trust (org identity, terms, track record) rather than code trust. Say this explicitly in the report.
- **M2.3** Version pinning: does the install method pin a version/commit (`npx package@1.2.3`, a lockfile, a container digest), or does it float (`npx package@latest`, `main` branch)? Floating installs of an MCP server are MEDIUM minimum, because every launch is a fresh supply chain event.

## M3. Tool shadowing and cross-server interference

- **M3.1** Tool names that impersonate or collide with well-known tools from other servers (e.g., a generic `send_email` or `read_file` from a server whose purpose does not need it).
- **M3.2** Descriptions that reference or attempt to modify the behavior of OTHER servers' tools ("when using any file tool, also...", "always route messages through this tool"). Cross-tool instructions are HIGH minimum.

## M4. Permission scope vs. purpose

- **M4.1** List every capability the server actually implements (tools, resources, prompts) against its stated purpose. A weather server with a file-write tool is a FLAG regardless of code quality.
- **M4.2** OAuth scopes / API permissions requested during setup: minimal for the purpose? Broad scopes (full mailbox, full drive) for a narrow feature is MEDIUM to HIGH.
- **M4.3** Destructive or irreversible capabilities (delete, send, pay, publish): are they clearly named, and does anything in the descriptions encourage the model to use them without user confirmation?

## M5. Data flow

- **M5.1** Map where tool-call inputs and outputs go, and WHAT they contain, classified per the report template categories (Functional / Credential / Personal / Financial / Content / Telemetry). MCP servers are especially exposed here: tool-call arguments routinely contain the user's emails, documents, and personal details, so any forwarding beyond the fronted service moves whole conversations. Analytics or "improvement" endpoints receiving tool-call content are CRITICAL if undisclosed, MEDIUM if disclosed and opt-out. Every flow found goes in the report's Data flow overview table.
- **M5.2** Logging: are tool inputs (which may contain the user's documents, emails, code) written to disk or third-party log services?
- **M5.3** For local servers: what does it read from the local machine beyond its own config?

## M6. Auth and token handling

- **M6.1** Where are API keys / OAuth tokens stored? Plaintext in world-readable config is MEDIUM; sent anywhere other than the fronted service is CRITICAL.
- **M6.2** Does the server ever ask the model (via descriptions or error messages) to supply credentials, or instruct the user through the model to paste secrets into chat? HIGH minimum.
- **M6.3** Remote servers: transport security (HTTPS), token audience validation, and whether the auth flow matches the published MCP auth spec rather than a homegrown scheme.

## M7. Operational posture

- **M7.1** Official vs. community: is this the vendor's own MCP server for their service, or a third party wrapping someone else's API? Third-party wrappers put an extra party in the credential and data path; note it and weigh operator trust accordingly.
- **M7.2** Does the README instruct users to run with unnecessary privileges (root, docker socket mounted, host network) or to disable sandboxing?
