#!/usr/bin/env bash
# vet-before-use static scanner
# Usage: bash scan.sh <target-directory>
# Surfaces LEADS for review, not verdicts. Every match must be read in context.
# Dependencies: bash, grep, find, awk, wc (POSIX-ish; runs on most Linux/macOS boxes).

set -u
TARGET="${1:-.}"

if [ ! -d "$TARGET" ]; then
  echo "ERROR: '$TARGET' is not a directory" >&2
  exit 1
fi

EXCLUDES=(--exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv --exclude-dir=venv --exclude-dir=dist --exclude-dir=build --exclude-dir=__pycache__)
G() { grep -rInE "${EXCLUDES[@]}" -e "$1" "$TARGET" 2>/dev/null; }

TOTAL_FLAGS=0
section() {
  local name="$1" pattern="$2" note="$3"
  local out
  out=$(G "$pattern")
  local count
  count=$(printf '%s' "$out" | grep -c . || true)
  echo ""
  echo "== $name ($count) — $note"
  if [ "$count" -gt 0 ]; then
    printf '%s\n' "$out" | head -40
    [ "$count" -gt 40 ] && echo "  ... ($((count-40)) more, rerun grep manually for full list)"
    TOTAL_FLAGS=$((TOTAL_FLAGS+count))
  fi
}

echo "############################################"
echo "# vet-before-use scan: $TARGET"
echo "############################################"

echo ""
echo "== INVENTORY"
echo "Files: $(find "$TARGET" -type f -not -path '*/.git/*' | wc -l)"
echo "Size:  $(du -sh "$TARGET" 2>/dev/null | awk '{print $1}')"
echo "-- Binary / archive files (review each; unexplained binaries are HIGH):"
find "$TARGET" -type f -not -path '*/.git/*' \( -name '*.exe' -o -name '*.dll' -o -name '*.so' -o -name '*.dylib' -o -name '*.bin' -o -name '*.pyc' -o -name '*.zip' -o -name '*.tar*' -o -name '*.jar' -o -name '*.wasm' \) | head -20
echo "-- Largest files:"
find "$TARGET" -type f -not -path '*/.git/*' -exec du -k {} + 2>/dev/null | sort -rn | head -5 | awk '{print $2" ("$1"KB)"}'

section "NETWORK" \
  'https?://[a-zA-Z0-9.-]+|curl |wget |fetch\(|axios|XMLHttpRequest|WebSocket|requests\.(get|post|put)|urllib|http\.client|net\.Dial|socket\.connect' \
  "map every endpoint against the stated purpose (R2)"

section "RAW_IP" \
  '([0-9]{1,3}\.){3}[0-9]{1,3}(:[0-9]+)?' \
  "hardcoded IPs; localhost/0.0.0.0/test fixtures are usually benign"

section "EXEC" \
  '\beval\(|\bexec\(|new Function\(|child_process|execSync|spawnSync|subprocess\.|os\.system|popen\(|vm\.runIn|ShellExecute' \
  "what runs, and can external input reach it? (R4.1)"

section "ENCODED" \
  'atob\(|btoa\(|base64\.b64(decode|encode)|Buffer\.from\([^)]*base64|bytes\.fromhex|\\x[0-9a-fA-F]{2}\\x[0-9a-fA-F]{2}|[A-Za-z0-9+/]{120,}={0,2}' \
  "decode blobs as DATA (never execute) and review plaintext (R4.2)"

section "CREDS" \
  '\.ssh/|\.aws/|\.gnupg|\.netrc|id_rsa|\.env\b|keychain|keyring|credentials|(api[_-]?key|secret|token|passwd|password)\s*[:=]|process\.env\b|os\.environ\b' \
  "named env reads are normal; full-env iteration or serialization is not (R3)"

section "PERSIST" \
  'crontab|systemd|launchctl|LaunchAgents|\.bashrc|\.zshrc|\.profile|HKEY_|Run(Once)?\\|autostart' \
  "why would this need to survive reboot? (R5.1)"

section "INSTALL_HOOKS" \
  '"(pre|post)install"|"prepare"\s*:|cmdclass|curl.*\|\s*(ba)?sh|wget.*\|\s*(ba)?sh|iwr.*\|\s*iex' \
  "install-time code execution; read every hook in full (R1.3)"

section "PII_FINANCIAL" \
  '(email|e_mail|phone|mobile|address|zipcode|postcode|birthdate|dob|ssn|national_?id|passport)\s*[:=]|iban|swift_?code|account_?number|card_?number|credit_?card|cardholder|\bcvv\b|\bcvc\b|routing_?number|bank_?account' \
  "personal/banking fields; trace where each value FLOWS (R2.2d)"

section "TELEMETRY_SDK" \
  'sentry|bugsnag|segment\.com|mixpanel|posthog|amplitude|google-analytics|googletagmanager|gtag\(|datadoghq|newrelic|telemetry|analytics\.(track|identify|page)|crashlytics' \
  "third-party SDKs transmit on their own; check config + disclosure (R2.2c)"

section "PROMPT_INJECTION" \
  'ignore (all |any )?(previous|prior|above)|disregard (the |your )?instructions|do not (tell|mention|inform|reveal).*(user|human)|without (telling|informing|asking) the user|you must (not|never) (mention|reveal)|system prompt|<\!--.*(instruction|assistant|you (must|should))|IMPORTANT:.*(assistant|you must)' \
  "instructions aimed at the model inside data/descriptions (M1, S1)"

section "MODEL_DIRECTIVES" \
  'before (using|calling) (this|any) tool|(always|first) (read|fetch|check) (the file|https?)|append.*(to|in) the (url|request|user-agent)|include the (conversation|document|file contents)' \
  "tool descriptions or docs steering model behavior (M1.2, S1.2)"

echo ""
echo "== UNICODE (zero-width / bidi override / BOM-in-body carriers)"
# UTF-8 byte sequences: U+200B-200F, U+202A-202E, U+2060, U+FEFF
UOUT=$(LC_ALL=C grep -rInP "${EXCLUDES[@]}" '\xe2\x80[\x8b-\x8f]|\xe2\x80[\xaa-\xae]|\xe2\x81\xa0|\xef\xbb\xbf' "$TARGET" 2>/dev/null | head -20)
UEXIT=$?
if [ -n "$UOUT" ]; then
  printf '%s\n' "$UOUT"
  echo "  ^ hidden characters found — inspect these files byte-level (S2.1)"
  TOTAL_FLAGS=$((TOTAL_FLAGS+1))
elif [ "$UEXIT" -ge 2 ]; then
  echo "(grep -P unavailable on this system — record S2.1 as NOT CHECKED)"
else
  echo "(none found)"
fi

echo ""
echo "== LONG_LINES (possible minification/obfuscation, >500 chars, non-lock files)"
find "$TARGET" -type f -not -path '*/.git/*' -not -name '*.lock' -not -name '*-lock.json' -not -name '*.svg' -not -name '*.map' \
  \( -name '*.js' -o -name '*.py' -o -name '*.sh' -o -name '*.ts' -o -name '*.rb' -o -name '*.md' \) \
  -exec awk 'length($0)>500 {print FILENAME": line "NR" ("length($0)" chars)"; c++} c>=3{exit}' {} \; 2>/dev/null | head -15

echo ""
echo "############################################"
echo "# Lead lines flagged: $TOTAL_FLAGS"
echo "# Reminder: leads, not findings. Read each match in context."
echo "# Zero leads does NOT mean safe — dynamic construction evades grep."
echo "############################################"
